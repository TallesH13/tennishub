import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tennishub/core/network/api_exception.dart';
import 'package:tennishub/features/courts/data/courts_providers.dart';
import 'package:tennishub/features/courts/domain/court.dart';
import 'package:tennishub/features/courts/domain/court_schedule.dart';

/// Quadras do painel, inclusive as que vão sair ou já saíram do sistema.
final adminCourtsProvider = FutureProvider.autoDispose<List<Court>>(
  (ref) => ref.watch(courtsRepositoryProvider).listAllCourts(),
);

/// Dados da tela de horários de uma quadra.
final class CourtScheduleView {
  const CourtScheduleView({
    required this.court,
    required this.openingHours,
    required this.blocks,
  });

  final Court court;

  /// Horário em vigor hoje, ou `null` se ainda não foi cadastrado.
  final OpeningHours? openingHours;

  /// Bloqueios de hoje em diante.
  final List<ScheduleBlock> blocks;
}

/// Quadra, horário em vigor e bloqueios da quadra de id informado.
final courtScheduleProvider = FutureProvider.autoDispose
    .family<CourtScheduleView, String>((ref, courtId) async {
      final courts = await ref.watch(courtsRepositoryProvider).listAllCourts();
      final court = courts.where((court) => court.id == courtId).firstOrNull;
      if (court == null) {
        throw const NotFoundException('Quadra não encontrada.');
      }
      final schedule = ref.watch(courtScheduleRepositoryProvider);
      final openingHours = await schedule.fetchOpeningHours(courtId);
      final blocks = await schedule.listBlocks(courtId);
      return CourtScheduleView(
        court: court,
        openingHours: openingHours,
        blocks: blocks,
      );
    });
