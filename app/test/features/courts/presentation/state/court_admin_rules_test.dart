import 'package:flutter_test/flutter_test.dart';
import 'package:tennishub/features/courts/domain/court.dart';
import 'package:tennishub/features/courts/domain/court_schedule.dart';
import 'package:tennishub/features/courts/presentation/state/court_admin_rules.dart';

final DateTime today = DateTime(2026, 12, 1);

OpeningRange range(int weekday, int start, int end) =>
    OpeningRange(weekday: weekday, startHour: start, endHour: end);

void main() {
  group('valor por hora', () {
    test('aceita os formatos usuais e vazio', () {
      expect(parsePriceCents('80'), 8000);
      expect(parsePriceCents('80,5'), 8050);
      expect(parsePriceCents('80,50'), 8050);
      expect(parsePriceCents(r'R$ 1.200,00'), 120000);
      expect(parsePriceCents('0,99'), 99);
      expect(parsePriceCents('  '), isNull);
    });

    test('recusa texto que não é valor', () {
      expect(() => parsePriceCents('abc'), throwsFormatException);
      expect(() => parsePriceCents('80,'), throwsFormatException);
      expect(validatePrice('1.20'), isNotNull);
      expect(validatePrice('80,00'), isNull);
      expect(validatePrice(null), isNull);
    });

    test('mostra o valor salvo para edição', () {
      expect(priceInputText(8050), '80,50');
      expect(priceInputText(7000), '70,00');
      expect(priceInputText(null), '');
    });
  });

  test('nome da quadra entre 2 e 60 caracteres', () {
    expect(validateCourtName(' Q '), isNotNull);
    expect(validateCourtName('Quadra 1'), isNull);
    expect(validateCourtName('x' * 61), isNotNull);
    expect(validateCourtName(null), isNotNull);
  });

  test('situação da quadra', () {
    const active = Court(id: '1', name: 'Quadra 1');
    final leaving = Court(
      id: '2',
      name: 'Quadra 2',
      unavailableFrom: DateTime(2026, 12, 15),
    );
    final removed = Court(
      id: '3',
      name: 'Quadra 3',
      unavailableFrom: DateTime(2026, 12, 1),
    );

    expect(courtSituation(active, today), CourtSituation.active);
    expect(courtSituationLabel(active, today), 'Ativa');
    expect(courtSituation(leaving, today), CourtSituation.leaving);
    expect(courtSituationLabel(leaving, today), 'Sai em 15/12/2026');
    expect(courtSituation(removed, today), CourtSituation.removed);
    expect(
      courtSituationLabel(removed, today),
      'Indisponível desde 01/12/2026',
    );
  });

  group('editor de horários', () {
    test('hora final precisa ser maior que a inicial', () {
      expect(validateOpeningRanges([range(1, 10, 10)]), {
        1: 'A hora final deve ser maior que a inicial.',
      });
      expect(validateOpeningRanges([range(2, 18, 9)]), {
        2: 'A hora final deve ser maior que a inicial.',
      });
    });

    test('faixas sobrepostas no mesmo dia são recusadas', () {
      final errors = validateOpeningRanges([
        range(1, 7, 12),
        range(1, 11, 18),
        range(2, 7, 12),
        range(2, 12, 18),
      ]);

      expect(errors, {1: 'As faixas deste dia se sobrepõem.'});
      expect(hasOverlappingRanges([range(1, 7, 12), range(2, 8, 10)]), isFalse);
    });

    test('faixas válidas não geram erro', () {
      expect(
        validateOpeningRanges([
          range(1, 7, 12),
          range(1, 14, 22),
          range(0, 8, 14),
        ]),
        isEmpty,
      );
    });

    test('próxima faixa começa onde a última termina', () {
      expect(nextRangeFor([], 3)?.toJson(), {
        'weekday': 3,
        'startHour': 8,
        'endHour': 18,
      });
      expect(nextRangeFor([range(3, 7, 12)], 3)?.toJson(), {
        'weekday': 3,
        'startHour': 12,
        'endHour': 13,
      });
      expect(nextRangeFor([range(3, 7, 24)], 3), isNull);
    });

    test('descreve as faixas de cada dia', () {
      final ranges = [range(1, 14, 22), range(1, 7, 12)];

      expect(describeWeekday(ranges, 1), '07:00 – 12:00, 14:00 – 22:00');
      expect(describeWeekday(ranges, 0), 'Fechado');
      expect(weekdayNames[weekdayDisplayOrder.first], 'Segunda');
      expect(hourLabel(9), '09:00');
    });
  });

  test('bloqueio precisa terminar depois de começar', () {
    expect(validateBlockHours(10, 10), isNotNull);
    expect(validateBlockHours(8, 12), isNull);
  });
}
