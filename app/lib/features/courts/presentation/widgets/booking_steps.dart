import 'package:material_ui/material_ui.dart';
import 'package:tennishub/core/theme/app_spacing.dart';

/// Indicador das etapas do fluxo de agendamento.
class BookingSteps extends StatelessWidget {
  const BookingSteps({super.key, this.currentStep = 1})
    : assert(currentStep >= 1 && currentStep <= 3);

  final int currentStep;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Row(
      children: [
        _BookingStep(
          number: 1,
          label: 'Horário',
          isActive: currentStep == 1,
          isCompleted: currentStep > 1,
        ),
        Expanded(
          child: Divider(
            color: currentStep > 1 ? colors.primary : colors.outlineVariant,
          ),
        ),
        _BookingStep(
          number: 2,
          label: 'Seus dados',
          isActive: currentStep == 2,
          isCompleted: currentStep > 2,
        ),
        Expanded(
          child: Divider(
            color: currentStep > 2 ? colors.primary : colors.outlineVariant,
          ),
        ),
        _BookingStep(
          number: 3,
          label: 'Confirmação',
          isActive: currentStep == 3,
        ),
      ],
    );
  }
}

class _BookingStep extends StatelessWidget {
  const _BookingStep({
    required this.number,
    required this.label,
    this.isActive = false,
    this.isCompleted = false,
  });

  final int number;
  final String label;
  final bool isActive;
  final bool isCompleted;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    final isHighlighted = isActive || isCompleted;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          CircleAvatar(
            radius: 16,
            backgroundColor: isHighlighted
                ? colors.primary
                : colors.surfaceContainerHighest,
            foregroundColor: isHighlighted
                ? colors.onPrimary
                : colors.onSurfaceVariant,
            child: isCompleted
                ? const Icon(Icons.check, size: 18)
                : Text('$number'),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            label,
            style: TextStyle(
              color: isHighlighted ? colors.primary : colors.onSurfaceVariant,
              fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }
}
