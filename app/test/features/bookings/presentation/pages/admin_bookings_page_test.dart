import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tennishub/core/fake/fake_backend.dart';
import 'package:tennishub/core/fake/fake_backend_provider.dart';
import 'package:tennishub/core/network/api_exception.dart';
import 'package:tennishub/core/router/app_routes.dart';
import 'package:tennishub/features/bookings/data/bookings_providers.dart';
import 'package:tennishub/features/bookings/data/fake_bookings_repository.dart';
import 'package:tennishub/features/bookings/domain/booking.dart';
import 'package:tennishub/features/bookings/presentation/pages/admin_bookings_page.dart';
import 'package:tennishub/features/bookings/presentation/widgets/booking_filter_bar.dart';
import 'package:tennishub/features/bookings/presentation/widgets/owner_booking_dialogs.dart';

import '../../../../support/app_test_support.dart';

/// Agendamentos de exemplo do backend falso em 01/12/2026 (ids 6 a 13), de
/// hoje em diante: 8 no total.
///
/// - id 6: Ana Paula Ribeiro, Quadra 1, quarta 02/12 às 18h.
/// - id 7: Marcos Vinícius Lopes, Quadra 1, quarta 02/12 às 19h.
/// - id 13: Marcos Vinícius Lopes, Quadra 2, sexta 04/12 às 17h.
const String anaId = '6';
const String marcosId = '7';

/// Falha na primeira busca e funciona depois.
class FlakyOwnerBookingsRepository extends FakeOwnerBookingsRepository {
  FlakyOwnerBookingsRepository(super.backend);

  bool fail = true;

  @override
  Future<BookingPage> listBookings(BookingQuery query) async {
    if (fail) {
      fail = false;
      throw const NetworkException();
    }
    return super.listBookings(query);
  }
}

Future<void> tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> typeReason(WidgetTester tester, String reason) async {
  await tester.ensureVisible(find.byKey(OwnerBookingDialogKeys.reason));
  await tester.enterText(find.byKey(OwnerBookingDialogKeys.reason), reason);
  await tester.pump();
}

/// Texto [text] dentro do aviso de ligar para o cliente.
Finder inNotice(String text) => find.descendant(
  of: find.byType(CustomerNoticeDialog),
  matching: find.text(text),
);

