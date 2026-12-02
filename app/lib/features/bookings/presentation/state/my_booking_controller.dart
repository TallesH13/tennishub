import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tennishub/core/network/api_exception.dart';
import 'package:tennishub/features/bookings/data/bookings_providers.dart';
import 'package:tennishub/features/bookings/domain/booking.dart';
import 'package:tennishub/features/bookings/presentation/state/my_booking_rules.dart';
import 'package:tennishub/features/bookings/presentation/state/my_booking_state.dart';
import 'package:tennishub/features/bookings/presentation/validation/booking_validators.dart';

/// Mensagens da tela "Minha reserva".
abstract final class MyBookingMessages {
  static const String notFound =
      'Reserva não encontrada. Confira o código e o telefone usados na reserva.';

  static const String tooManyAttempts =
      'Muitas tentativas seguidas. Aguarde alguns minutos e tente de novo.';

  static const String deadlinePassed =
      'Não é mais possível cancelar ou remarcar pelo site: faltam menos de '
      '2 horas para o jogo. Fale com o proprietário da quadra.';

  static const String alreadyStarted =
      'O horário desta reserva já começou ou já passou e ela não pode mais '
      'ser alterada.';

  static const String alreadyCancelled = 'Esta reserva já foi cancelada.';

  static const String sameSlot =
      'A reserva já está nesse horário. Escolha outro dia ou horário.';

  static const String failed =
      'Não foi possível concluir. Verifique sua conexão e tente de novo.';
}

/// Controla a consulta, o cancelamento e a remarcação pelo cliente, sem
/// login, com o código e o telefone da reserva (RF04).
class MyBookingController extends Notifier<MyBookingState> {
  @override
  MyBookingState build() => const MyBookingState();

  /// Localiza a reserva. Os campos são conferidos antes de chamar a API.
  Future<void> search({required String code, required String phone}) async {
    if (state.isBusy) {
      return;
    }

    final codeError = MyBookingRules.validateCode(code);
    final phoneError = BookingValidators.validatePhone(phone);
    if (codeError != null || phoneError != null) {
      state = MyBookingState(
        code: code,
        phone: phone,
        codeError: codeError,
        phoneError: phoneError,
      );
      return;
    }

    final normalizedCode = MyBookingRules.normalizeCode(code);
    final digits = BookingValidators.normalizePhone(phone);
    state = MyBookingState(
      activity: MyBookingActivity.searching,
      code: normalizedCode,
      phone: digits,
    );

    try {
      final booking = await ref
          .read(bookingsRepositoryProvider)
          .findBooking(code: normalizedCode, phone: digits);
      if (!ref.mounted) return;
      state = MyBookingState(
        booking: booking,
        code: normalizedCode,
        phone: digits,
      );
    } on Exception catch (error) {
      if (!ref.mounted) return;
      state = MyBookingState(
        code: normalizedCode,
        phone: digits,
        errorMessage: _searchMessage(error),
      );
    }
  }

  /// Cancela a reserva localizada. A confirmação fica com a tela.
  Future<void> cancel() async {
    if (state.isBusy || !state.hasBooking) {
      return;
    }

    state = state.copyWith(
      activity: MyBookingActivity.cancelling,
      clearError: true,
      clearOutcome: true,
    );
    try {
      final booking = await ref
          .read(bookingsRepositoryProvider)
          .cancelBooking(code: state.code, phone: state.phone);
      if (!ref.mounted) return;
      state = state.copyWith(
        activity: MyBookingActivity.idle,
        booking: booking,
        outcome: MyBookingOutcome.cancelled,
      );
    } on Exception catch (error) {
      if (!ref.mounted) return;
      _failChange(error);
    }
  }

  /// Troca o dia, o horário ou a quadra, mantendo o código. Devolve se deu
  /// certo, para a tela fechar a grade de horários.
  Future<bool> reschedule({
    required String courtId,
    required DateTime startsAt,
  }) async {
    if (state.isBusy || !state.hasBooking) {
      return false;
    }

    state = state.copyWith(
      activity: MyBookingActivity.rescheduling,
      clearError: true,
      clearOutcome: true,
    );
    try {
      final booking = await ref
          .read(bookingsRepositoryProvider)
          .rescheduleBooking(
            code: state.code,
            phone: state.phone,
            courtId: courtId,
            startsAt: startsAt,
          );
      if (!ref.mounted) return false;
      state = state.copyWith(
        activity: MyBookingActivity.idle,
        booking: booking,
        outcome: MyBookingOutcome.rescheduled,
      );
      return true;
    } on Exception catch (error) {
      if (!ref.mounted) return false;
      _failChange(error);
      return false;
    }
  }

  /// Volta para a busca, para consultar outra reserva.
  void reset() {
    if (!state.isBusy) {
      state = const MyBookingState();
    }
  }

  void _failChange(Exception error) {
    final booking = state.booking;
    bool isCode(String code) =>
        error is ConflictException && error.code == code;

    state = state.copyWith(
      activity: MyBookingActivity.idle,
      errorMessage: _changeMessage(error),
      deadlinePassed:
          isCode('CHANGE_DEADLINE_PASSED') || isCode('BOOKING_ALREADY_STARTED'),
      // A reserva foi cancelada por outra pessoa enquanto a tela estava aberta.
      booking: isCode('BOOKING_ALREADY_CANCELLED') && booking != null
          ? booking.copyWith(status: BookingStatus.cancelled)
          : null,
    );
  }

  static String _searchMessage(Exception error) => switch (error) {
    NotFoundException() => MyBookingMessages.notFound,
    TooManyAttemptsException() => MyBookingMessages.tooManyAttempts,
    ValidationException() => MyBookingMessages.notFound,
    ApiException(:final message) => message,
    _ => MyBookingMessages.failed,
  };

  static String _changeMessage(Exception error) => switch (error) {
    ConflictException(code: 'CHANGE_DEADLINE_PASSED') =>
      MyBookingMessages.deadlinePassed,
    ConflictException(code: 'BOOKING_ALREADY_STARTED') =>
      MyBookingMessages.alreadyStarted,
    ConflictException(code: 'BOOKING_ALREADY_CANCELLED') =>
      MyBookingMessages.alreadyCancelled,
    ConflictException(code: 'BOOKING_SAME_SLOT') => MyBookingMessages.sameSlot,
    NotFoundException() => MyBookingMessages.notFound,
    TooManyAttemptsException() => MyBookingMessages.tooManyAttempts,
    ApiException(:final message) => message,
    _ => MyBookingMessages.failed,
  };
}

final myBookingControllerProvider =
    NotifierProvider.autoDispose<MyBookingController, MyBookingState>(
      MyBookingController.new,
    );
