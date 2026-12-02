import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tennishub/core/formatting/br_format.dart';
import 'package:tennishub/core/network/api_exception.dart';
import 'package:tennishub/core/theme/app_spacing.dart';
import 'package:tennishub/core/time/clock.dart';
import 'package:tennishub/core/widgets/message_banner.dart';
import 'package:tennishub/features/bookings/data/bookings_providers.dart';
import 'package:tennishub/features/bookings/domain/booking.dart';
import 'package:tennishub/features/bookings/presentation/state/owner_bookings_rules.dart';
import 'package:tennishub/features/courts/data/courts_providers.dart';
import 'package:tennishub/features/courts/domain/availability.dart';
import 'package:tennishub/features/courts/presentation/widgets/availability_grid.dart';
import 'package:tennishub/features/courts/presentation/widgets/date_selector.dart';

/// Chaves dos diálogos de agendamento, usadas nos testes.
abstract final class OwnerBookingDialogKeys {
  static const reason = Key('owner-booking-reason');
  static const confirmCancel = Key('owner-booking-confirm-cancel');
  static const saveRelocation = Key('owner-booking-save-relocation');
  static const retrySlots = Key('owner-booking-retry-slots');
  static const copyPhone = Key('owner-booking-copy-phone');
}

/// Abre a realocação de [booking]. Devolve o agendamento realocado, ou `null`
/// se o proprietário desistiu.
Future<Booking?> showRelocateBookingDialog(
  BuildContext context,
  Booking booking,
) {
  return showDialog<Booking>(
    context: context,
    builder: (_) => RelocateBookingDialog(booking: booking),
  );
}

/// Abre o cancelamento de [booking]. Devolve o agendamento cancelado, ou
/// `null` se o proprietário desistiu.
Future<Booking?> showCancelBookingDialog(
  BuildContext context,
  Booking booking,
) {
  return showDialog<Booking>(
    context: context,
    builder: (_) => CancelBookingDialog(booking: booking),
  );
}

/// Mostra o aviso para ligar para o cliente depois de realocar ou cancelar
/// (D05: o sistema não envia mensagens).
Future<void> showCustomerNoticeDialog(BuildContext context, Booking booking) {
  return showDialog<void>(
    context: context,
    builder: (_) => CustomerNoticeDialog(booking: booking),
  );
}

/// Realocação pelo proprietário (RF09): novo dia, horário e quadra livres na
/// grade de disponibilidade, com motivo obrigatório.
class RelocateBookingDialog extends ConsumerStatefulWidget {
  const RelocateBookingDialog({super.key, required this.booking});

  final Booking booking;

  @override
  ConsumerState<RelocateBookingDialog> createState() =>
      _RelocateBookingDialogState();
}

class _RelocateBookingDialogState extends ConsumerState<RelocateBookingDialog> {
  /// Até quantos dias à frente o proprietário pode realocar.
  static const int _daysAhead = 60;

  final _formKey = GlobalKey<FormState>();
  final _reason = TextEditingController();
  late final DateTime _today;
  late DateTime _date;

  DayAvailability? _availability;
  DateTime? _loadedAt;
  bool _loadingSlots = true;
  String? _slotsError;
  int _slotsRequest = 0;

  String? _courtId;
  String? _courtName;
  DateTime? _startsAt;
  bool _slotMissing = false;

