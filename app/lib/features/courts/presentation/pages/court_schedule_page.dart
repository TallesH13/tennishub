import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tennishub/core/formatting/br_format.dart';
import 'package:tennishub/core/network/api_exception.dart';
import 'package:tennishub/core/router/app_routes.dart';
import 'package:tennishub/core/theme/app_spacing.dart';
import 'package:tennishub/features/courts/data/courts_providers.dart';
import 'package:tennishub/features/courts/domain/court_schedule.dart';
import 'package:tennishub/features/courts/presentation/state/court_admin_providers.dart';
import 'package:tennishub/features/courts/presentation/state/court_admin_rules.dart';
import 'package:tennishub/features/courts/presentation/widgets/schedule_dialogs.dart';

/// Chaves da tela de horários, usadas nos testes.
abstract final class CourtScheduleKeys {
  static const editHours = Key('schedule-edit-hours');
  static const addBlock = Key('schedule-add-block');

  static Key deleteBlock(String blockId) =>
      Key('schedule-delete-block-$blockId');
}

/// Horário de funcionamento e bloqueios de uma quadra
/// (rota `/admin/quadras/:courtId/horarios`, RF07).
class CourtSchedulePage extends ConsumerWidget {
  const CourtSchedulePage({super.key, required this.courtId});

  final String courtId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final view = ref.watch(courtScheduleProvider(courtId));

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextButton.icon(
            onPressed: () => context.go(AppRoutes.adminCourts),
            icon: const Icon(Icons.arrow_back),
            label: const Text('Quadras'),
          ),
          const SizedBox(height: AppSpacing.sm),
          view.when(
            loading: () => const Padding(
              padding: EdgeInsets.all(AppSpacing.xxl),
              child: Center(child: CircularProgressIndicator()),
            ),
            error: (error, _) => Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  error is ApiException
                      ? error.message
                      : 'Não foi possível carregar os horários.',
                ),
                const SizedBox(height: AppSpacing.md),
                OutlinedButton.icon(
                  onPressed: () =>
                      ref.invalidate(courtScheduleProvider(courtId)),
                  icon: const Icon(Icons.refresh),
                  label: const Text('Tentar novamente'),
                ),
              ],
            ),
            data: (data) => _ScheduleContent(view: data),
          ),
        ],
      ),
    );
  }
}

class _ScheduleContent extends ConsumerWidget {
  const _ScheduleContent({required this.view});

  final CourtScheduleView view;

  Future<void> _editHours(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final affected = await showOpeningHoursDialog(
      context,
      courtId: view.court.id,
      current: view.openingHours,
    );
    if (affected == null) {
      return;
    }
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          affected == 0
              ? 'Horário salvo.'
              : 'Horário salvo. $affected ${affected == 1 ? 'reserva ficou' : 'reservas ficaram'} '
                    'fora do novo horário e ${affected == 1 ? 'aparece' : 'aparecem'} em Agendamentos para realocação.',
        ),
      ),
    );
  }

  Future<void> _deleteBlock(
    BuildContext context,
    WidgetRef ref,
    ScheduleBlock block,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(courtScheduleRepositoryProvider).deleteBlock(block.id);
      ref.invalidate(courtScheduleProvider(view.court.id));
      messenger.showSnackBar(
        const SnackBar(content: Text('Bloqueio removido.')),
      );
    } on ApiException catch (error) {
      messenger.showSnackBar(SnackBar(content: Text(error.message)));
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final hours = view.openingHours;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Horários · ${view.court.name}', style: textTheme.headlineMedium),
        const SizedBox(height: AppSpacing.xs),
        const Text('Dias e horários em que a quadra aceita reservas.'),
        const SizedBox(height: AppSpacing.lg),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Horário de funcionamento',
                            style: textTheme.titleMedium,
                          ),
                          Text(
                            hours == null
                                ? 'Ainda sem horário: a quadra não aparece para os clientes.'
                                : 'Em vigor desde ${BrFormat.date(hours.validFrom)}',
                            style: textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    OutlinedButton.icon(
                      key: CourtScheduleKeys.editHours,
                      onPressed: () => _editHours(context),
                      icon: const Icon(Icons.edit_outlined),
                      label: Text(
                        hours == null ? 'Definir horário' : 'Editar horário',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.md),
                for (final weekday in weekdayDisplayOrder)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: AppSpacing.xs,
                    ),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 120,
                          child: Text(weekdayNames[weekday]),
                        ),
                        Text(
                          describeWeekday(hours?.ranges ?? const [], weekday),
                          style: const TextStyle(fontWeight: FontWeight.w500),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Bloqueios', style: textTheme.titleMedium),
                          Text(
                            'Fecham um dia ou algumas horas, como manutenção ou torneio.',
                            style: textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    TextButton.icon(
                      key: CourtScheduleKeys.addBlock,
                      onPressed: () =>
                          showBlockDialog(context, courtId: view.court.id),
                      icon: const Icon(Icons.add),
                      label: const Text('Novo bloqueio'),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                if (view.blocks.isEmpty)
                  const Text('Nenhum bloqueio programado.'),
                for (final block in view.blocks)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.event_busy_outlined),
                    title: Text(
                      '${BrFormat.date(block.startsAt)} · '
                      '${hourLabel(block.startsAt.hour)} – ${hourLabel(_endHour(block))}',
                    ),
                    subtitle: Text(block.reason),
                    trailing: IconButton(
                      key: CourtScheduleKeys.deleteBlock(block.id),
                      tooltip: 'Remover bloqueio',
                      onPressed: () => _deleteBlock(context, ref, block),
                      icon: const Icon(Icons.delete_outline),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Hora final do bloqueio no dia em que começa (24 quando vai até o fim do dia).
  static int _endHour(ScheduleBlock block) {
    final sameDay =
        block.endsAt.day == block.startsAt.day &&
        block.endsAt.month == block.startsAt.month;
    return sameDay ? block.endsAt.hour : 24;
  }
}
