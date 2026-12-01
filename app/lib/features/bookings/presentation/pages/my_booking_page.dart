import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tennishub/core/formatting/br_format.dart';
import 'package:tennishub/core/layout/app_page.dart';
import 'package:tennishub/core/router/app_routes.dart';
import 'package:tennishub/core/theme/app_spacing.dart';
import 'package:tennishub/core/time/clock.dart';
import 'package:tennishub/features/bookings/domain/booking.dart';
import 'package:tennishub/features/bookings/presentation/state/my_booking_controller.dart';
import 'package:tennishub/features/bookings/presentation/state/my_booking_rules.dart';
import 'package:tennishub/features/bookings/presentation/state/my_booking_state.dart';
import 'package:tennishub/features/bookings/presentation/validation/phone_input_formatter.dart';
import 'package:tennishub/features/courts/domain/availability.dart';
import 'package:tennishub/features/courts/presentation/state/availability_controller.dart';
import 'package:tennishub/features/courts/presentation/state/availability_state.dart';
import 'package:tennishub/features/courts/presentation/widgets/availability_feedback.dart';
import 'package:tennishub/features/courts/presentation/widgets/availability_grid.dart';
import 'package:tennishub/features/courts/presentation/widgets/date_selector.dart';

/// "Minha reserva": o cliente consulta, cancela ou remarca a reserva com o
/// código e o telefone, sem login (RF04, HU05).
class MyBookingPage extends ConsumerStatefulWidget {
  const MyBookingPage({super.key});

  @override
  ConsumerState<MyBookingPage> createState() => _MyBookingPageState();
}

class _MyBookingPageState extends ConsumerState<MyBookingPage> {
  final _codeController = TextEditingController();
  final _phoneController = TextEditingController();

  /// A grade de horários para remarcar está aberta.
  bool _isRescheduling = false;
  CourtDaySchedule? _newCourt;
  TimeSlot? _newSlot;

