import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tennishub/core/formatting/br_date_input_formatter.dart';
import 'package:tennishub/core/formatting/br_format.dart';
import 'package:tennishub/core/theme/app_spacing.dart';
import 'package:tennishub/features/bookings/domain/booking.dart';
import 'package:tennishub/features/bookings/presentation/state/owner_bookings_controller.dart';
import 'package:tennishub/features/bookings/presentation/state/owner_bookings_rules.dart';
import 'package:tennishub/features/courts/presentation/state/court_admin_providers.dart';

/// Chaves dos filtros, usadas nos testes.
abstract final class BookingFilterKeys {
  static const from = Key('bookings-filter-from');
  static const to = Key('bookings-filter-to');
  static const client = Key('bookings-filter-client');
  static const court = Key('bookings-filter-court');
  static const search = Key('bookings-filter-search');
  static const clear = Key('bookings-filter-clear');
}

/// Filtros da lista de agendamentos: período, cliente e quadra, combinados.
class BookingFilterBar extends ConsumerStatefulWidget {
  const BookingFilterBar({super.key});

  @override
  ConsumerState<BookingFilterBar> createState() => _BookingFilterBarState();
}

class _BookingFilterBarState extends ConsumerState<BookingFilterBar> {
  static const double _dateFieldWidth = 180;
  static const double _clientFieldWidth = 280;
  static const double _courtFieldWidth = 220;

  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _from;
  late final TextEditingController _to;
  late final TextEditingController _client;
  String? _courtId;

  /// Muda a cada "limpar filtros", para recriar a lista de quadras sem
  /// seleção.
  int _resets = 0;

  OwnerBookingsController get _controller =>
      ref.read(ownerBookingsControllerProvider.notifier);

  @override
  void initState() {
    super.initState();
    final query = ref.read(ownerBookingsControllerProvider).query;
    _from = TextEditingController(text: _dateText(query.from));
    _to = TextEditingController(text: _dateText(query.to));
    _client = TextEditingController(text: query.client ?? '');
    _courtId = query.courtId;
  }

  @override
  void dispose() {
    _from.dispose();
    _to.dispose();
    _client.dispose();
    super.dispose();
  }

  static String _dateText(DateTime? date) =>
      date == null ? '' : BrFormat.date(date);

  /// Data digitada, ou `null` se o campo está vazio.
  static DateTime? _parse(TextEditingController field) =>
      BrFormat.parseDate(field.text);

  static String? _validateDate(String? value) {
    final text = value?.trim() ?? '';
    if (text.isNotEmpty && BrFormat.parseDate(text) == null) {
      return 'Use dd/mm/aaaa.';
    }
    return null;
  }

  String? _validateTo(String? value) {
    return _validateDate(value) ?? validatePeriod(_parse(_from), _parse(_to));
  }

  void _search() {
    if (!(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    final client = _client.text.trim();
    unawaited(
      _controller.search(
        BookingQuery(
          from: _parse(_from),
          to: _parse(_to),
          courtId: _courtId,
          client: client.isEmpty ? null : client,
        ),
      ),
    );
  }

  void _clear() {
    final query = _controller.defaultQuery;
    setState(() {
      _from.text = _dateText(query.from);
      _to.clear();
      _client.clear();
      _courtId = null;
      _resets++;
    });
    _formKey.currentState?.validate();
    unawaited(_controller.clearFilters());
  }

  @override
  Widget build(BuildContext context) {
    final courts = ref.watch(adminCourtsProvider).value ?? const [];
    final isLoading = ref.watch(
      ownerBookingsControllerProvider.select(
        (state) => state.status == OwnerBookingsStatus.loading,
      ),
    );

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Form(
          key: _formKey,
          child: Wrap(
            spacing: AppSpacing.md,
            runSpacing: AppSpacing.md,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: _dateFieldWidth,
                child: _DateField(
                  fieldKey: BookingFilterKeys.from,
                  controller: _from,
                  label: 'De',
                  validator: _validateDate,
                  onSubmitted: _search,
                ),
              ),
              SizedBox(
                width: _dateFieldWidth,
                child: _DateField(
                  fieldKey: BookingFilterKeys.to,
                  controller: _to,
                  label: 'Até',
                  validator: _validateTo,
                  onSubmitted: _search,
                ),
              ),
              SizedBox(
                width: _clientFieldWidth,
                child: TextFormField(
                  key: BookingFilterKeys.client,
                  controller: _client,
                  decoration: const InputDecoration(
                    labelText: 'Cliente',
                    hintText: 'Nome ou telefone',
                    prefixIcon: Icon(Icons.person_search_outlined),
                  ),
                  textInputAction: TextInputAction.search,
                  onFieldSubmitted: (_) => _search(),
                ),
              ),
              SizedBox(
                width: _courtFieldWidth,
                child: KeyedSubtree(
                  key: BookingFilterKeys.court,
                  child: DropdownButtonFormField<String?>(
                    key: ValueKey(_resets),
                    initialValue: _courtId,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Quadra'),
                    items: [
                      const DropdownMenuItem<String?>(
                        child: Text(
                          'Todas as quadras',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      for (final court in courts)
                        DropdownMenuItem<String?>(
                          value: court.id,
                          child: Text(
                            court.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                    ],
                    onChanged: (value) => setState(() => _courtId = value),
                  ),
                ),
              ),
              FilledButton.icon(
                key: BookingFilterKeys.search,
                onPressed: isLoading ? null : _search,
                icon: const Icon(Icons.search),
                label: const Text('Filtrar'),
              ),
              TextButton.icon(
                key: BookingFilterKeys.clear,
                onPressed: _clear,
                icon: const Icon(Icons.filter_alt_off_outlined),
                label: const Text('Limpar filtros'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Campo de data opcional com máscara `dd/mm/aaaa`.
class _DateField extends StatelessWidget {
  const _DateField({
    required this.fieldKey,
    required this.controller,
    required this.label,
    required this.validator,
    required this.onSubmitted,
  });

  final Key fieldKey;
  final TextEditingController controller;
  final String label;
  final FormFieldValidator<String> validator;
  final VoidCallback onSubmitted;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      key: fieldKey,
      controller: controller,
      decoration: InputDecoration(
        labelText: label,
        hintText: 'dd/mm/aaaa',
        prefixIcon: const Icon(Icons.calendar_today_outlined),
      ),
      keyboardType: TextInputType.number,
      inputFormatters: const [BrDateInputFormatter()],
      validator: validator,
      textInputAction: TextInputAction.search,
      onFieldSubmitted: (_) => onSubmitted(),
    );
  }
}
