import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tennishub/core/formatting/br_date_input_formatter.dart';
import 'package:tennishub/core/formatting/br_format.dart';
import 'package:tennishub/core/network/api_exception.dart';
import 'package:tennishub/core/theme/app_spacing.dart';
import 'package:tennishub/core/time/clock.dart';
import 'package:tennishub/core/widgets/message_banner.dart';
import 'package:tennishub/features/courts/data/courts_providers.dart';
import 'package:tennishub/features/courts/domain/court_schedule.dart';
import 'package:tennishub/features/courts/presentation/state/court_admin_providers.dart';
import 'package:tennishub/features/courts/presentation/state/court_admin_rules.dart';

/// Chaves dos diálogos de horários, usadas nos testes.
abstract final class ScheduleDialogKeys {
  static const validFrom = Key('opening-hours-valid-from');
  static const save = Key('opening-hours-save');
  static const blockDate = Key('block-date');
  static const blockStart = Key('block-start');
  static const blockEnd = Key('block-end');
  static const blockReason = Key('block-reason');
  static const saveBlock = Key('block-save');

  static Key addRange(int weekday) => Key('opening-hours-add-$weekday');

  static Key rangeStart(int weekday, int index) =>
      Key('opening-hours-start-$weekday-$index');

  static Key rangeEnd(int weekday, int index) =>
      Key('opening-hours-end-$weekday-$index');

  static Key removeRange(int weekday, int index) =>
      Key('opening-hours-remove-$weekday-$index');

  static Key weekdayError(int weekday) => Key('opening-hours-error-$weekday');
}

DateTime _dateOnly(DateTime value) =>
    DateTime(value.year, value.month, value.day);

String? _validateFutureDate(String? value, DateTime today) {
  final date = BrFormat.parseDate(value ?? '');
  if (date == null) {
    return 'Informe a data no formato dd/mm/aaaa.';
  }
  return date.isBefore(today) ? 'A data não pode ser no passado.' : null;
}

/// Abre o editor do horário semanal. Devolve quantas reservas ficaram fora
/// do novo horário, ou `null` se o proprietário cancelar.
Future<int?> showOpeningHoursDialog(
  BuildContext context, {
  required String courtId,
  OpeningHours? current,
}) {
  return showDialog<int>(
    context: context,
    builder: (_) => OpeningHoursDialog(courtId: courtId, current: current),
  );
}

/// Abre o cadastro de bloqueio de um dia ou horário.
Future<void> showBlockDialog(BuildContext context, {required String courtId}) {
  return showDialog<void>(
    context: context,
    builder: (_) => BlockDialog(courtId: courtId),
  );
}

/// Editor do horário semanal da quadra, com data de início (RF07).
class OpeningHoursDialog extends ConsumerStatefulWidget {
  const OpeningHoursDialog({super.key, required this.courtId, this.current});

  final String courtId;

  /// Horário em vigor, usado como ponto de partida.
  final OpeningHours? current;

  @override
  ConsumerState<OpeningHoursDialog> createState() => _OpeningHoursDialogState();
}

