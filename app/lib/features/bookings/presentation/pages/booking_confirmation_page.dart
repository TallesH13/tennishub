import 'package:material_ui/material_ui.dart';
import 'package:tennishub/core/layout/app_page.dart';
import 'package:tennishub/core/theme/app_spacing.dart';
import 'package:tennishub/features/bookings/domain/booking.dart';
import 'package:tennishub/features/bookings/presentation/widgets/booking_confirmation.dart';
import 'package:tennishub/features/courts/presentation/widgets/booking_steps.dart';

/// Terceira etapa do agendamento público:
/// confirmação e apresentação do código da reserva.
class BookingConfirmationPage extends StatelessWidget {
  const BookingConfirmationPage({
    super.key,
    required this.booking,
    required this.onReturn,
  });

  /// Reserva confirmada e retornada pelo repositório.
  final Booking booking;

  /// Retorna à consulta pública de horários.
  final VoidCallback onReturn;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return AppPage(
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Reserve uma quadra', style: textTheme.headlineMedium),

            const SizedBox(height: AppSpacing.sm),

            const Text(
              'Seu agendamento foi realizado. '
              'Confira os detalhes da sua reserva.',
            ),

            const SizedBox(height: AppSpacing.xl),

            const BookingSteps(currentStep: 3),

            const SizedBox(height: AppSpacing.xl),

            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 640),
                child: BookingConfirmation(
                  booking: booking,
                  onReturn: onReturn,
                ),
              ),
            ),

            const SizedBox(height: AppSpacing.lg),
          ],
        ),
      ),
    );
  }
}
