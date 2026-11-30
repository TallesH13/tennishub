import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tennishub/app.dart';
import 'package:tennishub/core/network/api_exception.dart';
import 'package:tennishub/core/router/app_router.dart';
import 'package:tennishub/core/router/app_routes.dart';
import 'package:tennishub/core/time/clock.dart';
import 'package:tennishub/features/bookings/data/bookings_providers.dart';
import 'package:tennishub/features/bookings/presentation/pages/booking_confirmation_page.dart';
import 'package:tennishub/features/bookings/presentation/pages/booking_form_page.dart';
import 'package:tennishub/features/courts/data/courts_providers.dart';
import 'package:tennishub/features/courts/domain/availability.dart';
import 'package:tennishub/features/courts/presentation/widgets/availability_grid.dart';
import 'package:tennishub/features/courts/presentation/widgets/booking_summary.dart';

import '../../courts/support/availability_test_support.dart';
import '../support/booking_test_support.dart';

final nameField = find.byKey(const ValueKey('booking-name-field'));

final phoneField = find.byKey(const ValueKey('booking-phone-field'));

final submitButton = find.byKey(const ValueKey('booking-submit-button'));

final returnButton = find.byKey(const ValueKey('booking-return-home-button'));

Future<void> openBookingForm(
  WidgetTester tester, {
  required StubCourtsRepository courts,
  required StubBookingsRepository bookings,
}) async {
  tester.view.physicalSize = const Size(1400, 1600);
  tester.view.devicePixelRatio = 1;

  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  final router = createAppRouter(
    initialLocation: AppRoutes.home,
    isLoggedIn: () => false,
  );

  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        appRouterProvider.overrideWithValue(router),
        clockProvider.overrideWithValue(() => testToday),
        courtsRepositoryProvider.overrideWithValue(courts),
        bookingsRepositoryProvider.overrideWithValue(bookings),
      ],
      child: const TennisHubApp(),
    ),
  );

  await tester.pumpAndSettle();

  final table = find.descendant(
    of: find.byType(AvailabilityGrid),
    matching: find.byType(DataTable),
  );

  final freeSlot = find
      .descendant(of: table, matching: find.text('Livre'))
      .first;

  await tester.ensureVisible(freeSlot);
  await tester.tap(freeSlot);
  await tester.pumpAndSettle();

  final continueButton = find.descendant(
    of: find.byType(BookingSummary),
    matching: find.widgetWithText(FilledButton, 'Continuar'),
  );

  await tester.ensureVisible(continueButton);
  await tester.tap(continueButton);
  await tester.pumpAndSettle();

  expect(find.byType(BookingFormPage), findsOneWidget);
}

Future<void> fillForm(WidgetTester tester) async {
  await tester.ensureVisible(nameField);

  await tester.enterText(nameField, 'João da Silva');

  await tester.ensureVisible(phoneField);

  await tester.enterText(phoneField, '31999991234');

  await tester.pumpAndSettle();
}

Future<void> confirmBooking(WidgetTester tester) async {
  await tester.ensureVisible(submitButton);
  await tester.tap(submitButton);
  await tester.pumpAndSettle();
}

Future<void> closeApp(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());

  await tester.pumpAndSettle();
}