class _OpeningHoursDialogState extends ConsumerState<OpeningHoursDialog> {
  final _formKey = GlobalKey<FormState>();
  late final DateTime _today = _dateOnly(ref.read(clockProvider)());
  late final _validFrom = TextEditingController(text: BrFormat.date(_today));
  late List<OpeningRange> _ranges = [...?widget.current?.ranges];
  Map<int, String> _errors = const {};
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _validFrom.dispose();
    super.dispose();
  }

  List<OpeningRange> _rangesOf(int weekday) => [
    for (final range in _ranges)
      if (range.weekday == weekday) range,
  ];

  void _replaceRange(OpeningRange old, OpeningRange updated) {
    setState(() {
      _ranges = [
        for (final range in _ranges) identical(range, old) ? updated : range,
      ];
      _errors = const {};
    });
  }

  void _addRange(int weekday) {
    final next = nextRangeFor(_ranges, weekday);
    if (next != null) {
      setState(() => _ranges = [..._ranges, next]);
    }
  }

  void _removeRange(OpeningRange range) {
    setState(() {
      _ranges = [
        for (final item in _ranges)
          if (!identical(item, range)) item,
      ];
      _errors = const {};
    });
  }

  Future<void> _save() async {
    final validDate = _formKey.currentState?.validate() ?? false;
    final errors = validateOpeningRanges(_ranges);
    setState(() => _errors = errors);
    if (_saving || !validDate || errors.isNotEmpty) {
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });

    final OpeningHoursUpdate update;
    try {
      update = await ref
          .read(courtScheduleRepositoryProvider)
          .saveOpeningHours(
            widget.courtId,
            OpeningHours(
              validFrom: BrFormat.parseDate(_validFrom.text)!,
              ranges: _ranges,
            ),
          );
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _saving = false;
        _error = error.message;
      });
      return;
    }

    if (!mounted) {
      return;
    }
    ref.invalidate(courtScheduleProvider(widget.courtId));
    Navigator.of(context).pop(update.affectedBookings);
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;

    return AlertDialog(
      title: const Text('Horário de funcionamento'),
      content: SizedBox(
        width: 620,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (error != null) ...[
                  MessageBanner(message: error),
                  const SizedBox(height: AppSpacing.lg),
                ],
                SizedBox(
                  width: 240,
                  child: TextFormField(
                    key: ScheduleDialogKeys.validFrom,
                    controller: _validFrom,
                    keyboardType: TextInputType.datetime,
                    inputFormatters: const [BrDateInputFormatter()],
                    decoration: const InputDecoration(
                      labelText: 'Vale a partir de',
                      hintText: 'dd/mm/aaaa',
                    ),
                    validator: (value) => _validateFutureDate(value, _today),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                const Text(
                  'Cada faixa libera horários de 1 hora. Reservas que ficarem fora '
                  'do novo horário aparecem em Agendamentos para realocação.',
                ),
                const SizedBox(height: AppSpacing.md),
                for (final weekday in weekdayDisplayOrder)
                  _weekdayRow(context, weekday),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          key: ScheduleDialogKeys.save,
          onPressed: _saving ? null : _save,
          child: Text(_saving ? 'Salvando…' : 'Salvar horário'),
        ),
      ],
    );
  }

  Widget _weekdayRow(BuildContext context, int weekday) {
    final ranges = _rangesOf(weekday);
    final error = _errors[weekday];

    return Container(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(
            color: Theme.of(context).colorScheme.outlineVariant,
          ),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 96,
            child: Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Text(
                weekdayNames[weekday],
                style: const TextStyle(fontWeight: FontWeight.w500),
              ),
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (ranges.isEmpty)
                  const Padding(
                    padding: EdgeInsets.only(top: 14),
                    child: Text('Fechado'),
                  ),
                for (final (index, range) in ranges.indexed)
                  Row(
                    children: [
                      _HourDropdown(
                        key: ScheduleDialogKeys.rangeStart(weekday, index),
                        value: range.startHour,
                        hours: [for (var hour = 0; hour < 24; hour++) hour],
                        onChanged: (hour) => _replaceRange(
                          range,
                          OpeningRange(
                            weekday: weekday,
                            startHour: hour,
                            endHour: range.endHour,
                          ),
                        ),
                      ),
                      const Padding(
                        padding: EdgeInsets.symmetric(
                          horizontal: AppSpacing.sm,
                        ),
                        child: Text('até'),
                      ),
                      _HourDropdown(
                        key: ScheduleDialogKeys.rangeEnd(weekday, index),
                        value: range.endHour,
                        hours: [for (var hour = 1; hour <= 24; hour++) hour],
                        onChanged: (hour) => _replaceRange(
                          range,
                          OpeningRange(
                            weekday: weekday,
                            startHour: range.startHour,
                            endHour: hour,
                          ),
                        ),
                      ),
                      IconButton(
                        key: ScheduleDialogKeys.removeRange(weekday, index),
                        tooltip: 'Remover faixa',
                        onPressed: () => _removeRange(range),
                        icon: const Icon(Icons.remove_circle_outline),
                      ),
                    ],
                  ),
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xs),
                    child: Text(
                      error,
                      key: ScheduleDialogKeys.weekdayError(weekday),
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          TextButton.icon(
            key: ScheduleDialogKeys.addRange(weekday),
            onPressed: nextRangeFor(_ranges, weekday) == null
                ? null
                : () => _addRange(weekday),
            icon: const Icon(Icons.add_circle_outline),
            label: const Text('Faixa'),
          ),
        ],
      ),
    );
  }
}

