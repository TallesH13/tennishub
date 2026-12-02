import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tennishub/core/formatting/br_format.dart';
import 'package:tennishub/core/theme/app_colors.dart';
import 'package:tennishub/core/theme/app_spacing.dart';
import 'package:tennishub/features/bookings/domain/booking.dart';
import 'package:tennishub/features/bookings/presentation/state/owner_bookings_controller.dart';
import 'package:tennishub/features/bookings/presentation/state/owner_bookings_rules.dart';
import 'package:tennishub/features/bookings/presentation/widgets/booking_filter_bar.dart';
import 'package:tennishub/features/bookings/presentation/widgets/owner_booking_dialogs.dart';

/// Chaves da lista de agendamentos, usadas nos testes.
abstract final class AdminBookingsKeys {
  static const retry = Key('bookings-retry');
  static const previousPage = Key('bookings-previous-page');
  static const nextPage = Key('bookings-next-page');

  static Key relocate(String bookingId) => Key('bookings-relocate-$bookingId');

  static Key cancel(String bookingId) => Key('bookings-cancel-$bookingId');
}

/// Agendamentos no painel (rota `/admin/agendamentos`, RF08 e RF09).
class AdminBookingsPage extends ConsumerWidget {
  const AdminBookingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final state = ref.watch(ownerBookingsControllerProvider);

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Agendamentos', style: textTheme.headlineMedium),
          const SizedBox(height: AppSpacing.xs),
          const Text(
            'Reservas dos clientes. Realoque ou cancele com o motivo e avise '
            'o cliente por telefone.',
          ),
          const SizedBox(height: AppSpacing.lg),
          const BookingFilterBar(),
          const SizedBox(height: AppSpacing.lg),
          switch (state.status) {
            OwnerBookingsStatus.loading => const Padding(
              padding: EdgeInsets.all(AppSpacing.xxl),
              child: Center(child: CircularProgressIndicator()),
            ),
            OwnerBookingsStatus.failure => _LoadError(
              message: state.errorMessage!,
              onRetry: () =>
                  ref.read(ownerBookingsControllerProvider.notifier).reload(),
            ),
            OwnerBookingsStatus.success => _BookingsResult(page: state.page!),
          },
        ],
      ),
    );
  }
}

class _BookingsResult extends ConsumerWidget {
  const _BookingsResult({required this.page});

  final BookingPage page;

  Future<void> _relocate(
    BuildContext context,
    WidgetRef ref,
    Booking booking,
  ) async {
    final relocated = await showRelocateBookingDialog(context, booking);
    if (relocated != null && context.mounted) {
      await _afterChange(context, ref, relocated);
    }
  }

  Future<void> _cancel(
    BuildContext context,
    WidgetRef ref,
    Booking booking,
  ) async {
    final cancelled = await showCancelBookingDialog(context, booking);
    if (cancelled != null && context.mounted) {
      await _afterChange(context, ref, cancelled);
    }
  }

  /// Atualiza a lista e mostra o aviso para ligar para o cliente.
  Future<void> _afterChange(
    BuildContext context,
    WidgetRef ref,
    Booking booking,
  ) {
    unawaited(ref.read(ownerBookingsControllerProvider.notifier).reload());
    return showCustomerNoticeDialog(context, booking);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (page.bookings.isEmpty) {
      return const _EmptyBookings();
    }

    final controller = ref.read(ownerBookingsControllerProvider.notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          bookingPageSummary(page),
          style: Theme.of(context).textTheme.titleSmall,
        ),
        const SizedBox(height: AppSpacing.sm),
        _BookingsTable(
          bookings: page.bookings,
          onRelocate: (booking) => _relocate(context, ref, booking),
          onCancel: (booking) => _cancel(context, ref, booking),
        ),
        if (page.hasPrevious || page.hasNext) ...[
          const SizedBox(height: AppSpacing.sm),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text('Página ${page.page}'),
              const SizedBox(width: AppSpacing.sm),
              IconButton(
                key: AdminBookingsKeys.previousPage,
                tooltip: 'Página anterior',
                onPressed: page.hasPrevious
                    ? () => controller.goToPage(page.page - 1)
                    : null,
                icon: const Icon(Icons.chevron_left),
              ),
              IconButton(
                key: AdminBookingsKeys.nextPage,
                tooltip: 'Próxima página',
                onPressed: page.hasNext
                    ? () => controller.goToPage(page.page + 1)
                    : null,
                icon: const Icon(Icons.chevron_right),
              ),
            ],
          ),
        ],
      ],
    );
  }
}

class _BookingsTable extends StatelessWidget {
  const _BookingsTable({
    required this.bookings,
    required this.onRelocate,
    required this.onCancel,
  });