  @override
  void dispose() {
    _codeController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  MyBookingController get _controller =>
      ref.read(myBookingControllerProvider.notifier);

  void _search() {
    _controller.search(
      code: _codeController.text,
      phone: _phoneController.text,
    );
  }

  void _newSearch() {
    _closeReschedule();
    _codeController.clear();
    _phoneController.clear();
    _controller.reset();
  }

  Future<void> _confirmCancel(Booking booking) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Cancelar a reserva?'),
        content: Text(
          '${booking.courtName}, ${BrFormat.date(booking.startsAt)} às '
          '${_time(booking.startsAt)}.\n\n'
          'O horário fica livre para outras pessoas e o cancelamento não '
          'pode ser desfeito.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Voltar'),
          ),
          FilledButton(
            key: const ValueKey('my-booking-confirm-cancel-button'),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Cancelar reserva'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      _closeReschedule();
      await _controller.cancel();
    }
  }

  void _openReschedule() {
    // A grade carrega o dia da reserva quando aparece (_RescheduleSection).
    setState(() {
      _isRescheduling = true;
      _newCourt = null;
      _newSlot = null;
    });
  }

  void _closeReschedule() {
    if (!_isRescheduling) return;
    setState(() {
      _isRescheduling = false;
      _newCourt = null;
      _newSlot = null;
    });
  }

  void _selectNewSlot(CourtDaySchedule court, TimeSlot slot) {
    if (!slot.isFree) return;
    setState(() {
      _newCourt = court;
      _newSlot = slot;
    });
  }

  void _selectDate(DateTime date) {
    final availability = ref.read(availabilityControllerProvider.notifier);
    setState(() {
      _newCourt = null;
      _newSlot = null;
    });
    availability.selectDate(date);
  }

  Future<void> _confirmReschedule() async {
    final court = _newCourt;
    final slot = _newSlot;
    if (court == null || slot == null) return;

    final moved = await _controller.reschedule(
      courtId: court.courtId,
      startsAt: slot.startsAt,
    );
    if (!mounted) return;
    if (moved) {
      _closeReschedule();
    } else {
      // O horário pode ter sido ocupado: mostra a grade atualizada.
      setState(() {
        _newCourt = null;
        _newSlot = null;
      });
      await ref
          .read(availabilityControllerProvider.notifier)
          .loadAvailability();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(myBookingControllerProvider);
    final textTheme = Theme.of(context).textTheme;
    final booking = state.booking;

    return AppPage(
      actions: [
        TextButton(
          onPressed: () => context.go(AppRoutes.home),
          child: const Text('Horários'),
        ),
        TextButton.icon(
          onPressed: () => context.go(AppRoutes.admin),
          icon: const Icon(Icons.lock_outline),
          label: const Text('Área do proprietário'),
        ),
      ],
      child: SingleChildScrollView(
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: _isRescheduling ? double.infinity : 640,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Minha reserva', style: textTheme.headlineMedium),
                const SizedBox(height: AppSpacing.sm),
                const Text(
                  'Consulte, cancele ou remarque sua reserva com o código que '
                  'você recebeu ao reservar e o telefone usado nela.',
                ),
                const SizedBox(height: AppSpacing.xl),
                if (booking == null)
                  _SearchCard(
                    codeController: _codeController,
                    phoneController: _phoneController,
                    state: state,
                    onSearch: _search,
                  )
                else ...[
                  if (state.outcome != null)
                    _OutcomeBanner(outcome: state.outcome!, booking: booking),
                  if (state.errorMessage != null)
                    _ErrorBanner(message: state.errorMessage!),
                  _BookingCard(
                    booking: booking,
                    now: ref.watch(clockProvider)(),
                    state: state,
                    isRescheduling: _isRescheduling,
                    onCancel: () => _confirmCancel(booking),
                    onReschedule: _openReschedule,
                    onNewSearch: _newSearch,
                  ),
                  if (_isRescheduling) ...[
                    const SizedBox(height: AppSpacing.lg),
                    _RescheduleSection(
                      booking: booking,
                      newCourt: _newCourt,
                      newSlot: _newSlot,
                      isSaving:
                          state.activity == MyBookingActivity.rescheduling,
                      onDateSelected: _selectDate,
                      onSlotSelected: _selectNewSlot,
                      onConfirm: _confirmReschedule,
                      onClose: _closeReschedule,
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

String _time(DateTime value) =>
    '${value.hour.toString().padLeft(2, '0')}:'
    '${value.minute.toString().padLeft(2, '0')}';

class _SearchCard extends StatelessWidget {
  const _SearchCard({
    required this.codeController,
    required this.phoneController,
    required this.state,
    required this.onSearch,
  });

  final TextEditingController codeController;
  final TextEditingController phoneController;
  final MyBookingState state;
  final VoidCallback onSearch;

  @override
  Widget build(BuildContext context) {
    final isSearching = state.activity == MyBookingActivity.searching;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              TextField(
                key: const ValueKey('my-booking-code-field'),
                controller: codeController,
                enabled: !isSearching,
                textCapitalization: TextCapitalization.characters,
                textInputAction: TextInputAction.next,
                autocorrect: false,
                enableSuggestions: false,
                maxLength: 9,
                decoration: InputDecoration(
                  labelText: 'Código da reserva',
                  hintText: 'Ex.: K7M4QX9R',
                  prefixIcon: const Icon(Icons.confirmation_number_outlined),
                  border: const OutlineInputBorder(),
                  counterText: '',
                  errorText: state.codeError,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              TextField(
                key: const ValueKey('my-booking-phone-field'),
                controller: phoneController,
                enabled: !isSearching,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.telephoneNumber],
                inputFormatters: const [PhoneInputFormatter()],
                decoration: InputDecoration(
                  labelText: 'Telefone usado na reserva',
                  hintText: '(DD) 9XXXX-XXXX',
                  prefixIcon: const Icon(Icons.phone_outlined),
                  border: const OutlineInputBorder(),
                  errorText: state.phoneError,
                ),
                onSubmitted: (_) => onSearch(),
              ),
              if (state.errorMessage != null) ...[
                const SizedBox(height: AppSpacing.lg),
                _ErrorBanner(message: state.errorMessage!),
              ],
              const SizedBox(height: AppSpacing.lg),
              FilledButton.icon(
                key: const ValueKey('my-booking-search-button'),
                onPressed: isSearching ? null : onSearch,
                icon: isSearching
                    ? const SizedBox.square(
                        dimension: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.search),
                label: const Text('Buscar reserva'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BookingCard extends StatelessWidget {
  const _BookingCard({
    required this.booking,
    required this.now,
    required this.state,
    required this.isRescheduling,
    required this.onCancel,
    required this.onReschedule,
    required this.onNewSearch,
  });

  final Booking booking;
  final DateTime now;
  final MyBookingState state;
  final bool isRescheduling;
  final VoidCallback onCancel;
  final VoidCallback onReschedule;
  final VoidCallback onNewSearch;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final colors = Theme.of(context).colorScheme;
    final canChange =
        MyBookingRules.canChange(booking, now) && !state.deadlinePassed;
    final isCancelling = state.activity == MyBookingActivity.cancelling;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(booking.courtName, style: textTheme.titleLarge),
                ),
                Chip(
                  label: Text(booking.isConfirmed ? 'Confirmada' : 'Cancelada'),
                  backgroundColor: booking.isConfirmed
                      ? colors.primaryContainer
                      : colors.errorContainer,
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            _InfoRow(
              icon: Icons.event_outlined,
              label: 'Data',
              value: BrFormat.date(booking.startsAt),
            ),
            _InfoRow(
              icon: Icons.schedule_outlined,
              label: 'Horário',
              value: '${_time(booking.startsAt)} às ${_time(booking.endsAt)}',
            ),
            _InfoRow(
              icon: Icons.confirmation_number_outlined,
              label: 'Código',
              value: booking.code,
            ),
            if (booking.cancelledBy == CancelledBy.owner)
              _InfoRow(
                icon: Icons.info_outline,
                label: 'Cancelada pelo proprietário',
                value: booking.cancellationReason ?? '',
              ),
            if (booking.isConfirmed && booking.needsRelocation)
              const Padding(
                padding: EdgeInsets.only(top: AppSpacing.sm),
                child: Text(
                  'Este horário deixou de estar disponível na quadra. '
                  'Remarque para outro horário ou fale com o proprietário.',
                ),
              ),
            const SizedBox(height: AppSpacing.lg),
            if (booking.isConfirmed && !canChange && !isCancelling)
              _DeadlineNotice(
                started:
                    MyBookingRules.hasStarted(booking, now) ||
                    state.errorMessage == MyBookingMessages.alreadyStarted,
              ),
            if (booking.isConfirmed && canChange && !isRescheduling)
              Wrap(
                spacing: AppSpacing.md,
                runSpacing: AppSpacing.sm,
                children: [
                  FilledButton.icon(
                    key: const ValueKey('my-booking-reschedule-button'),
                    onPressed: state.isBusy ? null : onReschedule,
                    icon: const Icon(Icons.edit_calendar_outlined),
                    label: const Text('Remarcar'),
                  ),
                  OutlinedButton.icon(
                    key: const ValueKey('my-booking-cancel-button'),
                    onPressed: state.isBusy ? null : onCancel,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: colors.error,
                    ),
                    icon: isCancelling
                        ? const SizedBox.square(
                            dimension: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.event_busy_outlined),
                    label: const Text('Cancelar reserva'),
                  ),
                ],
              ),
            const SizedBox(height: AppSpacing.sm),
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton(
                key: const ValueKey('my-booking-new-search-button'),
                onPressed: state.isBusy ? null : onNewSearch,
                child: const Text('Buscar outra reserva'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20),
          const SizedBox(width: AppSpacing.sm),
          Text('$label: ', style: const TextStyle(fontWeight: FontWeight.w600)),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}

class _DeadlineNotice extends StatelessWidget {
  const _DeadlineNotice({required this.started});

  final bool started;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      key: const ValueKey('my-booking-deadline-notice'),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.secondaryContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        started
            ? MyBookingMessages.alreadyStarted
            : MyBookingMessages.deadlinePassed,
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  const _ErrorBanner({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      key: const ValueKey('my-booking-error'),
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.errorContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: colors.onErrorContainer),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: colors.onErrorContainer),
            ),
          ),
        ],
      ),
    );
  }
}

class _OutcomeBanner extends StatelessWidget {
  const _OutcomeBanner({required this.outcome, required this.booking});

  final MyBookingOutcome outcome;
  final Booking booking;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final message = switch (outcome) {
      MyBookingOutcome.cancelled =>
        'Reserva cancelada. O horário foi liberado.',
      MyBookingOutcome.rescheduled =>
        'Reserva remarcada para ${BrFormat.date(booking.startsAt)} às '
            '${_time(booking.startsAt)}, na ${booking.courtName}. '
            'O código continua o mesmo: ${booking.code}.',
    };
    return Container(
      key: const ValueKey('my-booking-outcome'),
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(Icons.check_circle_outline, color: colors.onPrimaryContainer),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: colors.onPrimaryContainer),
            ),
          ),
        ],
      ),
    );
  }
}

