import 'package:tennishub/features/bookings/domain/booking.dart';

/// Situação de um agendamento na lista do painel.
enum BookingSituation {
  confirmed,

  /// Confirmado, já movido pelo proprietário.
  relocated,

  /// Confirmado, mas ficou fora do horário de funcionamento.
  needsRelocation,

  cancelledByCustomer,
  cancelledByOwner,
}

BookingSituation bookingSituation(Booking booking) {
  if (!booking.isConfirmed) {
    return booking.cancelledBy == CancelledBy.owner
        ? BookingSituation.cancelledByOwner
        : BookingSituation.cancelledByCustomer;
  }
  if (booking.needsRelocation) {
    return BookingSituation.needsRelocation;
  }
  return booking.relocationReason == null
      ? BookingSituation.confirmed
      : BookingSituation.relocated;
}

String bookingSituationLabel(BookingSituation situation) {
  return switch (situation) {
    BookingSituation.confirmed => 'Confirmada',
    BookingSituation.relocated => 'Realocada',
    BookingSituation.needsRelocation => 'Precisa realocar',
    BookingSituation.cancelledByCustomer => 'Cancelada pelo cliente',
    BookingSituation.cancelledByOwner => 'Cancelada pelo clube',
  };
}

/// Motivo da realocação ou do cancelamento, para mostrar junto da situação.
String? bookingSituationReason(Booking booking) {
  return booking.isConfirmed
      ? booking.relocationReason
      : booking.cancellationReason;
}

/// Tamanho mínimo e máximo do motivo, como na API.
const int minReasonLength = 3;
const int maxReasonLength = 500;

/// Valida o motivo de realocação ou cancelamento (obrigatório).
String? validateReason(String? value) {
  final reason = value?.trim() ?? '';
  if (reason.isEmpty) {
    return 'Informe o motivo.';
  }
  if (reason.length < minReasonLength) {
    return 'O motivo deve ter pelo menos $minReasonLength caracteres.';
  }
  if (reason.length > maxReasonLength) {
    return 'O motivo deve ter no máximo $maxReasonLength caracteres.';
  }
  return null;
}

/// Valida o período dos filtros. As duas datas são opcionais.
String? validatePeriod(DateTime? from, DateTime? to) {
  if (from != null && to != null && to.isBefore(from)) {
    return 'A data final não pode ser anterior à inicial.';
  }
  return null;
}

/// Resumo da página, como "120 agendamentos" ou "51–100 de 120 agendamentos".
String bookingPageSummary(BookingPage page) {
  if (page.total == 1) {
    return '1 agendamento';
  }
  if (!page.hasPrevious && !page.hasNext) {
    return '${page.total} agendamentos';
  }
  return '${page.firstItem}–${page.lastItem} de ${page.total} agendamentos';
}
