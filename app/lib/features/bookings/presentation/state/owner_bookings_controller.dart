import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tennishub/core/network/api_exception.dart';
import 'package:tennishub/core/time/clock.dart';
import 'package:tennishub/features/bookings/data/bookings_providers.dart';
import 'package:tennishub/features/bookings/domain/booking.dart';

/// Em que ponto está a lista de agendamentos.
enum OwnerBookingsStatus { loading, success, failure }

/// Estado da tela de agendamentos do painel.
final class OwnerBookingsState {
  const OwnerBookingsState({
    required this.query,
    this.status = OwnerBookingsStatus.loading,
    this.page,
    this.errorMessage,
  });

  /// Filtros e página da última busca.
  final BookingQuery query;

  final OwnerBookingsStatus status;

  /// Resultado (só quando [status] é `success`).
  final BookingPage? page;

  /// Mensagem do erro (só quando [status] é `failure`).
  final String? errorMessage;
}

/// Busca os agendamentos do painel (RF08). A tela só lê o estado e chama
/// estes métodos.
class OwnerBookingsController extends Notifier<OwnerBookingsState> {
  static const String _loadErrorMessage =
      'Não foi possível carregar os agendamentos. Tente novamente.';

  /// Número da última busca, para ignorar respostas que chegam fora de ordem.
  int _lastRequest = 0;

  /// Filtros iniciais: de hoje em diante, em todas as quadras.
  BookingQuery get defaultQuery {
    final now = ref.read(clockProvider)();
    return BookingQuery(from: DateTime(now.year, now.month, now.day));
  }

  @override
  OwnerBookingsState build() {
    final query = defaultQuery;
    unawaited(Future.microtask(() => _load(query)));
    return OwnerBookingsState(query: query);
  }

  /// Busca com novos filtros, a partir da primeira página.
  Future<void> search(BookingQuery query) => _load(query.atPage(1));

  /// Volta aos filtros iniciais.
  Future<void> clearFilters() => _load(defaultQuery);

  Future<void> goToPage(int page) => _load(state.query.atPage(page));

  /// Refaz a última busca (ex.: depois de realocar ou cancelar).
  Future<void> reload() => _load(state.query);

  Future<void> _load(BookingQuery query) async {
    if (!ref.mounted) {
      return;
    }
    final request = ++_lastRequest;
    state = OwnerBookingsState(query: query);

    try {
      final page = await ref
          .read(ownerBookingsRepositoryProvider)
          .listBookings(query);
      if (!ref.mounted || request != _lastRequest) {
        return;
      }
      state = OwnerBookingsState(
        query: query,
        status: OwnerBookingsStatus.success,
        page: page,
      );
    } on Exception catch (error) {
      if (!ref.mounted || request != _lastRequest) {
        return;
      }
      state = OwnerBookingsState(
        query: query,
        status: OwnerBookingsStatus.failure,
        errorMessage: error is ApiException ? error.message : _loadErrorMessage,
      );
    }
  }
}

final ownerBookingsControllerProvider =
    NotifierProvider.autoDispose<OwnerBookingsController, OwnerBookingsState>(
      OwnerBookingsController.new,
    );