class _HourDropdown extends StatelessWidget {
  const _HourDropdown({
    super.key,
    required this.value,
    required this.hours,
    required this.onChanged,
  });

  final int value;
  final List<int> hours;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return DropdownButton<int>(
      value: value,
      items: [
        for (final hour in hours)
          DropdownMenuItem(value: hour, child: Text(hourLabel(hour))),
      ],
      onChanged: (hour) {
        if (hour != null) {
          onChanged(hour);
        }
      },
    );
  }
}

/// Bloqueio de um dia ou de algumas horas (manutenção, torneio).
class BlockDialog extends ConsumerStatefulWidget {
  const BlockDialog({super.key, required this.courtId});

  final String courtId;

  @override
  ConsumerState<BlockDialog> createState() => _BlockDialogState();
}

class _BlockDialogState extends ConsumerState<BlockDialog> {
  final _formKey = GlobalKey<FormState>();
  late final DateTime _today = _dateOnly(ref.read(clockProvider)());
  late final _date = TextEditingController(text: BrFormat.date(_today));
  final _reason = TextEditingController();
  int _startHour = 0;
  int _endHour = 24;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _date.dispose();
    _reason.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final valid = _formKey.currentState?.validate() ?? false;
    final hoursError = validateBlockHours(_startHour, _endHour);
    setState(() => _error = hoursError);
    if (_saving || !valid || hoursError != null) {
      return;
    }
    setState(() => _saving = true);

    final day = BrFormat.parseDate(_date.text)!;
    final input = ScheduleBlockInput(
      startsAt: day.add(Duration(hours: _startHour)),
      endsAt: day.add(Duration(hours: _endHour)),
      reason: _reason.text,
    );
    try {
      await ref
          .read(courtScheduleRepositoryProvider)
          .createBlock(widget.courtId, input);
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _saving = false;
        _error = error is ValidationException
            ? error.fieldErrors.values.firstOrNull ?? error.message
            : error.message;
      });
      return;
    }

    if (!mounted) {
      return;
    }
    ref.invalidate(courtScheduleProvider(widget.courtId));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;

    return AlertDialog(
      title: const Text('Novo bloqueio'),
      content: SizedBox(
        width: 440,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Fecha a quadra para reservas no período escolhido. Use o dia inteiro ou só algumas horas.',
              ),
              const SizedBox(height: AppSpacing.lg),
              if (error != null) ...[
                MessageBanner(message: error),
                const SizedBox(height: AppSpacing.lg),
              ],
              TextFormField(
                key: ScheduleDialogKeys.blockDate,
                controller: _date,
                keyboardType: TextInputType.datetime,
                inputFormatters: const [BrDateInputFormatter()],
                decoration: const InputDecoration(
                  labelText: 'Dia',
                  hintText: 'dd/mm/aaaa',
                ),
                validator: (value) => _validateFutureDate(value, _today),
              ),
              const SizedBox(height: AppSpacing.md),
              Row(
                children: [
                  const Text('Das'),
                  const SizedBox(width: AppSpacing.sm),
                  _HourDropdown(
                    key: ScheduleDialogKeys.blockStart,
                    value: _startHour,
                    hours: [for (var hour = 0; hour < 24; hour++) hour],
                    onChanged: (hour) => setState(() => _startHour = hour),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  const Text('até'),
                  const SizedBox(width: AppSpacing.sm),
                  _HourDropdown(
                    key: ScheduleDialogKeys.blockEnd,
                    value: _endHour,
                    hours: [for (var hour = 1; hour <= 24; hour++) hour],
                    onChanged: (hour) => setState(() => _endHour = hour),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.md),
              TextFormField(
                key: ScheduleDialogKeys.blockReason,
                controller: _reason,
                decoration: const InputDecoration(
                  labelText: 'Motivo',
                  hintText: 'Ex.: manutenção do piso',
                ),
                validator: (value) => (value ?? '').trim().isEmpty
                    ? 'Informe o motivo do bloqueio.'
                    : null,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          key: ScheduleDialogKeys.saveBlock,
          onPressed: _saving ? null : _save,
          child: Text(_saving ? 'Salvando…' : 'Bloquear'),
        ),
      ],
    );
  }
}
