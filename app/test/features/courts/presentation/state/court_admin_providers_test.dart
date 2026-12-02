import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tennishub/core/config/app_config.dart';
import 'package:tennishub/core/fake/fake_backend.dart';
import 'package:tennishub/core/fake/fake_backend_provider.dart';
import 'package:tennishub/core/network/api_exception.dart';
import 'package:tennishub/core/time/clock.dart';
import 'package:tennishub/features/courts/presentation/state/court_admin_providers.dart';

/// Terça, 01/12/2026, 9h.
final DateTime now = DateTime(2026, 12, 1, 9);

ProviderContainer createContainer() {
  final container = ProviderContainer(
    overrides: [
      appConfigProvider.overrideWithValue(
        AppConfig.fromUrl('http://localhost'),
      ),
      clockProvider.overrideWithValue(() => now),
      fakeBackendProvider.overrideWithValue(FakeBackend(clock: () => now)),
    ],
    retry: (_, _) => null,
  );
  addTearDown(container.dispose);
  return container;
}

void main() {
  test('lista todas as quadras, inclusive a que vai sair', () async {
    final container = createContainer();
    container.listen(adminCourtsProvider, (_, _) {});

    final courts = await container.read(adminCourtsProvider.future);

    expect(courts.map((court) => court.name), [
      'Quadra 1',
      'Quadra 2',
      'Quadra Central',
      'Quadra 4',
    ]);
  });

  test('junta quadra, horário em vigor e bloqueios', () async {
    final container = createContainer();
    container.listen(courtScheduleProvider('2'), (_, _) {});

    final view = await container.read(courtScheduleProvider('2').future);

    expect(view.court.name, 'Quadra 2');
    expect(view.openingHours?.hoursOn(DateTime(2026, 12, 2)), contains(7));
    expect(view.blocks.single.reason, 'Manutenção do piso');
  });

  test('quadra inexistente lança NotFoundException', () async {
    final container = createContainer();
    container.listen(courtScheduleProvider('99'), (_, _) {});

    await expectLater(
      container.read(courtScheduleProvider('99').future),
      throwsA(isA<NotFoundException>()),
    );
  });
}
