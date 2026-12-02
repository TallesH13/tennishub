import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tennishub/core/network/api_exception.dart';
import 'package:tennishub/features/bookings/data/bookings_providers.dart';
import 'package:tennishub/features/bookings/domain/booking.dart';
import 'package:tennishub/features/bookings/presentation/state/booking_state.dart';
import 'package:tennishub/features/bookings/presentation/validation/booking_validators.dart';

/// Controla o fluxo de criação de reservas pelo cliente
/// sem necessidade de autenticação (RF02 e RF03).
class BookingController extends Notifier<BookingState> {
  @override
  BookingState build() {
    return const BookingState();
  }

  /// Valida os dados e solicita a criação de uma reserva.
  Future<void> submit({
    required String courtId,
    required DateTime startsAt,
    required String customerName,
    required String customerPhone,
  }) async {
    // Impede envios simultâneos ou uma nova solicitação
    // após uma reserva já confirmada.
    if (state.isSubmitting || state.isSuccess) {
      return;
    }

    final nameError = BookingValidators.validateName(customerName);

    final phoneError = BookingValidators.validatePhone(customerPhone);

    // Não consulta o repositório se os dados forem inválidos.
    if (nameError != null || phoneError != null) {
      state = BookingState(
        status: BookingSubmissionStatus.failure,
        failure: BookingFailure.invalidInput,
        nameError: nameError,
        phoneError: phoneError,
      );

      return;
    }

    final request = BookingRequest(
      courtId: courtId,
      startsAt: startsAt,
      customerName: BookingValidators.normalizeName(customerName),
      customerPhone: BookingValidators.normalizePhone(customerPhone),
    );

    state = const BookingState(status: BookingSubmissionStatus.submitting);

    try {
      final repository = ref.read(bookingsRepositoryProvider);

      final booking = await repository.createBooking(request);

      if (!ref.mounted) {
        return;
      }

      state = BookingState(
        status: BookingSubmissionStatus.success,
        booking: booking,
      );
    } on SlotUnavailableException {
      if (!ref.mounted) {
        return;
      }

      state = const BookingState(
        status: BookingSubmissionStatus.failure,
        failure: BookingFailure.slotUnavailable,
      );
    } on DailyLimitException {
      if (!ref.mounted) {
        return;
      }

      state = const BookingState(
        status: BookingSubmissionStatus.failure,
        failure: BookingFailure.dailyLimit,
      );
    } on Exception {
      if (!ref.mounted) {
        return;
      }

      state = const BookingState(
        status: BookingSubmissionStatus.failure,
        failure: BookingFailure.requestFailed,
      );
    }
  }

  /// Limpa o estado para iniciar um novo agendamento.
  void reset() {
    if (state.isSubmitting) {
      return;
    }

    state = const BookingState();
  }
}

/// Provider do controlador de agendamento.
final bookingControllerProvider =
    NotifierProvider.autoDispose<BookingController, BookingState>(
      BookingController.new,
    );
