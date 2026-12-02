import 'package:tennishub/core/formatting/br_format.dart';
import 'package:tennishub/features/courts/domain/court.dart';
import 'package:tennishub/features/courts/domain/court_schedule.dart';

/// Situação de uma quadra no painel.
enum CourtSituation {
  /// Aceita reservas sem data para sair.
  active,

  /// Ainda aceita reservas, mas sai do sistema numa data marcada.
  leaving,

  /// Já saiu do sistema; fica só no histórico.
  removed,
}

/// Situação da [court] no dia de [today].
CourtSituation courtSituation(Court court, DateTime today) {
  if (court.unavailableFrom == null) {
    return CourtSituation.active;
  }
  return court.isAvailableOn(today)
      ? CourtSituation.leaving
      : CourtSituation.removed;
}

/// Texto da situação da [court] para a lista do painel.
String courtSituationLabel(Court court, DateTime today) {
  final limit = court.unavailableFrom;
  return switch (courtSituation(court, today)) {
    CourtSituation.active => 'Ativa',
    CourtSituation.leaving => 'Sai em ${BrFormat.date(limit!)}',
    CourtSituation.removed => 'Indisponível desde ${BrFormat.date(limit!)}',
  };
}

/// Valida o nome da quadra (mesma regra da API: 2 a 60 caracteres).
String? validateCourtName(String? value) {
  final length = (value ?? '').trim().length;
  return length < 2 || length > 60
      ? 'O nome deve ter entre 2 e 60 caracteres.'
      : null;
}

/// Lê o valor por hora digitado, como `80`, `80,50` ou `R$ 1.200,00`.
///
/// Devolve `null` para campo vazio (valor opcional, D04) e lança
/// [FormatException] quando o texto não é um valor válido.
int? parsePriceCents(String text) {
  final cleaned = text.replaceAll(r'R$', '').replaceAll(' ', '');
  if (cleaned.isEmpty) {
    return null;
  }
  final match = _price.firstMatch(cleaned);
  if (match == null) {
    throw FormatException('Valor inválido: "$text".');
  }
  final reais = int.parse(match.group(1)!.replaceAll('.', ''));
  final cents = int.parse((match.group(2) ?? '').padRight(2, '0'));
  return reais * 100 + cents;
}

final RegExp _price = RegExp(r'^(\d{1,3}(?:\.\d{3})+|\d+)(?:,(\d{1,2}))?$');

/// Valida o campo de valor por hora.
String? validatePrice(String? value) {
  try {
    parsePriceCents(value ?? '');
    return null;
  } on FormatException {
    return 'Informe um valor como 80,00, ou deixe em branco.';
  }
}

/// Valor em centavos para o campo de edição (`80,00`); vazio sem valor.
String priceInputText(int? cents) {
  if (cents == null) {
    return '';
  }
  return '${cents ~/ 100},${(cents % 100).toString().padLeft(2, '0')}';
}

/// Nome dos dias da semana no formato da API (0 = domingo).
const List<String> weekdayNames = [
  'Domingo',
  'Segunda',
  'Terça',
  'Quarta',
  'Quinta',
  'Sexta',
  'Sábado',
];

/// Ordem dos dias nas telas: de segunda a domingo.
const List<int> weekdayDisplayOrder = [1, 2, 3, 4, 5, 6, 0];

/// Hora inteira como `07:00`.
String hourLabel(int hour) => '${hour.toString().padLeft(2, '0')}:00';

/// Faixas de um dia da semana como `07:00 – 12:00, 14:00 – 22:00`, ou
/// `Fechado`.
String describeWeekday(List<OpeningRange> ranges, int weekday) {
  final ofDay = [
    for (final range in ranges)
      if (range.weekday == weekday) range,
  ]..sort((a, b) => a.startHour.compareTo(b.startHour));
  if (ofDay.isEmpty) {
    return 'Fechado';
  }
  return ofDay
      .map(
        (range) =>
            '${hourLabel(range.startHour)} – ${hourLabel(range.endHour)}',
      )
      .join(', ');
}

/// Erros do editor de horários, por dia da semana (0 = domingo).
Map<int, String> validateOpeningRanges(List<OpeningRange> ranges) {
  final errors = <int, String>{};
  for (final range in ranges) {
    if (range.endHour <= range.startHour) {
      errors.putIfAbsent(
        range.weekday,
        () => 'A hora final deve ser maior que a inicial.',
      );
    }
  }
  for (final weekday in {for (final range in ranges) range.weekday}) {
    final ofDay = [
      for (final range in ranges)
        if (range.weekday == weekday) range,
    ];
    if (!errors.containsKey(weekday) && hasOverlappingRanges(ofDay)) {
      errors[weekday] = 'As faixas deste dia se sobrepõem.';
    }
  }
  return errors;
}

/// Próxima faixa sugerida ao acrescentar uma no dia: começa onde a última
/// termina. Devolve `null` se o dia já vai até meia-noite.
OpeningRange? nextRangeFor(List<OpeningRange> ranges, int weekday) {
  final ofDay = [
    for (final range in ranges)
      if (range.weekday == weekday) range,
  ];
  if (ofDay.isEmpty) {
    return OpeningRange(weekday: weekday, startHour: 8, endHour: 18);
  }
  final lastEnd = ofDay
      .map((range) => range.endHour)
      .reduce((a, b) => a > b ? a : b);
  if (lastEnd >= 24) {
    return null;
  }
  return OpeningRange(
    weekday: weekday,
    startHour: lastEnd,
    endHour: lastEnd + 1,
  );
}

/// Valida o horário de um bloqueio.
String? validateBlockHours(int startHour, int endHour) {
  return endHour <= startHour
      ? 'O fim do bloqueio deve ser depois do início.'
      : null;
}
