import 'package:tennishub/features/bookings/domain/booking.dart';

/// O que a tela "Minha reserva" está fazendo agora.
enum MyBookingActivity { idle, searching, cancelling, rescheduling }

/// Resultado de uma ação concluída, para mostrar a mensagem certa.
enum MyBookingOutcome { cancelled, rescheduled }

/// Estado da tela "Minha reserva" (RF04, HU05).
final class MyBookingState {
  const MyBookingState({
    this.activity = MyBookingActivity.idle,
    this.booking,
    this.code = '',
    this.phone = '',
    this.errorMessage,
    this.codeError,
    this.phoneError,
    this.outcome,
    this.deadlinePassed = false,
  });

  final MyBookingActivity activity;

  /// Reserva localizada pelo código e pelo telefone.
  final Booking? booking;

  /// Código e telefone usados na busca, repetidos ao cancelar e remarcar.
  final String code;
  final String phone;

  /// Erro geral, como "reserva não encontrada" ou "muitas tentativas".
  final String? errorMessage;

  /// Erros dos campos da busca.
  final String? codeError;
  final String? phoneError;

  /// Última ação concluída com sucesso.
  final MyBookingOutcome? outcome;

  /// A API recusou a alteração por causa do prazo, mesmo que o relógio do
  /// aparelho diga outra coisa.
  final bool deadlinePassed;

  bool get isBusy => activity != MyBookingActivity.idle;

  bool get hasBooking => booking != null;

  MyBookingState copyWith({
    MyBookingActivity? activity,
    Booking? booking,
    String? errorMessage,
    MyBookingOutcome? outcome,
    bool? deadlinePassed,
    bool clearError = false,
    bool clearOutcome = false,
  }) {
    return MyBookingState(
      activity: activity ?? this.activity,
      booking: booking ?? this.booking,
      code: code,
      phone: phone,
      errorMessage: clearError ? null : errorMessage ?? this.errorMessage,
      outcome: clearOutcome ? null : outcome ?? this.outcome,
      deadlinePassed: deadlinePassed ?? this.deadlinePassed,
    );
  }
}
