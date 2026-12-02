import 'package:tennishub/features/bookings/domain/booking.dart';

/// Validações dos dados informados pelo cliente (RF02).
abstract final class BookingValidators {
  /// Valida o nome completo do cliente.
  static String? validateName(String? value) {
    final name = normalizeName(value ?? '');

    if (name.isEmpty) {
      return 'Informe seu nome completo.';
    }

    final parts = name.split(' ');

    if (parts.length < 2) {
      return 'Informe seu nome e sobrenome.';
    }

    if (RegExp(r'\d').hasMatch(name)) {
      return 'O nome não deve conter números.';
    }

    return null;
  }

  /// Valida um telefone celular brasileiro com DDD.
  static String? validatePhone(String? value) {
    final phone = value?.trim() ?? '';

    if (phone.isEmpty) {
      return 'Informe seu telefone.';
    }

    if (!RegExp(r'^[0-9()\s-]+$').hasMatch(phone)) {
      return 'Informe um telefone válido.';
    }

    final digits = onlyDigits(phone);

    if (digits.length != 11) {
      return 'Informe o telefone com DDD e 9 dígitos.';
    }

    if (!RegExp(r'^[1-9]\d9\d{8}$').hasMatch(digits)) {
      return 'Informe um celular válido com DDD.';
    }

    return null;
  }

  /// Remove espaços excedentes do nome.
  static String normalizeName(String value) {
    return value.trim().replaceAll(RegExp(r'\s+'), ' ');
  }

  /// Remove a máscara antes do envio ao repositório.
  static String normalizePhone(String value) {
    return onlyDigits(value);
  }
}
