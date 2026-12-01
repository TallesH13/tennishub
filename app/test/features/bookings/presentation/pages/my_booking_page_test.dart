import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tennishub/app.dart';
import 'package:tennishub/core/fake/fake_backend.dart';
import 'package:tennishub/core/router/app_router.dart';
import 'package:tennishub/core/router/app_routes.dart';
import 'package:tennishub/core/time/clock.dart';
import 'package:tennishub/features/bookings/data/bookings_providers.dart';
import 'package:tennishub/features/bookings/data/fake_bookings_repository.dart';
import 'package:tennishub/features/bookings/domain/booking.dart';
import 'package:tennishub/features/bookings/presentation/pages/my_booking_page.dart';
import 'package:tennishub/features/bookings/presentation/state/my_booking_controller.dart';
import 'package:tennishub/features/courts/data/courts_providers.dart';
import 'package:tennishub/features/courts/data/fake_courts_repository.dart';
import 'package:tennishub/features/courts/presentation/widgets/availability_grid.dart';

/// Terça, 01/12/2026, 9h. A reserva de teste é na quarta, às 10h.
final DateTime tuesday9am = DateTime(2026, 12, 1, 9);
const String phone = '(31) 99251-7740';

final codeField = find.byKey(const ValueKey('my-booking-code-field'));
final phoneField = find.byKey(const ValueKey('my-booking-phone-field'));
final searchButton = find.byKey(const ValueKey('my-booking-search-button'));
final cancelButton = find.byKey(const ValueKey('my-booking-cancel-button'));
final rescheduleButton = find.byKey(
  const ValueKey('my-booking-reschedule-button'),
);

void main() {
  late DateTime now;
  late FakeBackend backend;
  late Booking booking;

  setUp(() {
    now = tuesday9am;
    backend = FakeBackend(clock: () => now);
    booking = backend.createBooking(
      BookingRequest(
        courtId: '1',
        startsAt: DateTime(2026, 12, 2, 10),
        customerName: 'Lucas Teixeira',
        customerPhone: phone,
      ),
    );
  });

  Future<GoRouter> openApp(
    WidgetTester tester, {
    String location = AppRoutes.myBooking,
  }) async {
    tester.view.physicalSize = const Size(1400, 2000);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final router = createAppRouter(
      initialLocation: location,
      isLoggedIn: () => false,
    );
    addTearDown(router.dispose);

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          appRouterProvider.overrideWithValue(router),
          clockProvider.overrideWithValue(() => now),
          bookingsRepositoryProvider.overrideWithValue(
            FakeBookingsRepository(backend),
          ),
          courtsRepositoryProvider.overrideWithValue(
            FakeCourtsRepository(backend),
          ),
        ],
        child: const TennisHubApp(),
      ),
    );
    await tester.pumpAndSettle();
    return router;
  }

  Future<void> search(WidgetTester tester, {String? code}) async {
    await tester.enterText(codeField, code ?? booking.code);
    await tester.enterText(phoneField, phone);
    await tester.tap(searchButton);
    await tester.pumpAndSettle();
  }

  testWidgets(
    'o link "Minha reserva" da tela inicial abre a busca, sem login',
    (tester) async {
      await openApp(tester, location: AppRoutes.home);

      await tester.tap(find.byKey(const ValueKey('home-my-booking-link')));
      await tester.pumpAndSettle();

      expect(find.byType(MyBookingPage), findsOneWidget);
      expect(searchButton, findsOneWidget);
    },
  );

  testWidgets('mostra quadra, data e horário da reserva encontrada', (
    tester,
  ) async {
    await openApp(tester);

    await search(tester, code: booking.code.toLowerCase());

    expect(find.text('Quadra 1'), findsOneWidget);
    expect(find.text('02/12/2026'), findsOneWidget);
    expect(find.text('10:00 às 11:00'), findsOneWidget);
    expect(find.text('Confirmada'), findsOneWidget);
  });

  testWidgets('dados incorretos mostram "reserva não encontrada"', (
    tester,
  ) async {
    await openApp(tester);

    await search(tester, code: 'ABCDEFGH');

    expect(find.text(MyBookingMessages.notFound), findsOneWidget);
    expect(cancelButton, findsNothing);
  });

  testWidgets('muitas tentativas mostram aviso para aguardar', (tester) async {
    await openApp(tester);

    for (var i = 0; i <= FakeBackend.maxLookupFailures; i++) {
      await search(tester, code: 'ABCDEFGH');
    }

    expect(find.text(MyBookingMessages.tooManyAttempts), findsOneWidget);
  });

  testWidgets('cancela depois de confirmar e mostra o resultado', (
    tester,
  ) async {
    await openApp(tester);
    await search(tester);

    await tester.tap(cancelButton);
    await tester.pumpAndSettle();
    expect(find.text('Cancelar a reserva?'), findsOneWidget);

    await tester.tap(
      find.byKey(const ValueKey('my-booking-confirm-cancel-button')),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Reserva cancelada. O horário foi liberado.'),
      findsOneWidget,
    );
    expect(find.text('Cancelada'), findsOneWidget);
    expect(cancelButton, findsNothing);
    expect(backend.findBooking(booking.code, phone).isConfirmed, isFalse);
  });

  testWidgets('desistir na confirmação não cancela', (tester) async {
    await openApp(tester);
    await search(tester);

    await tester.tap(cancelButton);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Voltar'));
    await tester.pumpAndSettle();

    expect(find.text('Confirmada'), findsOneWidget);
    expect(backend.findBooking(booking.code, phone).isConfirmed, isTrue);
  });

  testWidgets('fora do prazo, explica e orienta falar com o proprietário', (
    tester,
  ) async {
    now = DateTime(2026, 12, 2, 8, 30);
    await openApp(tester);

    await search(tester);

    expect(find.text(MyBookingMessages.deadlinePassed), findsOneWidget);
    expect(cancelButton, findsNothing);
    expect(rescheduleButton, findsNothing);
  });

  testWidgets(
    'remarca escolhendo um horário livre na grade e mantém o código',
    (tester) async {
      await openApp(tester);
      await search(tester);

      await tester.tap(rescheduleButton);
      await tester.pumpAndSettle();
      expect(find.byType(AvailabilityGrid), findsOneWidget);

      final freeSlot = find
          .descendant(of: find.byType(DataTable), matching: find.text('Livre'))
          .first;
      await tester.ensureVisible(freeSlot);
      await tester.tap(freeSlot);
      await tester.pumpAndSettle();

      final confirm = find.byKey(
        const ValueKey('my-booking-confirm-reschedule-button'),
      );
      await tester.ensureVisible(confirm);
      await tester.tap(confirm);
      await tester.pumpAndSettle();

      expect(find.textContaining('Reserva remarcada'), findsOneWidget);
      expect(
        find.textContaining('O código continua o mesmo: ${booking.code}'),
        findsOneWidget,
      );
      expect(find.byType(AvailabilityGrid), findsNothing);

      final moved = backend.findBooking(booking.code, phone);
      expect(moved.startsAt, isNot(DateTime(2026, 12, 2, 10)));
    },
  );
}
