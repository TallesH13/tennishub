import 'package:flutter_test/flutter_test.dart';
import 'package:tennishub/features/bookings/domain/booking.dart';
import 'package:tennishub/features/bookings/presentation/state/owner_bookings_rules.dart';

final Booking confirmed = Booking(
  id: '1',
  code: 'K7M4QX9R',
  courtId: '1',
  courtName: 'Quadra 1',
  startsAt: DateTime(2026, 12, 2, 18),
  customerName: 'Ana Paula Ribeiro',
  customerPhone: '31987654321',
  status: BookingStatus.confirmed,
);

BookingPage pageOf({required int total, required int page, int items = 50}) {
  return BookingPage(
    bookings: List.filled(items, confirmed),
    total: total,
    page: page,
    pageSize: BookingQuery.pageSize,
  );
}

void main() {
  group('situação', () {
    test('confirmada, realocada e precisando realocar', () {
      final relocated = confirmed.copyWith(relocationReason: 'Chuva');
      final outsideHours = confirmed.copyWith(needsRelocation: true);

      expect(bookingSituation(confirmed), BookingSituation.confirmed);
      expect(bookingSituation(relocated), BookingSituation.relocated);
      expect(bookingSituation(outsideHours), BookingSituation.needsRelocation);
      expect(bookingSituationReason(confirmed), isNull);
      expect(bookingSituationReason(relocated), 'Chuva');
    });

    test('cancelada pelo cliente ou pelo clube, com o motivo', () {
      final byCustomer = confirmed.copyWith(
        status: BookingStatus.cancelled,
        cancelledBy: CancelledBy.customer,
      );
      final byOwner = confirmed.copyWith(
        status: BookingStatus.cancelled,
        cancelledBy: CancelledBy.owner,
        cancellationReason: 'Manutenção',
      );

      expect(
        bookingSituation(byCustomer),
        BookingSituation.cancelledByCustomer,
      );
      expect(bookingSituation(byOwner), BookingSituation.cancelledByOwner);
      expect(bookingSituationReason(byOwner), 'Manutenção');
    });

    test('cada situação tem um texto', () {
      expect(BookingSituation.values.map(bookingSituationLabel), [
        'Confirmada',
        'Realocada',
        'Precisa realocar',
        'Cancelada pelo cliente',
        'Cancelada pelo clube',
      ]);
    });
  });

  test('motivo é obrigatório, com 3 a 500 caracteres', () {
    expect(validateReason(null), 'Informe o motivo.');
    expect(validateReason('   '), 'Informe o motivo.');
    expect(validateReason('ok'), 'O motivo deve ter pelo menos 3 caracteres.');
    expect(
      validateReason('a' * 501),
      'O motivo deve ter no máximo 500 caracteres.',
    );
    expect(validateReason(' Chuva forte '), isNull);
  });

  test('data final não pode ser antes da inicial', () {
    final first = DateTime(2026, 12, 2);
    final second = DateTime(2026, 12, 3);

    expect(
      validatePeriod(second, first),
      'A data final não pode ser anterior à inicial.',
    );
    expect(validatePeriod(first, first), isNull);
    expect(validatePeriod(first, null), isNull);
    expect(validatePeriod(null, first), isNull);
  });

  test('resumo da página', () {
    expect(
      bookingPageSummary(pageOf(total: 1, page: 1, items: 1)),
      '1 agendamento',
    );
    expect(
      bookingPageSummary(pageOf(total: 8, page: 1, items: 8)),
      '8 agendamentos',
    );
    expect(
      bookingPageSummary(pageOf(total: 120, page: 1)),
      '1–50 de 120 agendamentos',
    );
    expect(
      bookingPageSummary(pageOf(total: 120, page: 3, items: 20)),
      '101–120 de 120 agendamentos',
    );
  });

  test('filtros iguais são iguais, e mudar a página mantém os filtros', () {
    final query = BookingQuery(
      from: DateTime(2026, 12, 2),
      courtId: '1',
      client: 'Ana',
    );

    expect(query.atPage(1), query);
    expect(query.atPage(1).hashCode, query.hashCode);
    expect(query.atPage(2), isNot(query));
    expect(query.atPage(2).client, 'Ana');
  });
}
