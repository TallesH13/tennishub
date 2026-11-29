import 'package:flutter/services.dart';
import 'package:tennishub/features/bookings/domain/booking.dart';

/// Aplica a máscara de telefone celular brasileiro:
/// (DD) 9XXXX-XXXX.
class PhoneInputFormatter extends TextInputFormatter {
  const PhoneInputFormatter();

  static const int maxDigits = 11;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.composing.isValid && !newValue.composing.isCollapsed) {
      return newValue;
    }

    var digits = onlyDigits(newValue.text);

    if (digits.length > maxDigits) {
      digits = digits.substring(0, maxDigits);
    }

    final formatted = _format(digits);

    final selectionEnd = newValue.selection.end;

    final safeOffset = selectionEnd.clamp(0, newValue.text.length).toInt();

    final digitsBeforeCursor = onlyDigits(
      newValue.text.substring(0, safeOffset),
    ).length;

    final cursorOffset = safeOffset == newValue.text.length
        ? formatted.length
        : _cursorPosition(formatted, digitsBeforeCursor);

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: cursorOffset),
      composing: TextRange.empty,
    );
  }

  String _format(String digits) {
    if (digits.isEmpty) {
      return '';
    }

    if (digits.length <= 2) {
      return '($digits';
    }

    final areaCode = digits.substring(0, 2);
    final number = digits.substring(2);

    if (number.length <= 5) {
      return '($areaCode) $number';
    }

    return '($areaCode) '
        '${number.substring(0, 5)}-'
        '${number.substring(5)}';
  }

  int _cursorPosition(String formatted, int digitsBeforeCursor) {
    if (digitsBeforeCursor == 0) {
      return formatted.startsWith('(') ? 1 : 0;
    }

    var digitsFound = 0;

    for (var index = 0; index < formatted.length; index++) {
      if (RegExp(r'\d').hasMatch(formatted[index])) {
        digitsFound++;
      }

      if (digitsFound == digitsBeforeCursor) {
        return index + 1;
      }
    }

    return formatted.length;
  }
}
