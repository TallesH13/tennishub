import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tennishub/core/network/api_exception.dart';
import 'package:tennishub/core/time/clock.dart';
import 'package:tennishub/features/bookings/data/bookings_providers.dart';
import 'package:tennishub/features/bookings/domain/booking.dart';
import 'package:tennishub/features/bookings/domain/bookings_repository.dart';
import 'package:tennishub/features/bookings/presentation/state/owner_bookings_controller.dart';

/// "Agora" fixo: terça, 01/12/2026, 9h.
final DateTime now = DateTime(2026, 12, 1, 9);
final DateTime today = DateTime(2026, 12, 1);

BookingPage emptyPage(BookingQuery query) => BookingPage(
  bookings: const [],
  total: 0,
  page: query.page,
  pageSize: BookingQuery.pageSize,
);

/// Repositório que guarda as buscas e responde com [onList].
class StubOwnerBookingsRepository implements OwnerBookingsRepository {
  final List<BookingQuery> queries = [];
  Future<BookingPage> Function(BookingQuery query) onList = (query) async =>
      emptyPage(query);

  @override
  Future<BookingPage> listBookings(BookingQuery query) {
    queries.add(query);
    return onList(query);
  }

  @override
  Future<Booking> relocateBooking(
    String bookingId, {
    required String courtId,
    required DateTime startsAt,
    required String reason,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<Booking> cancelBooking(String bookingId, {required String reason}) {
    throw UnimplementedError();
  }
}

void main() {
  late StubOwnerBookingsRepository repository;
  late ProviderContainer container;

  OwnerBookingsState state() => container.read(ownerBookingsControllerProvider);
  OwnerBookingsController controller() =>
      container.read(ownerBookingsControllerProvider.notifier);

  /// Deixa terminar as buscas que já começaram.
  Future<void> settle() => Future<void>.delayed(Duration.zero);

  setUp(() {
    repository = StubOwnerBookingsRepository();
    container = ProviderContainer(
      overrides: [
        clockProvider.overrideWithValue(() => now),
        ownerBookingsRepositoryProvider.overrideWithValue(repository),
      ],
    );
    addTearDown(container.dispose);
  });

  /// Abre a tela: o controlador começa a primeira busca.
  void open() => container.listen(ownerBookingsControllerProvider, (_, _) {});

  test('abre carregando de hoje em diante e mostra o resultado', () async {
    open();
    expect(state().status, OwnerBookingsStatus.loading);
    expect(state().query, BookingQuery(from: today));

    await settle();

    expect(repository.queries, [BookingQuery(from: today)]);
    expect(state().status, OwnerBookingsStatus.success);
    expect(state().page?.total, 0);
  });

  test('filtra a partir da 1ª página e troca de página sem perder os '
      'filtros', () async {
    open();
    await settle();
    final filters = BookingQuery(
      from: today,
      courtId: '2',
      client: 'Ana',
      page: 3,
    );

    await controller().search(filters);
    expect(state().query, filters.atPage(1));

    await controller().goToPage(2);
    expect(repository.queries.last, filters.atPage(2));

    await controller().clearFilters();
    expect(state().query, BookingQuery(from: today));
  });

  test(
    'erro da API mostra a mensagem e "tentar de novo" refaz a busca',
    () async {
      repository.onList = (_) async => throw const NetworkException();
      open();
      await settle();

      expect(state().status, OwnerBookingsStatus.failure);
      expect(state().errorMessage, const NetworkException().message);

      repository.onList = (query) async => emptyPage(query);
      await controller().reload();

      expect(state().status, OwnerBookingsStatus.success);
      expect(repository.queries, hasLength(2));
    },
  );

  test('erro inesperado mostra uma mensagem genérica', () async {
    repository.onList = (_) async => throw Exception('detalhe técnico');
    open();
    await settle();

    expect(
      state().errorMessage,
      'Não foi possível carregar os agendamentos. Tente novamente.',
    );
  });

  test('ignora a resposta de uma busca antiga que chega depois', () async {
    open();
    await settle();
    final slow = Completer<BookingPage>();
    repository.onList = (_) => slow.future;
    final oldSearch = controller().search(const BookingQuery(client: 'antiga'));

    repository.onList = (query) async => emptyPage(query);
    await controller().search(const BookingQuery(client: 'nova'));
    slow.complete(
      const BookingPage(
        bookings: [],
        total: 99,
        page: 1,
        pageSize: BookingQuery.pageSize,
      ),
    );
    await oldSearch;

    expect(state().query.client, 'nova');
    expect(state().page?.total, 0);
  });
}
