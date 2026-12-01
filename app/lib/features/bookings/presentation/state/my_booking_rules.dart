import 'package:tennishub/features/bookings/domain/booking.dart';

/// Regras da tela "Minha reserva" que não dependem da API.
abstract final class MyBookingRules {
  /// Até quanto tempo antes do início o cliente pode cancelar ou remarcar
  /// (D02). A API confere de novo; aqui serve para avisar antes.
  static const Duration changeDeadline = Duration(hours: 2);

  /// Letras e números do código da reserva, sem os que se confundem (D06).
  static final RegExp _code = RegExp(r'^[A-HJ-NP-Z2-9]{8}$');

  /// Código em maiúsculas, sem espaços nem traços.
  static String normalizeCode(String value) =>
      value.toUpperCase().replaceAll(RegExp(r'[\s-]'), '');

  static String? validateCode(String? value) {
    final code = normalizeCode(value ?? '');
    if (code.isEmpty) {
      return 'Informe o código da reserva.';
    }
    if (!_code.hasMatch(code)) {
      return 'O código tem 8 letras e números, como K7M4QX9R.';
    }
    return null;
  }

  /// Se a reserva ainda pode ser cancelada ou remarcada pelo cliente.
  static bool canChange(Booking booking, DateTime now) =>
      booking.isConfirmed &&
      booking.startsAt.difference(now) >= changeDeadline;

  /// Se o horário da reserva já começou ou passou.
  static bool hasStarted(Booking booking, DateTime now) =>
      !booking.startsAt.isAfter(now);
}