/// Grade de horários da consulta pública, reaproveitada para escolher o
/// novo horário.
class _RescheduleSection extends ConsumerStatefulWidget {
  const _RescheduleSection({
    required this.booking,
    required this.newCourt,
    required this.newSlot,
    required this.isSaving,
    required this.onDateSelected,
    required this.onSlotSelected,
    required this.onConfirm,
    required this.onClose,
  });

  final Booking booking;
  final CourtDaySchedule? newCourt;
  final TimeSlot? newSlot;
  final bool isSaving;
  final ValueChanged<DateTime> onDateSelected;
  final void Function(CourtDaySchedule, TimeSlot) onSlotSelected;
  final VoidCallback onConfirm;
  final VoidCallback onClose;

  @override
  ConsumerState<_RescheduleSection> createState() => _RescheduleSectionState();
}

class _RescheduleSectionState extends ConsumerState<_RescheduleSection> {
  @override
  void initState() {
    super.initState();
    // Carrega depois do primeiro build, quando a grade já observa o estado:
    // assim o provider (autoDispose) não é descartado no meio da consulta.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final availability = ref.read(availabilityControllerProvider.notifier);
      final startsAt = widget.booking.startsAt;
      final bookingDay = DateTime(startsAt.year, startsAt.month, startsAt.day);
      availability.loadAvailability(
        day: bookingDay.isBefore(availability.today)
            ? availability.today
            : bookingDay,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final newCourt = widget.newCourt;
    final newSlot = widget.newSlot;
    final isSaving = widget.isSaving;
    final onDateSelected = widget.onDateSelected;
    final onSlotSelected = widget.onSlotSelected;
    final onConfirm = widget.onConfirm;
    final onClose = widget.onClose;
    final state = ref.watch(availabilityControllerProvider);
    final controller = ref.read(availabilityControllerProvider.notifier);
    final textTheme = Theme.of(context).textTheme;
    final court = newCourt;
    final slot = newSlot;

    final grid = switch (state.status) {
      AvailabilityStatus.initial ||
      AvailabilityStatus.loading => const AvailabilityLoading(),
      AvailabilityStatus.failure => AvailabilityError(
        onRetry: () => controller.loadAvailability(),
      ),
      AvailabilityStatus.success =>
        state.availability == null || !state.hasFreeSlots
            ? const AvailabilityEmpty(onNextDay: null)
            : AvailabilityGrid(
                availability: state.availability!,
                selectedCourtId: court?.courtId,
                selectedStartsAt: slot?.startsAt,
                onSlotSelected: onSlotSelected,
              ),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Escolha o novo horário', style: textTheme.titleLarge),
        const SizedBox(height: AppSpacing.sm),
        const Text(
          'O código da reserva continua o mesmo. O horário atual fica livre '
          'quando a remarcação for confirmada.',
        ),
        const SizedBox(height: AppSpacing.lg),
        DateSelector(
          today: controller.today,
          lastAllowedDate: controller.lastAllowedDate,
          selectedDate: state.selectedDate,
          onDateSelected: onDateSelected,
        ),
        const SizedBox(height: AppSpacing.lg),
        grid,
        const SizedBox(height: AppSpacing.lg),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.sm,
              children: [
                Text(
                  court == null || slot == null
                      ? 'Selecione um horário livre na grade.'
                      : 'Novo horário: ${court.courtName}, '
                            '${BrFormat.date(slot.startsAt)} às '
                            '${_time(slot.startsAt)}',
                ),
                FilledButton(
                  key: const ValueKey('my-booking-confirm-reschedule-button'),
                  onPressed: court == null || slot == null || isSaving
                      ? null
                      : onConfirm,
                  child: isSaving
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Confirmar novo horário'),
                ),
                TextButton(
                  onPressed: isSaving ? null : onClose,
                  child: const Text('Desistir'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
