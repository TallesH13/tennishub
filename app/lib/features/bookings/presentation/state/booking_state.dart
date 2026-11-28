import 'package:tennishub/features/bookings/domain/booking.dart';

/// Estado do envio de uma solicitação de reserva.
enum BookingSubmissionStatus { initial, submitting, success, failure }

/// Motivos de falha durante o agendamento.
enum BookingFailure { invalidInput, slotUnavailable, dailyLimit, requestFailed }

/// Estado da criação de uma reserva pelo cliente.
final class BookingState {
  const BookingState({
    this.status = BookingSubmissionStatus.initial,
    this.booking,
    this.failure,
    this.nameError,
    this.phoneError,
  });

  final BookingSubmissionStatus status;

  /// Reserva retornada pelo repositório após a confirmação.
  final Booking? booking;

  /// Motivo da falha, quando houver.
  final BookingFailure? failure;

  /// Erros específicos dos campos do formulário.
  final String? nameError;
  final String? phoneError;

  bool get isSubmitting => status == BookingSubmissionStatus.submitting;

  bool get isSuccess =>
      status == BookingSubmissionStatus.success && booking != null;

  bool get hasError => status == BookingSubmissionStatus.failure;

  bool get hasValidationErrors => nameError != null || phoneError != null;

  /// Mensagem apresentada ao cliente conforme o erro ocorrido.
  String? get errorMessage {
    return switch (failure) {
      BookingFailure.invalidInput => 'Verifique os dados informados.',

      BookingFailure.slotUnavailable =>
        'Este horário não está mais disponível. '
            'Selecione outro horário.',

      BookingFailure.dailyLimit =>
        'Você atingiu o limite de 2 reservas para esta data. '
            'Selecione outro dia.',

      BookingFailure.requestFailed =>
        'Não foi possível confirmar a reserva. '
            'Verifique sua conexão e a disponibilidade do horário.',

      null => null,
    };
  }
}