  bool _saving = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final now = ref.read(clockProvider)();
    _today = DateTime(now.year, now.month, now.day);
    final startsAt = widget.booking.startsAt;
    final bookingDay = DateTime(startsAt.year, startsAt.month, startsAt.day);
    _date = bookingDay.isBefore(_today) ? _today : bookingDay;
    unawaited(_loadSlots());
  }

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _loadSlots() async {
    final request = ++_slotsRequest;
    try {
      final availability = await ref
          .read(courtsRepositoryProvider)
          .fetchAvailability(_date);
      if (!mounted || request != _slotsRequest) {
        return;
      }
      setState(() {
        _availability = availability;
        _loadedAt = ref.read(clockProvider)();
        _loadingSlots = false;
      });
    } on Exception catch (error) {
      if (!mounted || request != _slotsRequest) {
        return;
      }
      setState(() {
        _availability = null;
        _loadingSlots = false;
        _slotsError = error is ApiException
            ? error.message
            : 'Não foi possível carregar os horários.';
      });
    }
  }

  /// Volta a buscar os horários do dia escolhido, sem horário selecionado.
  void _reloadSlots({bool keepGrid = false}) {
    setState(() {
      if (!keepGrid) {
        _availability = null;
      }
      _loadingSlots = true;
      _slotsError = null;
      _courtId = null;
      _courtName = null;
      _startsAt = null;
    });
    unawaited(_loadSlots());
  }

  void _selectDate(DateTime date) {
    _date = date;
    _reloadSlots();
  }

  void _selectSlot(CourtDaySchedule court, TimeSlot slot) {
    setState(() {
      _courtId = court.courtId;
      _courtName = court.courtName;
      _startsAt = slot.startsAt;
      _slotMissing = false;
    });
  }

  Future<void> _save() async {
    final reasonIsValid = _formKey.currentState?.validate() ?? false;
    final courtId = _courtId;
    final startsAt = _startsAt;
    if (courtId == null || startsAt == null) {
      setState(() => _slotMissing = true);
      return;
    }
    if (_saving || !reasonIsValid) {
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });

    try {
      final relocated = await ref
          .read(ownerBookingsRepositoryProvider)
          .relocateBooking(
            widget.booking.id,
            courtId: courtId,
            startsAt: startsAt,
            reason: _reason.text,
          );
      if (mounted) {
        Navigator.of(context).pop(relocated);
      }
    } on SlotUnavailableException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _saving = false;
        _error = error.message;
      });
      _reloadSlots(keepGrid: true);
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _saving = false;
        _error = _messageOf(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;
    final courtName = _courtName;
    final startsAt = _startsAt;

    return AlertDialog(
      title: const Text('Realocar agendamento'),
      content: SizedBox(
        width: 820,
        child: SingleChildScrollView(
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _BookingSummary(booking: widget.booking),
                const SizedBox(height: AppSpacing.md),
                if (error != null) ...[
                  MessageBanner(message: error),
                  const SizedBox(height: AppSpacing.md),
                ],
                DateSelector(
                  today: _today,
                  lastAllowedDate: DateTime(
                    _today.year,
                    _today.month,
                    _today.day + _daysAhead,
                  ),
                  selectedDate: _date,
                  onDateSelected: _selectDate,
                ),
                const SizedBox(height: AppSpacing.md),
                _buildSlots(),
                const SizedBox(height: AppSpacing.md),
                if (courtName != null && startsAt != null)
                  Text(
                    'Novo horário: $courtName, ${BrFormat.dateTime(startsAt)}',
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  )
                else
                  Text(
                    'Escolha um horário livre na grade.',
                    style: TextStyle(
                      color: _slotMissing
                          ? Theme.of(context).colorScheme.error
                          : null,
                    ),
                  ),
                const SizedBox(height: AppSpacing.lg),
                TextFormField(
                  key: OwnerBookingDialogKeys.reason,
                  controller: _reason,
                  maxLength: maxReasonLength,
                  decoration: const InputDecoration(
                    labelText: 'Motivo da realocação',
                    hintText: 'Ex.: manutenção na quadra',
                  ),
                  validator: validateReason,
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
          child: const Text('Voltar'),
        ),
        FilledButton(
          key: OwnerBookingDialogKeys.saveRelocation,
          onPressed: _saving ? null : _save,
          child: Text(_saving ? 'Salvando…' : 'Salvar realocação'),
        ),
      ],
    );
  }

  Widget _buildSlots() {
    final availability = _availability;
    if (availability != null) {
      if (!availability.hasFreeSlots) {
        return const MessageBanner(
          message: 'Nenhum horário livre neste dia. Escolha outro dia.',
          kind: MessageKind.info,
        );
      }
      return AvailabilityGrid(
        availability: availability,
        selectedCourtId: _courtId,
        selectedStartsAt: _startsAt,
        onSlotSelected: _selectSlot,
        isRefreshing: _loadingSlots,
        lastUpdatedAt: _loadedAt,
      );
    }
    if (_loadingSlots) {
      return const Padding(
        padding: EdgeInsets.all(AppSpacing.lg),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MessageBanner(
          message: _slotsError ?? 'Não foi possível carregar os horários.',
        ),
        const SizedBox(height: AppSpacing.sm),
        OutlinedButton.icon(
          key: OwnerBookingDialogKeys.retrySlots,
          onPressed: () => _reloadSlots(),
          icon: const Icon(Icons.refresh),
          label: const Text('Tentar novamente'),
        ),
      ],
    );
  }
}

/// Cancelamento pelo proprietário (RF09), com motivo obrigatório.
class CancelBookingDialog extends ConsumerStatefulWidget {
  const CancelBookingDialog({super.key, required this.booking});

  final Booking booking;

  @override
  ConsumerState<CancelBookingDialog> createState() =>
      _CancelBookingDialogState();
}

