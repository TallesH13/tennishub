import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tennishub/core/formatting/br_format.dart';
import 'package:tennishub/core/network/api_exception.dart';
import 'package:tennishub/core/router/app_routes.dart';
import 'package:tennishub/core/theme/app_colors.dart';
import 'package:tennishub/core/theme/app_spacing.dart';
import 'package:tennishub/core/time/clock.dart';
import 'package:tennishub/features/courts/domain/court.dart';
import 'package:tennishub/features/courts/presentation/state/court_admin_providers.dart';
import 'package:tennishub/features/courts/presentation/state/court_admin_rules.dart';
import 'package:tennishub/features/courts/presentation/widgets/court_dialogs.dart';

/// Chaves da lista de quadras, usadas nos testes.
abstract final class AdminCourtsKeys {
  static const create = Key('courts-create');

  static Key edit(String courtId) => Key('courts-edit-$courtId');

  static Key remove(String courtId) => Key('courts-remove-$courtId');

  static Key schedule(String courtId) => Key('courts-schedule-$courtId');
}

/// Quadras do clube no painel (rota `/admin/quadras`, RF06).
class AdminCourtsPage extends ConsumerWidget {
  const AdminCourtsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final courts = ref.watch(adminCourtsProvider);
    final today = ref.watch(clockProvider)();

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Quadras', style: textTheme.headlineMedium),
                    const SizedBox(height: AppSpacing.xs),
                    const Text(
                      'Quadras removidas continuam no histórico de reservas.',
                    ),
                  ],
                ),
              ),
              FilledButton.icon(
                key: AdminCourtsKeys.create,
                onPressed: () => showCourtFormDialog(context),
                icon: const Icon(Icons.add),
                label: const Text('Nova quadra'),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          courts.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(AppSpacing.xxl),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (error, _) => _LoadError(
              message: error is ApiException
                  ? error.message
                  : 'Não foi possível carregar as quadras.',
              onRetry: () => ref.invalidate(adminCourtsProvider),
            ),
            data: (list) => list.isEmpty
                ? const _EmptyCourts()
                : _CourtsTable(courts: list, today: today),
          ),
        ],
      ),
    );
  }
}

class _CourtsTable extends StatelessWidget {
  const _CourtsTable({required this.courts, required this.today});

  final List<Court> courts;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final headerStyle = TextStyle(
      color: colors.onSurfaceVariant,
      fontWeight: FontWeight.w500,
    );

    return Card(
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(
            color: colors.surfaceContainer,
            child: _TableRow(
              height: 48,
              name: Text('Nome', style: headerStyle),
              price: Text('Valor por hora', style: headerStyle),
              situation: Text('Situação', style: headerStyle),
            ),
          ),
          for (final court in courts) ...[
            const Divider(height: 1),
            _TableRow(
              height: 56,
              name: Text(
                court.name,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w500),
              ),
              price: Text(
                court.hourlyPriceCents == null
                    ? '—'
                    : BrFormat.money(court.hourlyPriceCents!),
              ),
              situation: Align(
                alignment: Alignment.centerLeft,
                child: _SituationChip(court: court, today: today),
              ),
              actions: _CourtActions(court: court),
            ),
          ],
        ],
      ),
    );
  }
}

/// Linha da tabela de quadras: colunas proporcionais e ações à direita.
class _TableRow extends StatelessWidget {
  const _TableRow({
    required this.height,
    required this.name,
    required this.price,
    required this.situation,
    this.actions,
  });

  /// Largura da coluna de ações: até 3 ícones de 48 px.
  static const double _actionsWidth = 160;

  final double height;
  final Widget name;
  final Widget price;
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
            Expanded(flex: 3, child: name),
            Expanded(flex: 2, child: price),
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

/// Ações da linha: ícones com dica, de largura fixa, para a tabela não
/// depender do tamanho dos textos.
class _CourtActions extends StatelessWidget {
  const _CourtActions({required this.court});

  final Court court;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          key: AdminCourtsKeys.schedule(court.id),
          tooltip: 'Horários',
          onPressed: () => context.go(AppRoutes.adminCourtSchedule(court.id)),
          icon: const Icon(Icons.schedule),
        ),
        IconButton(
          key: AdminCourtsKeys.edit(court.id),
          tooltip: 'Editar',
          onPressed: () => showCourtFormDialog(context, court: court),
          icon: const Icon(Icons.edit_outlined),
        ),
        if (court.unavailableFrom == null)
          IconButton(
            key: AdminCourtsKeys.remove(court.id),
            tooltip: 'Remover',
            color: Theme.of(context).colorScheme.error,
            onPressed: () => showRemoveCourtDialog(context, court),
            icon: const Icon(Icons.delete_outline),
          ),
      ],
    );
  }
}

class _SituationChip extends StatelessWidget {
  const _SituationChip({required this.court, required this.today});

  final Court court;
  final DateTime today;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final (background, foreground) = switch (courtSituation(court, today)) {
      CourtSituation.active => (
        colors.primaryContainer,
        colors.onPrimaryContainer,
      ),
      CourtSituation.leaving => (
        AppColors.warningContainer,
        AppColors.onWarningContainer,
      ),
      CourtSituation.removed => (
        colors.surfaceContainerHighest,
        colors.onSurfaceVariant,
      ),
    };

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: AppSpacing.xs,
      ),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        courtSituationLabel(court, today),
        style: TextStyle(
          color: foreground,
          fontWeight: FontWeight.w500,
          fontSize: 13,
        ),
      ),
    );
  }
}

class _EmptyCourts extends StatelessWidget {
  const _EmptyCourts();

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          children: [
            const Icon(Icons.stadium_outlined, size: 40),
            const SizedBox(height: AppSpacing.md),
            Text(
              'Nenhuma quadra cadastrada',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: AppSpacing.sm),
            const Text(
              'Cadastre a primeira quadra e depois defina os horários de funcionamento dela.',
            ),
            const SizedBox(height: AppSpacing.lg),
            FilledButton.icon(
              onPressed: () => showCourtFormDialog(context),
              icon: const Icon(Icons.add),
              label: const Text('Cadastrar primeira quadra'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Erro ao carregar dados do painel, com botão para tentar de novo.
class _LoadError extends StatelessWidget {
  const _LoadError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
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
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Tentar novamente'),
            ),
          ],
        ),
      ),
    );
  }
}