void main() {
  group('lista', () {
    testWidgets('mostra de hoje em diante com cliente, código e situação', (
      tester,
    ) async {
      await pumpOwnerPanel(tester, AppRoutes.adminBookings);

      expect(find.text('8 agendamentos'), findsOneWidget);
      expect(find.text('Ana Paula Ribeiro'), findsNWidgets(2));
      expect(find.text('(31) 98765-4321'), findsNWidgets(2));
      expect(find.text('02/12/2026 18:00'), findsNWidgets(2));
      expect(find.text('Confirmada'), findsNWidgets(8));
      expect(find.byKey(AdminBookingsKeys.relocate(anaId)), findsOneWidget);
      expect(find.byKey(AdminBookingsKeys.cancel(anaId)), findsOneWidget);
      expect(find.byKey(AdminBookingsKeys.nextPage), findsNothing);
    });

    testWidgets('abre pelo menu do painel', (tester) async {
      await pumpOwnerPanel(tester, AppRoutes.admin);

      await tester.tap(find.text('Agendamentos').first);
      await tester.pumpAndSettle();

      expect(find.byType(AdminBookingsPage), findsOneWidget);
    });

    testWidgets('filtra por cliente e quadra juntos e limpa os filtros', (
      tester,
    ) async {
      await pumpOwnerPanel(tester, AppRoutes.adminBookings);

      await tester.enterText(find.byKey(BookingFilterKeys.client), 'marcos');
      await tester.tap(find.byKey(BookingFilterKeys.court));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Quadra 2').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(BookingFilterKeys.search));
      await tester.pumpAndSettle();

      expect(find.text('1 agendamento'), findsOneWidget);
      expect(find.text('04/12/2026 17:00'), findsOneWidget);

      await tester.tap(find.byKey(BookingFilterKeys.clear));
      await tester.pumpAndSettle();

      expect(find.text('8 agendamentos'), findsOneWidget);
      final client = tester.widget<TextFormField>(
        find.byKey(BookingFilterKeys.client),
      );
      expect(client.controller?.text, isEmpty);
    });

    testWidgets('período sem agendamentos mostra a mensagem de vazio', (
      tester,
    ) async {
      await pumpOwnerPanel(tester, AppRoutes.adminBookings);

      await tester.enterText(find.byKey(BookingFilterKeys.from), '10122026');
      await tester.enterText(find.byKey(BookingFilterKeys.to), '11122026');
      await tester.tap(find.byKey(BookingFilterKeys.search));
      await tester.pumpAndSettle();

      expect(find.text('Nenhum agendamento encontrado'), findsOneWidget);
    });

    testWidgets('data final antes da inicial não busca', (tester) async {
      await pumpOwnerPanel(tester, AppRoutes.adminBookings);

      await tester.enterText(find.byKey(BookingFilterKeys.from), '05122026');
      await tester.enterText(find.byKey(BookingFilterKeys.to), '03122026');
      await tester.tap(find.byKey(BookingFilterKeys.search));
      await tester.pumpAndSettle();

      expect(
        find.text('A data final não pode ser anterior à inicial.'),
        findsOneWidget,
      );
      expect(find.text('8 agendamentos'), findsOneWidget);
    });

    testWidgets('erro mostra a mensagem e "Tentar novamente" refaz a busca', (
      tester,
    ) async {
      await pumpOwnerPanel(
        tester,
        AppRoutes.adminBookings,
        overrides: [
          ownerBookingsRepositoryProvider.overrideWithValue(
            FlakyOwnerBookingsRepository(FakeBackend(clock: () => panelNow)),
          ),
        ],
      );

      expect(find.text(const NetworkException().message), findsOneWidget);

      await tester.tap(find.byKey(AdminBookingsKeys.retry));
      await tester.pumpAndSettle();

      expect(find.text('8 agendamentos'), findsOneWidget);
    });

    testWidgets('pagina de 50 em 50', (tester) async {
      await pumpOwnerPanel(tester, AppRoutes.adminBookings);
      final backend = appContainer(tester).read(fakeBackendProvider);
      var created = 0;
      for (final courtId in ['1', '3']) {
        for (var hour = 7; hour <= 17; hour++) {
          for (final day in [2, 3]) {
            backend.createBooking(
              BookingRequest(
                courtId: courtId,
                startsAt: DateTime(2026, 12, day, hour),
                customerName: 'Cliente $created',
                customerPhone: '31${900000000 + created}',
              ),
            );
            created++;
          }
        }
      }

      await tester.tap(find.byKey(BookingFilterKeys.search));
      await tester.pumpAndSettle();
      final total = 8 + created;
      expect(find.text('1–50 de $total agendamentos'), findsOneWidget);

      await tapVisible(tester, find.byKey(AdminBookingsKeys.nextPage));

      expect(find.text('51–$total de $total agendamentos'), findsOneWidget);
      expect(find.text('Página 2'), findsOneWidget);
    });
  });

  group('realocar', () {
    testWidgets('move para um horário livre, avisa o cliente e copia o '
        'telefone', (tester) async {
      String? copied;
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          final arguments = call.arguments as Map;
          copied = arguments['text'] as String?;
        }
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );

      await pumpOwnerPanel(tester, AppRoutes.adminBookings);
      await tester.tap(find.byKey(AdminBookingsKeys.relocate(anaId)));
      await tester.pumpAndSettle();

      expect(find.byType(RelocateBookingDialog), findsOneWidget);
      await tapVisible(
        tester,
        find.widgetWithText(OutlinedButton, 'Livre').first,
      );
      expect(
        find.text('Novo horário: Quadra 1, 02/12/2026 07:00'),
        findsOneWidget,
      );

      await typeReason(tester, 'Manutenção da rede');
      await tester.tap(find.byKey(OwnerBookingDialogKeys.saveRelocation));
      await tester.pumpAndSettle();

      expect(find.byType(RelocateBookingDialog), findsNothing);
      expect(
        inNotice(
          'O agendamento foi realocado para Quadra 1, 02/12/2026 07:00.',
        ),
        findsOneWidget,
      );
      expect(inNotice('Ana Paula Ribeiro'), findsOneWidget);

      await tester.tap(find.byKey(OwnerBookingDialogKeys.copyPhone));
      await tester.pumpAndSettle();

      expect(copied, '(31) 98765-4321');
      expect(inNotice('Telefone copiado'), findsOneWidget);

      await tester.tap(find.text('Fechar'));
      await tester.pumpAndSettle();

      expect(find.text('Realocada'), findsOneWidget);
      expect(find.text('Manutenção da rede'), findsOneWidget);
      expect(find.text('02/12/2026 07:00'), findsOneWidget);
    });

    testWidgets('exige o novo horário e o motivo', (tester) async {
      await pumpOwnerPanel(tester, AppRoutes.adminBookings);
      await tester.tap(find.byKey(AdminBookingsKeys.relocate(anaId)));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(OwnerBookingDialogKeys.saveRelocation));
      await tester.pumpAndSettle();

      expect(find.text('Informe o motivo.'), findsOneWidget);
      expect(find.text('Escolha um horário livre na grade.'), findsOneWidget);
      expect(find.byType(RelocateBookingDialog), findsOneWidget);
    });

    testWidgets('destino ocupado mostra o erro e mantém o agendamento', (
      tester,
    ) async {
      await pumpOwnerPanel(tester, AppRoutes.adminBookings);
      await tester.tap(find.byKey(AdminBookingsKeys.relocate(anaId)));
      await tester.pumpAndSettle();
      await tapVisible(
        tester,
        find.widgetWithText(OutlinedButton, 'Livre').first,
      );

      // Outro cliente reserva o mesmo horário antes de o proprietário salvar.
      appContainer(tester)
          .read(fakeBackendProvider)
          .createBooking(
            BookingRequest(
              courtId: '1',
              startsAt: DateTime(2026, 12, 2, 7),
              customerName: 'Outro Cliente',
              customerPhone: '31911112222',
            ),
          );
      await typeReason(tester, 'Manutenção da rede');
      await tester.tap(find.byKey(OwnerBookingDialogKeys.saveRelocation));
      await tester.pumpAndSettle();

      expect(
        find.text(const SlotUnavailableException().message),
        findsOneWidget,
      );
      expect(find.text('Escolha um horário livre na grade.'), findsOneWidget);

      await tester.tap(find.text('Voltar'));
      await tester.pumpAndSettle();

      expect(find.byType(RelocateBookingDialog), findsNothing);
      expect(find.byType(CustomerNoticeDialog), findsNothing);
      expect(find.text('Realocada'), findsNothing);
    });
  });

  group('cancelar', () {
    testWidgets('cancela com o motivo e avisa o cliente', (tester) async {
      await pumpOwnerPanel(tester, AppRoutes.adminBookings);
      await tester.tap(find.byKey(AdminBookingsKeys.cancel(marcosId)));
      await tester.pumpAndSettle();

      await typeReason(tester, 'ok');
      await tester.tap(find.byKey(OwnerBookingDialogKeys.confirmCancel));
      await tester.pumpAndSettle();
      expect(
        find.text('O motivo deve ter pelo menos 3 caracteres.'),
        findsOneWidget,
      );

      await typeReason(tester, 'Chuva forte');
      await tester.tap(find.byKey(OwnerBookingDialogKeys.confirmCancel));
      await tester.pumpAndSettle();

      expect(find.byType(CancelBookingDialog), findsNothing);
      expect(
        inNotice('O agendamento foi cancelado e o horário ficou livre.'),
        findsOneWidget,
      );
      expect(inNotice('Marcos Vinícius Lopes'), findsOneWidget);
      expect(inNotice('(31) 99812-3044'), findsOneWidget);

      await tester.tap(find.text('Fechar'));
      await tester.pumpAndSettle();

      expect(find.text('Cancelada pelo clube'), findsOneWidget);
      expect(find.text('Chuva forte'), findsOneWidget);
      expect(find.byKey(AdminBookingsKeys.cancel(marcosId)), findsNothing);
    });

    testWidgets('"Voltar" fecha sem cancelar', (tester) async {
      await pumpOwnerPanel(tester, AppRoutes.adminBookings);
      await tester.tap(find.byKey(AdminBookingsKeys.cancel(marcosId)));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Voltar'));
      await tester.pumpAndSettle();

      expect(find.byType(CancelBookingDialog), findsNothing);
      expect(find.text('Confirmada'), findsNWidgets(8));
    });
  });
}