  final List<Booking> bookings;
  final ValueChanged<Booking> onRelocate;
  final ValueChanged<Booking> onCancel;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final headerStyle = TextStyle(
      color: colors.onSurfaceVariant,
      fontWeight: FontWeight.w500,
    );
    final detailStyle = Theme.of(context).textTheme.bodySmall
        ?.copyWith(color: colors.onSurfaceVariant);

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(
            color: colors.surfaceContainer,
            child: _TableRow(
              height: 48,
              dateTime: Text('Data e hora', style: headerStyle),
              court: Text('Quadra', style: headerStyle),
              customer: Text('Cliente', style: headerStyle),
              code: Text('Código', style: headerStyle),
              situation: Text('Situação', style: headerStyle),
            ),
          ),
          for (final booking in bookings) ...[
            const Divider(height: 1),
            _TableRow(
              height: 72,
              dateTime: Text(BrFormat.dateTime(booking.startsAt)),
              court: Text(
                booking.courtName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              customer: _TwoLines(
                first: Text(
                  booking.customerName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
                second: Text(
                  BrFormat.phone(booking.customerPhone),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: detailStyle,
                ),
              ),
              code: SelectableText(
                booking.code,
                style: const TextStyle(fontFamily: 'monospace'),
              ),
              situation: _SituationCell(
                booking: booking,
                detailStyle: detailStyle,
              ),
              actions: booking.isConfirmed
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          key: AdminBookingsKeys.relocate(booking.id),
                          tooltip: 'Realocar',
                          onPressed: () => onRelocate(booking),
                          icon: const Icon(Icons.swap_horiz),
                        ),
                        IconButton(
                          key: AdminBookingsKeys.cancel(booking.id),
                          tooltip: 'Cancelar',
                          color: colors.error,
                          onPressed: () => onCancel(booking),
                          icon: const Icon(Icons.event_busy),
                        ),
                      ],
                    )
                  : null,
            ),
          ],
        ],
      ),
    );
  }
}

/// Linha da tabela de agendamentos: colunas proporcionais e ações à direita.
class _TableRow extends StatelessWidget {
  const _TableRow({
    required this.height,
    required this.dateTime,
    required this.court,
    required this.customer,
    required this.code,
    required this.situation,
    this.actions,
  });

  /// Largura da coluna de ações: 2 ícones de 48 px.
  static const double _actionsWidth = 104;

  final double height;
  final Widget dateTime;
  final Widget court;
  final Widget customer;
  final Widget code;
  final Widget situation;
  final Widget? actions;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
        child: Row(
          children: [
            Expanded(flex: 2, child: dateTime),
            Expanded(flex: 2, child: court),
            Expanded(flex: 3, child: customer),
            Expanded(flex: 2, child: code),
            Expanded(flex: 3, child: situation),
            SizedBox(
              width: _actionsWidth,
              child: Align(alignment: Alignment.centerRight, child: actions),
            ),
          ],
        ),
      ),
    );
  }
}

class _TwoLines extends StatelessWidget {
  const _TwoLines({required this.first, this.second});

  final Widget first;
  final Widget? second;

  @override
  Widget build(BuildContext context) {
    final second = this.second;
    return Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        first,
        if (second != null) ...[const SizedBox(height: 2), second],
      ],
    );
  }
}

/// Situação do agendamento e, se houver, o motivo da mudança.
class _SituationCell extends StatelessWidget {
  const _SituationCell({required this.booking, required this.detailStyle});

  final Booking booking;
  final TextStyle? detailStyle;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final situation = bookingSituation(booking);
    final reason = bookingSituationReason(booking);
    final (background, foreground) = switch (situation) {
      BookingSituation.confirmed => (
        colors.primaryContainer,
        colors.onPrimaryContainer,
      ),
      BookingSituation.relocated => (
        colors.secondaryContainer,
        colors.onSecondaryContainer,
      ),
      BookingSituation.needsRelocation => (
        AppColors.warningContainer,
        AppColors.onWarningContainer,
      ),
      BookingSituation.cancelledByCustomer ||
      BookingSituation.cancelledByOwner => (
        colors.surfaceContainerHighest,
        colors.onSurfaceVariant,
      ),
    };

    return _TwoLines(
      first: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: AppSpacing.xs,
        ),
        decoration: BoxDecoration(
          color: background,
          borderRadius: BorderRadius.circular(6),
        ),
        child: Text(
          bookingSituationLabel(situation),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: foreground,
            fontWeight: FontWeight.w500,
            fontSize: 13,
          ),
        ),
      ),
      second: reason == null
          ? null
          : Tooltip(
              message: reason,
              child: Text(
                reason,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: detailStyle,
              ),
            ),
    );
  }
}

class _EmptyBookings extends StatelessWidget {
  const _EmptyBookings();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Center(
          child: Column(
            children: [
              const Icon(Icons.event_available_outlined, size: 40),
              const SizedBox(height: AppSpacing.md),
              Text(
                'Nenhum agendamento encontrado',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.sm),
              const Text(
                'Confira os filtros ou clique em "Limpar filtros" para ver '
                'os agendamentos de hoje em diante.',
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Erro ao carregar os agendamentos, com botão para tentar de novo.
class _LoadError extends StatelessWidget {
  const _LoadError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Center(
          child: Column(
            children: [
              Icon(
                Icons.error_outline,
                size: 40,
                color: Theme.of(context).colorScheme.error,
              ),
              const SizedBox(height: AppSpacing.md),
              Text(message, textAlign: TextAlign.center),
              const SizedBox(height: AppSpacing.lg),
              OutlinedButton.icon(
                key: AdminBookingsKeys.retry,
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: const Text('Tentar novamente'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
