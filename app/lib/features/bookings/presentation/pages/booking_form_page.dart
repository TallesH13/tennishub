import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tennishub/core/layout/app_page.dart';
import 'package:tennishub/core/theme/app_spacing.dart';
import 'package:tennishub/features/bookings/domain/booking.dart';
import 'package:tennishub/features/bookings/presentation/state/booking_controller.dart';
import 'package:tennishub/features/bookings/presentation/state/booking_state.dart';
import 'package:tennishub/features/bookings/presentation/widgets/booking_form.dart';
import 'package:tennishub/features/courts/domain/availability.dart';
import 'package:tennishub/features/courts/presentation/widgets/booking_steps.dart';

/// Segunda etapa do agendamento público:
/// preenchimento dos dados do cliente.
class BookingFormPage extends ConsumerWidget {
  const BookingFormPage({
    super.key,
    required this.court,
    required this.slot,
    required this.onBack,
    required this.onConfirmed,
    required this.onSlotUnavailable,
  });

  final CourtDaySchedule court;
  final TimeSlot slot;

  /// Retorna à consulta de horários.
  final VoidCallback onBack;

  /// Encaminha a reserva confirmada para a terceira etapa.
  final ValueChanged<Booking> onConfirmed;

  /// Retorna à grade quando o horário deixa de estar disponível.
  final ValueChanged<String> onSlotUnavailable;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;

    final state = ref.watch(bookingControllerProvider);

    final controller = ref.read(bookingControllerProvider.notifier);

    ref.listen<BookingState>(bookingControllerProvider, (previous, next) {
      if (!context.mounted) {
        return;
      }

      final booking = next.booking;

      if (next.isSuccess && previous?.isSuccess != true && booking != null) {
        onConfirmed(booking);
        return;
      }

      if (next.failure == BookingFailure.slotUnavailable &&
          previous?.failure != BookingFailure.slotUnavailable) {
        onSlotUnavailable(
          next.errorMessage ?? 'Este horário não está mais disponível.',
        );
      }
    });

    final form = BookingForm(
      state: state,
      onBack: onBack,
      onSubmit: (customerName, customerPhone) {
        controller.submit(
          courtId: court.courtId,
          startsAt: slot.startsAt,
          customerName: customerName,
          customerPhone: customerPhone,
        );
      },
    );

    final summary = _SelectedBookingSummary(court: court, slot: slot);

    return PopScope(
      canPop: !state.isSubmitting,
      child: AppPage(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Reserve uma quadra', style: textTheme.headlineMedium),
              const SizedBox(height: AppSpacing.sm),
              const Text(
                'Preencha seus dados para confirmar '
                'o agendamento.',
              ),
              const SizedBox(height: AppSpacing.xl),
              const BookingSteps(currentStep: 2),
              const SizedBox(height: AppSpacing.xl),
              LayoutBuilder(
                builder: (context, constraints) {
                  if (constraints.maxWidth >= 850) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: form),
                        const SizedBox(width: AppSpacing.lg),
                        SizedBox(width: 300, child: summary),
                      ],
                    );
                  }

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      summary,
                      const SizedBox(height: AppSpacing.lg),
                      form,
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Resumo do horário escolhido na primeira etapa.
class _SelectedBookingSummary extends StatelessWidget {
  const _SelectedBookingSummary({required this.court, required this.slot});

  final CourtDaySchedule court;
  final TimeSlot slot;

  String _formatDate(DateTime date) {
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');

    return '$day/$month/${date.year}';
  }

  String _formatTime(DateTime date) {
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');

    return '$hour:$minute';
  }

  String _formatPrice(int? cents) {
    if (cents == null) {
      return 'Não informado';
    }

    final value = (cents / 100).toStringAsFixed(2).replaceAll('.', ',');

    return 'R\$ $value';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Resumo da reserva', style: theme.textTheme.titleMedium),
            const SizedBox(height: AppSpacing.lg),
            _SummaryItem(label: 'Quadra', value: court.courtName),
            _SummaryItem(label: 'Data', value: _formatDate(slot.startsAt)),
            _SummaryItem(
              label: 'Horário',
              value:
                  '${_formatTime(slot.startsAt)}'
                  ' - '
                  '${_formatTime(slot.endsAt)}',
            ),
            const _SummaryItem(label: 'Duração', value: '1 hora'),
            const Divider(),
            const SizedBox(height: AppSpacing.sm),
            _SummaryItem(
              label: 'Valor',
              value: _formatPrice(court.hourlyPriceCents),
              isHighlighted: true,
            ),
            const Divider(),
            const SizedBox(height: AppSpacing.sm),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.info_outline,
                  size: 20,
                  color: colors.onSurfaceVariant,
                ),
                const SizedBox(width: AppSpacing.sm),
                Expanded(
                  child: Text(
                    'Limite de 2 reservas por telefone '
                    'para cada dia.',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Linha de informação do resumo.
class _SummaryItem extends StatelessWidget {
  const _SummaryItem({
    required this.label,
    required this.value,
    this.isHighlighted = false,
  });

  final String label;
  final String value;
  final bool isHighlighted;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: isHighlighted ? colors.primary : colors.onSurface,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
