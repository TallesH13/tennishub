import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tennishub/core/theme/app_colors.dart';
import 'package:tennishub/core/theme/app_spacing.dart';
import 'package:tennishub/features/bookings/domain/booking.dart';

/// Apresenta a confirmação de uma reserva realizada pelo cliente.
class BookingConfirmation extends StatelessWidget {
  const BookingConfirmation({
    super.key,
    required this.booking,
    required this.onReturn,
  });

  final Booking booking;

  /// Retorna à consulta pública de horários.
  final VoidCallback onReturn;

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

  /// Copia o código retornado pelo repositório.
  Future<void> _copyCode(BuildContext context) async {
    try {
      await Clipboard.setData(ClipboardData(text: booking.code));

      if (!context.mounted) {
        return;
      }

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(content: Text('Código da reserva copiado!')),
        );
    } on Exception {
      if (!context.mounted) {
        return;
      }

      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Não foi possível copiar o código. '
              'Copie-o manualmente.',
            ),
          ),
        );
    }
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
            // Indicador visual de sucesso.
            const Center(
              child: CircleAvatar(
                radius: 36,
                backgroundColor: AppColors.slotAvailable,
                child: Icon(
                  Icons.check_circle_outline,
                  size: 44,
                  color: AppColors.courtGreen,
                ),
              ),
            ),

            const SizedBox(height: AppSpacing.md),

            Text(
              'Reserva confirmada!',
              key: const ValueKey('booking-confirmation-title'),
              textAlign: TextAlign.center,
              style: theme.textTheme.headlineSmall?.copyWith(
                color: colors.primary,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: AppSpacing.sm),

            const Text(
              'Sua quadra foi reservada com sucesso.',
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: AppSpacing.lg),

            const Divider(),

            const SizedBox(height: AppSpacing.md),

            Text('Detalhes da reserva', style: theme.textTheme.titleMedium),

            const SizedBox(height: AppSpacing.md),

            _ConfirmationItem(label: 'Quadra', value: booking.courtName),

            _ConfirmationItem(
              label: 'Data',
              value: _formatDate(booking.startsAt),
            ),

            _ConfirmationItem(
              label: 'Horário',
              value:
                  '${_formatTime(booking.startsAt)}'
                  ' - '
                  '${_formatTime(booking.endsAt)}',
            ),

            const _ConfirmationItem(label: 'Duração', value: '1 hora'),

            const SizedBox(height: AppSpacing.md),

            // Código de identificação da reserva.
            Container(
              padding: const EdgeInsets.all(AppSpacing.lg),
              decoration: BoxDecoration(
                color: colors.primaryContainer,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Column(
                children: [
                  Text(
                    'Código da reserva',
                    style: theme.textTheme.titleSmall?.copyWith(
                      color: colors.onPrimaryContainer,
                    ),
                  ),

                  const SizedBox(height: AppSpacing.sm),

                  SelectableText(
                    booking.code,
                    key: const ValueKey('booking-confirmation-code'),
                    textAlign: TextAlign.center,
                    style: theme.textTheme.headlineMedium?.copyWith(
                      color: colors.onPrimaryContainer,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 3,
                    ),
                  ),

                  const SizedBox(height: AppSpacing.md),

                  OutlinedButton.icon(
                    key: const ValueKey('booking-copy-code-button'),
                    onPressed: () => _copyCode(context),
                    icon: const Icon(Icons.copy_outlined),
                    label: const Text('Copiar código'),
                  ),
                ],
              ),
            ),

            const SizedBox(height: AppSpacing.lg),

            // Orientação para futuras operações sobre a reserva.
            Container(
              padding: const EdgeInsets.all(AppSpacing.md),
              decoration: BoxDecoration(
                color: AppColors.warningContainer,
                borderRadius: BorderRadius.circular(AppRadius.md),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.info_outline,
                    color: AppColors.onWarningContainer,
                  ),

                  const SizedBox(width: AppSpacing.sm),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Guarde seu código!',
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: AppColors.onWarningContainer,
                            fontWeight: FontWeight.bold,
                          ),
                        ),

                        const SizedBox(height: AppSpacing.xs),

                        const Text(
                          'Você precisará do código da reserva '
                          'e do telefone informado para '
                          'cancelar ou remarcar seu horário.',
                          style: TextStyle(color: AppColors.onWarningContainer),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: AppSpacing.lg),

            FilledButton(
              key: const ValueKey('booking-return-home-button'),
              onPressed: onReturn,
              child: const Text('Voltar aos horários'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Apresenta uma informação da reserva confirmada.
class _ConfirmationItem extends StatelessWidget {
  const _ConfirmationItem({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(color: colors.onSurfaceVariant)),

          const SizedBox(width: AppSpacing.sm),

          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
  }
}
