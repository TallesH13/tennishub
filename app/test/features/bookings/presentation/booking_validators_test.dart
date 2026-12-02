import 'package:flutter_test/flutter_test.dart';
import 'package:tennishub/features/bookings/presentation/validation/booking_validators.dart';

void main() {
  group('Validação do nome', () {
    test('aceita nome e sobrenome', () {
      expect(BookingValidators.validateName('João da Silva'), isNull);
    });

    test('rejeita nome vazio', () {
      expect(BookingValidators.validateName(''), isNotNull);
    });

    test('rejeita nome nulo', () {
      expect(BookingValidators.validateName(null), isNotNull);
    });

    test('rejeita nome sem sobrenome', () {
      expect(BookingValidators.validateName('João'), isNotNull);
    });

    test('rejeita nomes contendo números', () {
      expect(BookingValidators.validateName('João 123'), isNotNull);
    });

    test('aceita nomes com acentos', () {
      expect(BookingValidators.validateName('José Gonçalves'), isNull);
    });

    test('normaliza espaços excedentes', () {
      expect(
        BookingValidators.normalizeName('  João   da   Silva  '),
        'João da Silva',
      );
    });
  });

  group('Validação do telefone', () {
    test('aceita telefone com máscara', () {
      expect(BookingValidators.validatePhone('(31) 99999-1234'), isNull);
    });

    test('aceita telefone sem máscara', () {
      expect(BookingValidators.validatePhone('31999991234'), isNull);
    });

    test('rejeita telefone vazio', () {
      expect(BookingValidators.validatePhone(''), isNotNull);
    });

    test('rejeita telefone incompleto', () {
      expect(BookingValidators.validatePhone('3199999'), isNotNull);
    });

    test('rejeita telefone com letras', () {
      expect(BookingValidators.validatePhone('(31) ABCDE-FGHI'), isNotNull);
    });

    test('rejeita telefone sem o nono dígito', () {
      expect(BookingValidators.validatePhone('(31) 89999-1234'), isNotNull);
    });

    test('rejeita DDD inválido iniciado por zero', () {
      expect(BookingValidators.validatePhone('(01) 99999-1234'), isNotNull);
    });

    test('remove a máscara durante a normalização', () {
      expect(
        BookingValidators.normalizePhone('(31) 99999-1234'),
        '31999991234',
      );
    });
  });
}
