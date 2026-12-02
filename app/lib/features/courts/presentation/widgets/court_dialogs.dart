import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tennishub/core/formatting/br_date_input_formatter.dart';
import 'package:tennishub/core/formatting/br_format.dart';
import 'package:tennishub/core/network/api_exception.dart';
import 'package:tennishub/core/theme/app_spacing.dart';
import 'package:tennishub/core/time/clock.dart';
import 'package:tennishub/core/widgets/message_banner.dart';
import 'package:tennishub/features/courts/data/courts_providers.dart';
import 'package:tennishub/features/courts/domain/court.dart';
import 'package:tennishub/features/courts/presentation/state/court_admin_providers.dart';
import 'package:tennishub/features/courts/presentation/state/court_admin_rules.dart';

/// Chaves dos diálogos de quadra, usadas nos testes.
abstract final class CourtDialogKeys {
  static const name = Key('court-form-name');
  static const price = Key('court-form-price');
  static const save = Key('court-form-save');
  static const removeDate = Key('court-remove-date');
  static const confirmRemove = Key('court-remove-confirm');
}

/// Abre o formulário de cadastro ([court] `null`) ou de edição.
Future<void> showCourtFormDialog(BuildContext context, {Court? court}) {
  return showDialog<void>(
    context: context,
    builder: (_) => CourtFormDialog(court: court),
  );
}

/// Abre a confirmação de remoção da [court].
Future<void> showRemoveCourtDialog(BuildContext context, Court court) {
  return showDialog<void>(
    context: context,
    builder: (_) => RemoveCourtDialog(court: court),
  );
}

/// Cadastro e edição de quadra: nome e valor por hora opcional (RF06).
class CourtFormDialog extends ConsumerStatefulWidget {
  const CourtFormDialog({super.key, this.court});

  /// Quadra em edição; `null` para cadastrar uma nova.
  final Court? court;

  @override
  ConsumerState<CourtFormDialog> createState() => _CourtFormDialogState();
}

class _CourtFormDialogState extends ConsumerState<CourtFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.court?.name);
  late final _price = TextEditingController(
    text: priceInputText(widget.court?.hourlyPriceCents),
  );
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _price.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_saving || !(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });

    final court = widget.court;
    final input = CourtInput(
      name: _name.text,
      hourlyPriceCents: parsePriceCents(_price.text),
      unavailableFrom: court?.unavailableFrom,
    );
    final repository = ref.read(courtsRepositoryProvider);
    try {
      if (court == null) {
        await repository.createCourt(input);
      } else {
        await repository.updateCourt(court.id, input);
      }
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }
      final fieldError = error is ValidationException
          ? error.fieldErrors.values.firstOrNull
          : null;
      setState(() {
        _saving = false;
        _error = fieldError ?? error.message;
      });
      return;
    }

    if (!mounted) {
      return;
    }
    ref.invalidate(adminCourtsProvider);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;

    return AlertDialog(
      title: Text(widget.court == null ? 'Nova quadra' : 'Editar quadra'),
      content: SizedBox(
        width: 440,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (error != null) ...[
                MessageBanner(message: error),
                const SizedBox(height: AppSpacing.lg),
              ],
              TextFormField(
                key: CourtDialogKeys.name,
                controller: _name,
                autofocus: true,
                decoration: const InputDecoration(labelText: 'Nome da quadra'),
                validator: validateCourtName,
              ),
              const SizedBox(height: AppSpacing.lg),
              TextFormField(
                key: CourtDialogKeys.price,
                controller: _price,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Valor por hora (opcional)',
                  prefixText: r'R$ ',
                  helperText: 'Aparece para o cliente no resumo da reserva.',
                ),
                validator: validatePrice,
                onFieldSubmitted: (_) => _save(),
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
          key: CourtDialogKeys.save,
          onPressed: _saving ? null : _save,
          child: Text(_saving ? 'Salvando…' : 'Salvar'),
        ),
      ],
    );
  }
}

/// Remoção de quadra a partir de uma data (D11). O histórico é mantido.
class RemoveCourtDialog extends ConsumerStatefulWidget {
  const RemoveCourtDialog({super.key, required this.court});

  final Court court;

  @override
  ConsumerState<RemoveCourtDialog> createState() => _RemoveCourtDialogState();
}

class _RemoveCourtDialogState extends ConsumerState<RemoveCourtDialog> {
  final _formKey = GlobalKey<FormState>();
  late final DateTime _today = _dateOnly(ref.read(clockProvider)());
  late final _date = TextEditingController(text: BrFormat.date(_today));
  bool _removing = false;
  String? _error;

  static DateTime _dateOnly(DateTime value) =>
      DateTime(value.year, value.month, value.day);

  @override
  void dispose() {
    _date.dispose();
    super.dispose();
  }

  String? _validateDate(String? value) {
    final date = BrFormat.parseDate(value ?? '');
    if (date == null) {
      return 'Informe a data no formato dd/mm/aaaa.';
    }
    return date.isBefore(_today) ? 'A data não pode ser no passado.' : null;
  }

  Future<void> _remove() async {
    if (_removing || !(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    setState(() {
      _removing = true;
      _error = null;
    });

    try {
      await ref
          .read(courtsRepositoryProvider)
          .removeCourt(
            widget.court.id,
            unavailableFrom: BrFormat.parseDate(_date.text)!,
          );
    } on CourtHasBookingsException catch (error) {
      _fail(
        '${error.message} Realoque ou cancele essas reservas em Agendamentos e tente de novo.',
      );
      return;
    } on ApiException catch (error) {
      _fail(error.message);
      return;
    }

    if (!mounted) {
      return;
    }
    ref.invalidate(adminCourtsProvider);
    Navigator.of(context).pop();
  }

  void _fail(String message) {
    if (!mounted) {
      return;
    }
    setState(() {
      _removing = false;
      _error = message;
    });
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;

    return AlertDialog(
      title: Text('Remover ${widget.court.name}?'),
      content: SizedBox(
        width: 440,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'A quadra deixa de aparecer para os clientes a partir da data '
                'escolhida. O histórico de reservas é mantido.',
              ),
              const SizedBox(height: AppSpacing.lg),
              if (error != null) ...[
                MessageBanner(message: error, kind: MessageKind.warning),
                const SizedBox(height: AppSpacing.lg),
              ],
              TextFormField(
                key: CourtDialogKeys.removeDate,
                controller: _date,
                keyboardType: TextInputType.datetime,
                inputFormatters: const [BrDateInputFormatter()],
                decoration: const InputDecoration(
                  labelText: 'Indisponível a partir de',
                  hintText: 'dd/mm/aaaa',
                ),
                validator: _validateDate,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _removing ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancelar'),
        ),
        FilledButton(
          key: CourtDialogKeys.confirmRemove,
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
          onPressed: _removing ? null : _remove,
          child: Text(_removing ? 'Removendo…' : 'Remover quadra'),
        ),
      ],
    );
  }
}
