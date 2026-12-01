import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tennishub/core/fake/fake_backend.dart';
import 'package:tennishub/features/bookings/data/bookings_providers.dart';
import 'package:tennishub/features/bookings/data/fake_bookings_repository.dart';
import 'package:tennishub/features/bookings/domain/booking.dart';
import 'package:tennishub/features/bookings/presentation/state/my_booking_controller.dart';
import 'package:tennishub/features/bookings/presentation/state/my_booking_rules.dart';
import 'package:tennishub/features/bookings/presentation/state/my_booking_state.dart';

/// Terça, 01/12/2026, 9h. A reserva de teste é na quarta, às 10h.
final DateTime tuesday9am = DateTime(2026, 12, 1, 9);
final DateTime wednesday10am = DateTime(2026, 12, 2, 10);
const String phone = '(31) 99251-7740';

void main() {
  late DateTime now;
  late FakeBackend backend;
  late ProviderContainer container;
  late MyBookingController controller;
  late Booking booking;

  MyBookingState readState() => container.read(myBookingControllerProvider);

  setUp(() {
    now = tuesday9am;
    backend = FakeBackend(clock: () => now);
    booking = backend.createBooking(
      BookingRequest(
        courtId: '1',
        startsAt: wednesday10am,
        customerName: 'Lucas Teixeira',
        customerPhone: phone,
      ),
    );

    container = ProviderContainer(
      overrides: [
        bookingsRepositoryProvider.overrideWithValue(
          FakeBookingsRepository(backend),
        ),
      ],
    );
    // Mantém o provider autoDispose ativo durante o teste.
    container.listen(myBookingControllerProvider, (_, _) {});
    controller = container.read(myBookingControllerProvider.notifier);
  });

  tearDown(() => container.dispose());

  group('Minha reserva', () {
    test(
      'localiza a reserva com código e telefone em qualquer formato',
      () async {
        await controller.search(
          code: ' ${booking.code.toLowerCase()} ',
          phone: phone,
        );

        final state = readState();
        expect(state.booking?.id, booking.id);
        expect(state.booking?.courtName, 'Quadra 1');
        expect(state.booking?.startsAt, wednesday10am);
        expect(state.errorMessage, isNull);
      },
    );

    test('dados errados mostram "reserva não encontrada"', () async {
      await controller.search(code: 'ABCDEFGH', phone: phone);

      expect(readState().booking, isNull);
      expect(readState().errorMessage, MyBookingMessages.notFound);
    });

    test('campos inválidos são apontados sem chamar a API', () async {
      await controller.search(code: 'ABC', phone: '3199');

      final state = readState();
      expect(state.codeError, isNotNull);
      expect(state.phoneError, isNotNull);
      expect(state.errorMessage, isNull);
    });

    test('muitas tentativas erradas pedem para aguardar', () async {
      for (var i = 0; i < FakeBackend.maxLookupFailures; i++) {
        await controller.search(code: 'ABCDEFGH', phone: phone);
      }

      await controller.search(code: booking.code, phone: phone);

      expect(readState().booking, isNull);
      expect(readState().errorMessage, MyBookingMessages.tooManyAttempts);
    });

    test('cancela dentro do prazo e mostra o resultado', () async {
      await controller.search(code: booking.code, phone: phone);

      await controller.cancel();

      final state = readState();
      expect(state.booking?.status, BookingStatus.cancelled);
      expect(state.outcome, MyBookingOutcome.cancelled);
      expect(state.activity, MyBookingActivity.idle);
    });

    test('fora do prazo, explica e não cancela', () async {
      await controller.search(code: booking.code, phone: phone);
      now = DateTime(2026, 12, 2, 8, 30);

      await controller.cancel();

      final state = readState();
      expect(state.booking?.isConfirmed, isTrue);
      expect(state.deadlinePassed, isTrue);
      expect(state.errorMessage, MyBookingMessages.deadlinePassed);
      expect(MyBookingRules.canChange(state.booking!, now), isFalse);
    });

    test('remarca para outro horário livre mantendo o código', () async {
      await controller.search(code: booking.code, phone: phone);

      final moved = await controller.reschedule(
        courtId: '2',
        startsAt: DateTime(2026, 12, 2, 11),
      );

      final state = readState();
      expect(moved, isTrue);
      expect(state.booking?.code, booking.code);
      expect(state.booking?.courtName, 'Quadra 2');
      expect(state.booking?.startsAt, DateTime(2026, 12, 2, 11));
      expect(state.outcome, MyBookingOutcome.rescheduled);
    });

    test('remarcar para horário ocupado mantém a reserva e avisa', () async {
      await controller.search(code: booking.code, phone: phone);

      // A Quadra 1 já tem reserva de exemplo às 18h de quarta.
      final moved = await controller.reschedule(
        courtId: '1',
        startsAt: DateTime(2026, 12, 2, 18),
      );

      final state = readState();
      expect(moved, isFalse);
      expect(state.booking?.startsAt, wednesday10am);
      expect(state.errorMessage, isNotNull);
    });

    test('remarcar para o mesmo horário é recusado', () async {
      await controller.search(code: booking.code, phone: phone);

      final moved = await controller.reschedule(
        courtId: '1',
        startsAt: wednesday10am,
      );

      expect(moved, isFalse);
      expect(readState().errorMessage, MyBookingMessages.sameSlot);
    });

    test('"buscar outra reserva" volta ao início', () async {
      await controller.search(code: booking.code, phone: phone);

      controller.reset();

      expect(readState().booking, isNull);
      expect(readState().code, isEmpty);
    });
  });

  group('Regras de Minha reserva', () {
    test('o código aceita minúsculas, espaços e traço', () {
      expect(MyBookingRules.normalizeCode(' k7m4-qx9r '), 'K7M4QX9R');
      expect(MyBookingRules.validateCode('k7m4 qx9r'), isNull);
    });

    test('o código recusa tamanho errado e letras que se confundem', () {
      expect(MyBookingRules.validateCode(''), isNotNull);
      expect(MyBookingRules.validateCode('K7M4QX9'), isNotNull);
      expect(MyBookingRules.validateCode('K7M4QX9O'), isNotNull);
      expect(MyBookingRules.validateCode('K7M4QX91'), isNotNull);
    });

    test('pode alterar até 2 horas antes do início', () {
      expect(
        MyBookingRules.canChange(booking, DateTime(2026, 12, 2, 8)),
        isTrue,
      );
      expect(
        MyBookingRules.canChange(booking, DateTime(2026, 12, 2, 8, 1)),
        isFalse,
      );
      expect(
        MyBookingRules.canChange(
          booking.copyWith(status: BookingStatus.cancelled),
          tuesday9am,
        ),
        isFalse,
      );
    });
  });
}