class _CancelBookingDialogState extends ConsumerState<CancelBookingDialog> {
  final _formKey = GlobalKey<FormState>();
  final _reason = TextEditingController();
  bool _cancelling = false;
  String? _error;

  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    if (_cancelling || !(_formKey.currentState?.validate() ?? false)) {
      return;
    }
    setState(() {
      _cancelling = true;
      _error = null;
    });

    try {
      final cancelled = await ref
          .read(ownerBookingsRepositoryProvider)
          .cancelBooking(widget.booking.id, reason: _reason.text);
      if (mounted) {
        Navigator.of(context).pop(cancelled);
      }
    } on ApiException catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _cancelling = false;
        _error = _messageOf(error);
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final error = _error;

    return AlertDialog(
      title: const Text('Cancelar agendamento?'),
      content: SizedBox(
        width: 480,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _BookingSummary(booking: widget.booking),
              const SizedBox(height: AppSpacing.md),
              const Text('O horário fica livre para outros clientes.'),
              const SizedBox(height: AppSpacing.lg),
              if (error != null) ...[
                MessageBanner(message: error),
                const SizedBox(height: AppSpacing.lg),
              ],
              TextFormField(
                key: OwnerBookingDialogKeys.reason,
                controller: _reason,
                autofocus: true,
                maxLength: maxReasonLength,
                decoration: const InputDecoration(
                  labelText: 'Motivo do cancelamento',
                  hintText: 'Ex.: chuva forte',
                ),
                validator: validateReason,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _cancelling ? null : () => Navigator.of(context).pop(),
          child: const Text('Voltar'),
        ),
        FilledButton(
          key: OwnerBookingDialogKeys.confirmCancel,
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
          onPressed: _cancelling ? null : _confirm,
          child: Text(_cancelling ? 'Cancelando…' : 'Cancelar agendamento'),
        ),
      ],
    );
  }
}

/// Aviso para o proprietário ligar para o cliente, com o telefone para copiar.
class CustomerNoticeDialog extends StatefulWidget {
  const CustomerNoticeDialog({super.key, required this.booking});

  /// Agendamento já realocado ou cancelado.
  final Booking booking;

  @override
  State<CustomerNoticeDialog> createState() => _CustomerNoticeDialogState();
}

class _CustomerNoticeDialogState extends State<CustomerNoticeDialog> {
  bool _copied = false;
  bool _copyFailed = false;

  String get _phone => BrFormat.phone(widget.booking.customerPhone);

  Future<void> _copyPhone() async {
    try {
      await Clipboard.setData(ClipboardData(text: _phone));
      if (mounted) {
        setState(() {
          _copied = true;
          _copyFailed = false;
        });
      }
    } on Exception {
      if (mounted) {
        setState(() => _copyFailed = true);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final booking = widget.booking;
    final textTheme = Theme.of(context).textTheme;
    final change = booking.isConfirmed
        ? 'O agendamento foi realocado para ${booking.courtName}, '
              '${BrFormat.dateTime(booking.startsAt)}.'
        : 'O agendamento foi cancelado e o horário ficou livre.';

    return AlertDialog(
      icon: const Icon(Icons.phone_in_talk_outlined),
      title: const Text('Avise o cliente por telefone'),
      content: SizedBox(
        width: 440,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(change),
            const SizedBox(height: AppSpacing.lg),
            Text(booking.customerName, style: textTheme.titleMedium),
            const SizedBox(height: AppSpacing.xs),
            SelectableText(_phone, style: textTheme.headlineSmall),
            const SizedBox(height: AppSpacing.md),
            OutlinedButton.icon(
              key: OwnerBookingDialogKeys.copyPhone,
              onPressed: _copyPhone,
              icon: Icon(_copied ? Icons.check : Icons.content_copy),
              label: Text(_copied ? 'Telefone copiado' : 'Copiar telefone'),
            ),
            if (_copyFailed) ...[
              const SizedBox(height: AppSpacing.sm),
              const Text('Não foi possível copiar. Anote o telefone acima.'),
            ],
          ],
        ),
      ),
      actions: [
        FilledButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Fechar'),
        ),
      ],
    );
  }
}

/// Cliente, quadra e horário atuais do agendamento.
class _BookingSummary extends StatelessWidget {
  const _BookingSummary({required this.booking});

  final Booking booking;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.surfaceContainer,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${booking.customerName} · ${BrFormat.phone(booking.customerPhone)}',
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            '${booking.courtName}, ${BrFormat.dateTime(booking.startsAt)} · '
            'código ${booking.code}',
          ),
        ],
      ),
    );
  }
}

/// Mensagem do erro da API, preferindo a do campo motivo.
String _messageOf(ApiException error) {
  return error is ValidationException
      ? error.fieldErrors['reason'] ?? error.message
      : error.message;
}
