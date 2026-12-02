import 'package:material_ui/material_ui.dart';
import 'package:tennishub/core/theme/app_spacing.dart';
import 'package:tennishub/features/bookings/presentation/state/booking_state.dart';
import 'package:tennishub/features/bookings/presentation/validation/booking_validators.dart';
import 'package:tennishub/features/bookings/presentation/validation/phone_input_formatter.dart';

/// Formulário de identificação do cliente para
/// realização de uma reserva sem login (RF02).
class BookingForm extends StatefulWidget {
  const BookingForm({
    super.key,
    required this.state,
    required this.onSubmit,
    required this.onBack,
  });

  final BookingState state;

  final void Function(String customerName, String customerPhone) onSubmit;

  final VoidCallback onBack;

  @override
  State<BookingForm> createState() => _BookingFormState();
}

class _BookingFormState extends State<BookingForm> {
  final _formKey = GlobalKey<FormState>();

  final _nameController = TextEditingController();

  final _phoneController = TextEditingController();

  bool get _isBlocked => widget.state.isSubmitting || widget.state.isSuccess;

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();

    super.dispose();
  }

  void _submit() {
    if (_isBlocked) {
      return;
    }

    final isValid = _formKey.currentState?.validate() ?? false;

    if (!isValid) {
      return;
    }

    FocusScope.of(context).unfocus();

    widget.onSubmit(_nameController.text, _phoneController.text);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final state = widget.state;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.lg),
        child: Form(
          key: _formKey,
          autovalidateMode: AutovalidateMode.onUserInteraction,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Seus dados', style: theme.textTheme.titleLarge),

              const SizedBox(height: AppSpacing.sm),

              const Text(
                'Informe seus dados para confirmar a reserva. '
                'Não é necessário criar uma conta.',
              ),

              const SizedBox(height: AppSpacing.lg),

              TextFormField(
                key: const ValueKey('booking-name-field'),
                controller: _nameController,
                enabled: !_isBlocked,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.name],
                decoration: const InputDecoration(
                  labelText: 'Nome completo',
                  hintText: 'Ex.: João da Silva',
                  prefixIcon: Icon(Icons.person_outline),
                  border: OutlineInputBorder(),
                ),
                validator: BookingValidators.validateName,
              ),

              const SizedBox(height: AppSpacing.lg),

              TextFormField(
                key: const ValueKey('booking-phone-field'),
                controller: _phoneController,
                enabled: !_isBlocked,
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.telephoneNumber],
                inputFormatters: const [PhoneInputFormatter()],
                decoration: const InputDecoration(
                  labelText: 'Telefone',
                  hintText: '(DD) 9XXXX-XXXX',
                  prefixIcon: Icon(Icons.phone_outlined),
                  border: OutlineInputBorder(),
                ),
                validator: BookingValidators.validatePhone,
                onFieldSubmitted: (_) => _submit(),
              ),

              const SizedBox(height: AppSpacing.lg),

              Container(
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  color: colors.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(AppRadius.md),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.privacy_tip_outlined,
                      color: colors.onSurfaceVariant,
                    ),

                    const SizedBox(width: AppSpacing.sm),

                    Expanded(
                      child: Text(
                        'Seu nome e telefone são usados apenas para este '
                        'agendamento e só o proprietário da quadra tem acesso '
                        'a eles. Não pedimos senha nem cadastro.',
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                  ],
                ),
              ),

              if (state.hasError && state.errorMessage != null) ...[
                const SizedBox(height: AppSpacing.lg),

                _BookingErrorMessage(message: state.errorMessage!),

                if (state.failure == BookingFailure.dailyLimit) ...[
                  const SizedBox(height: AppSpacing.sm),

                  OutlinedButton(
                    onPressed: widget.onBack,
                    child: const Text('Escolher outra data'),
                  ),
                ],
              ],

              const SizedBox(height: AppSpacing.lg),

              FilledButton(
                key: const ValueKey('booking-submit-button'),
                onPressed: _isBlocked ? null : _submit,
                child: state.isSubmitting
                    ? const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ),

                          SizedBox(width: AppSpacing.sm),

                          Text('Confirmando reserva...'),
                        ],
                      )
                    : const Text('Confirmar reserva'),
              ),

              const SizedBox(height: AppSpacing.sm),

              TextButton(
                key: const ValueKey('booking-back-button'),
                onPressed: _isBlocked ? null : widget.onBack,
                child: const Text('Voltar aos horários'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Apresenta falhas retornadas pelo controlador.
class _BookingErrorMessage extends StatelessWidget {
  const _BookingErrorMessage({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: colors.errorContainer,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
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
