import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tennishub/features/bookings/presentation/validation/phone_input_formatter.dart';

void main() {
  const formatter = PhoneInputFormatter();

  TextEditingValue format(String value) {
    return formatter.formatEditUpdate(
      TextEditingValue.empty,
      TextEditingValue(
        text: value,
        selection: TextSelection.collapsed(offset: value.length),
      ),
    );
  }

  group('Máscara de telefone', () {
    test('formata telefone completo', () {
      expect(format('31999991234').text, '(31) 99999-1234');
    });

    test('formata telefone parcialmente preenchido', () {
      expect(format('31999').text, '(31) 999');
    });

    test('remove caracteres não numéricos', () {
      expect(format('31abc999991234').text, '(31) 99999-1234');
    });

    test('limita a entrada a onze dígitos', () {
      expect(format('319999912345678').text, '(31) 99999-1234');
    });

    test('preserva o campo vazio', () {
      expect(format('').text, isEmpty);
    });

    test('mantém um telefone já formatado', () {
      expect(format('(31) 99999-1234').text, '(31) 99999-1234');
    });

    test('posiciona o cursor no final do telefone', () {
      final result = format('31999991234');

      expect(result.selection.baseOffset, result.text.length);
    });
  });
}