void main() {
  late StubCourtsRepository courts;
  late StubBookingsRepository bookings;

  setUp(() {
    courts = StubCourtsRepository();
    bookings = StubBookingsRepository();
  });

  group('Fluxo público de agendamento', () {
    testWidgets('confirma reserva, apresenta código e atualiza a grade', (
      tester,
    ) async {
      bookings.createHandler = (request) async {
        courts.fetchHandler = (day) async {
          return sampleAvailability(day, firstSlotStatus: SlotStatus.busy);
        };

        return bookingFromRequest(request);
      };

      await openBookingForm(tester, courts: courts, bookings: bookings);

      await fillForm(tester);
      await confirmBooking(tester);

      expect(find.byType(BookingConfirmationPage), findsOneWidget);

      expect(find.text('Reserva confirmada!'), findsOneWidget);

      expect(find.text('Quadra 1'), findsOneWidget);

      expect(find.text('28/11/2026'), findsOneWidget);

      expect(find.text('08:00 - 09:00'), findsOneWidget);

      final code = tester.widget<SelectableText>(
        find.byKey(const ValueKey('booking-confirmation-code')),
      );

      expect(code.data, 'AB12CD34');

      expect(bookings.createCalls, hasLength(1));

      expect(bookings.createCalls.single.customerPhone, '31999991234');

      await tester.ensureVisible(returnButton);
      await tester.tap(returnButton);
      await tester.pumpAndSettle();

      expect(find.byType(BookingConfirmationPage), findsNothing);

      expect(find.byType(AvailabilityGrid), findsOneWidget);

      expect(courts.fetchCalls, [testToday, testToday]);

      final summary = tester.widget<BookingSummary>(
        find.byType(BookingSummary),
      );

      expect(summary.slot, isNull);

      final table = find.descendant(
        of: find.byType(AvailabilityGrid),
        matching: find.byType(DataTable),
      );

      expect(
        find.descendant(of: table, matching: find.text('Ocupado')),
        findsWidgets,
      );

      final availability = await courts.fetchAvailability(testToday);

      expect(availability.courts.first.slots.first.status, SlotStatus.busy);

      await closeApp(tester);
    });

    testWidgets('exibe erros nos campos obrigatórios', (tester) async {
      await openBookingForm(tester, courts: courts, bookings: bookings);

      await confirmBooking(tester);

      expect(find.text('Informe seu nome completo.'), findsOneWidget);

      expect(find.text('Informe seu telefone.'), findsOneWidget);

      expect(bookings.createCalls, isEmpty);

      expect(find.byType(BookingFormPage), findsOneWidget);

      await closeApp(tester);
    });

    testWidgets('retorna à grade quando o horário fica indisponível', (
      tester,
    ) async {
      bookings.createHandler = (_) async {
        courts.fetchHandler = (day) async {
          return sampleAvailability(day, firstSlotStatus: SlotStatus.busy);
        };

        throw const SlotUnavailableException();
      };

      await openBookingForm(tester, courts: courts, bookings: bookings);

      await fillForm(tester);
      await confirmBooking(tester);

      expect(find.byType(BookingFormPage), findsNothing);

      expect(find.byType(AvailabilityGrid), findsOneWidget);

      expect(
        find.textContaining('Este horário não está mais disponível'),
        findsOneWidget,
      );

      expect(courts.fetchCalls, [testToday, testToday]);

      final summary = tester.widget<BookingSummary>(
        find.byType(BookingSummary),
      );

      expect(summary.slot, isNull);

      await closeApp(tester);
    });

    testWidgets('exibe o limite diário e permite escolher outra data', (
      tester,
    ) async {
      bookings.createHandler = (_) async {
        throw const DailyLimitException();
      };

      await openBookingForm(tester, courts: courts, bookings: bookings);

      await fillForm(tester);
      await confirmBooking(tester);

      expect(
        find.textContaining('Você atingiu o limite de 2 reservas'),
        findsOneWidget,
      );

      expect(find.byType(BookingFormPage), findsOneWidget);

      final changeDateButton = find.text('Escolher outra data');

      expect(changeDateButton, findsOneWidget);

      await tester.ensureVisible(changeDateButton);
      await tester.tap(changeDateButton);
      await tester.pumpAndSettle();

      expect(find.byType(AvailabilityGrid), findsOneWidget);

      await closeApp(tester);
    });

    testWidgets('apresenta falha de conexão sem confirmar a reserva', (
      tester,
    ) async {
      bookings.createHandler = (_) async {
        throw const NetworkException();
      };

      await openBookingForm(tester, courts: courts, bookings: bookings);

      await fillForm(tester);
      await confirmBooking(tester);

      expect(
        find.textContaining('Não foi possível confirmar a reserva'),
        findsOneWidget,
      );

      expect(find.byType(BookingConfirmationPage), findsNothing);

      expect(find.byType(BookingFormPage), findsOneWidget);

      final button = tester.widget<FilledButton>(submitButton);

      expect(button.onPressed, isNotNull);

      await closeApp(tester);
    });

    testWidgets('permite copiar o código da reserva', (tester) async {
      String? copiedCode;

      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          final arguments = call.arguments as Map;

          copiedCode = arguments['text'] as String?;
        }

        return null;
      });

      addTearDown(() {
        messenger.setMockMethodCallHandler(SystemChannels.platform, null);
      });

      await openBookingForm(tester, courts: courts, bookings: bookings);

      await fillForm(tester);
      await confirmBooking(tester);

      final copyButton = find.byKey(const ValueKey('booking-copy-code-button'));

      await tester.ensureVisible(copyButton);
      await tester.tap(copyButton);
      await tester.pumpAndSettle();

      expect(copiedCode, 'AB12CD34');

      expect(find.text('Código da reserva copiado!'), findsOneWidget);

      await closeApp(tester);
    });
  });
}
