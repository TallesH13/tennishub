import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tennishub/core/network/api_exception.dart';
import 'package:tennishub/features/bookings/data/bookings_providers.dart';
import 'package:tennishub/features/bookings/domain/booking.dart';
import 'package:tennishub/features/bookings/presentation/state/booking_controller.dart';
import 'package:tennishub/features/bookings/presentation/state/booking_state.dart';

import '../support/booking_test_support.dart';

void main() {
  late StubBookingsRepository repository;
  late ProviderContainer container;
  late BookingController controller;

  final startsAt = DateTime(2026, 11, 28, 8);

  BookingState readState() {
    return container.read(bookingControllerProvider);
  }

  Future<void> submit({
    String name = 'João da Silva',
    String phone = '(31) 99999-1234',
  }) {
    return controller.submit(
      courtId: 'court-1',
      startsAt: startsAt,
      customerName: name,
      customerPhone: phone,
    );
  }

  setUp(() {
    repository = StubBookingsRepository();

    container = ProviderContainer(
      overrides: [bookingsRepositoryProvider.overrideWithValue(repository)],
    );

    // Mantém o provider autoDispose ativo durante o teste.
    container.listen(bookingControllerProvider, (_, _) {});

    controller = container.read(bookingControllerProvider.notifier);
  });

  tearDown(() {
    container.dispose();
  });

  group('Controlador de agendamento', () {
    test('inicia sem reserva ou erro', () {
      final state = readState();

      expect(state.status, BookingSubmissionStatus.initial);

      expect(state.booking, isNull);
      expect(state.failure, isNull);
      expect(state.isSubmitting, isFalse);
    });

    test('confirma uma reserva válida', () async {
      await submit();

      final state = readState();

      expect(state.isSuccess, isTrue);
      expect(state.booking, isNotNull);
      expect(state.booking?.code, 'AB12CD34');
      expect(state.booking?.courtId, 'court-1');
      expect(state.booking?.startsAt, startsAt);

      expect(repository.createCalls, hasLength(1));
    });

    test('normaliza os dados antes de enviar', () async {
      await submit(name: '  João   da Silva  ', phone: '(31) 99999-1234');

      final request = repository.createCalls.single;

      expect(request.customerName, 'João da Silva');

      expect(request.customerPhone, '31999991234');
    });

    test('não envia dados inválidos ao repositório', () async {
      await submit(name: 'João', phone: '123');

      final state = readState();

      expect(state.failure, BookingFailure.invalidInput);

      expect(state.nameError, isNotNull);
      expect(state.phoneError, isNotNull);
      expect(state.booking, isNull);

      expect(repository.createCalls, isEmpty);
    });

    test('trata horário indisponível', () async {
      repository.createHandler = (_) async {
        throw const SlotUnavailableException();
      };

      await submit();

      expect(readState().failure, BookingFailure.slotUnavailable);

      expect(readState().hasError, isTrue);
      expect(readState().booking, isNull);
    });

    test('trata o limite diário de reservas', () async {
      repository.createHandler = (_) async {
        throw const DailyLimitException();
      };

      await submit();

      expect(readState().failure, BookingFailure.dailyLimit);

      expect(readState().hasError, isTrue);
      expect(readState().booking, isNull);
    });

    test('trata falha de conexão', () async {
      repository.createHandler = (_) async {
        throw const NetworkException();
      };

      await submit();

      expect(readState().failure, BookingFailure.requestFailed);

      expect(readState().isSubmitting, isFalse);
      expect(readState().booking, isNull);
    });

    test('permite nova tentativa após falha', () async {
      repository.createHandler = (_) async {
        throw const NetworkException();
      };

      await submit();

      expect(readState().hasError, isTrue);

      repository.createHandler = null;

      await submit();

      expect(readState().isSuccess, isTrue);
      expect(repository.createCalls, hasLength(2));
    });

    test('impede envios simultâneos duplicados', () async {
      final response = Completer<Booking>();

      repository.createHandler = (_) {
        return response.future;
      };

      final firstRequest = submit();

      expect(readState().isSubmitting, isTrue);

      await submit();

      expect(repository.createCalls, hasLength(1));

      response.complete(bookingFromRequest(repository.createCalls.single));

      await firstRequest;

      expect(readState().isSuccess, isTrue);
    });

    test('impede novo envio após confirmação', () async {
      await submit();
      await submit();

      expect(repository.createCalls, hasLength(1));
      expect(readState().isSuccess, isTrue);
    });

    test('reinicializa o estado após confirmação', () async {
      await submit();

      expect(readState().isSuccess, isTrue);

      controller.reset();

      expect(readState().status, BookingSubmissionStatus.initial);

      expect(readState().booking, isNull);
    });
  });
}
