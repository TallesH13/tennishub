import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tennishub/core/router/app_routes.dart';
import 'package:tennishub/features/auth/presentation/pages/login_page.dart';
import 'package:tennishub/features/courts/presentation/pages/admin_courts_page.dart';
import 'package:tennishub/features/courts/presentation/pages/court_schedule_page.dart';
import 'package:tennishub/features/courts/presentation/widgets/court_dialogs.dart';
import 'package:tennishub/features/courts/presentation/widgets/schedule_dialogs.dart';

import '../../../../support/app_test_support.dart';

/// Dados de exemplo do backend falso em 01/12/2026: Quadra 1, Quadra 2 e
/// Quadra Central ativas; Quadra 4 sai em 25/12/2026. A Quadra 1 tem 3
/// reservas a partir de hoje (duas na quarta, 02/12, às 18h e 19h).
void main() {
  group('quadras', () {
    testWidgets('lista as quadras com valor, situação e ações', (tester) async {
      await pumpOwnerPanel(tester, AppRoutes.adminCourts);

      expect(find.text('Quadra Central'), findsOneWidget);
      expect(find.text(r'R$ 120,00'), findsOneWidget);
      expect(find.text('Ativa'), findsNWidgets(3));
      expect(find.text('Sai em 25/12/2026'), findsOneWidget);
      expect(find.byKey(AdminCourtsKeys.remove('1')), findsOneWidget);
      expect(find.byKey(AdminCourtsKeys.remove('4')), findsNothing);
      expect(find.byKey(AdminCourtsKeys.schedule('4')), findsOneWidget);
    });

    testWidgets('cadastra uma quadra e ela aparece na lista', (tester) async {
      await pumpOwnerPanel(tester, AppRoutes.adminCourts);

      await tester.tap(find.byKey(AdminCourtsKeys.create));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(CourtDialogKeys.name), 'Quadra 5');
      await tester.enterText(find.byKey(CourtDialogKeys.price), '95,50');
      await tester.tap(find.byKey(CourtDialogKeys.save));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Quadra 5'), findsOneWidget);
      expect(find.text(r'R$ 95,50'), findsOneWidget);
    });

    testWidgets('não cadastra com nome curto ou valor inválido', (
      tester,
    ) async {
      await pumpOwnerPanel(tester, AppRoutes.adminCourts);

      await tester.tap(find.byKey(AdminCourtsKeys.create));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(CourtDialogKeys.name), 'Q');
      await tester.enterText(find.byKey(CourtDialogKeys.price), 'abc');
      await tester.tap(find.byKey(CourtDialogKeys.save));
      await tester.pumpAndSettle();

      expect(
        find.text('O nome deve ter entre 2 e 60 caracteres.'),
        findsOneWidget,
      );
      expect(
        find.text('Informe um valor como 80,00, ou deixe em branco.'),
        findsOneWidget,
      );
    });

    testWidgets('nome repetido mostra o erro da API no formulário', (
      tester,
    ) async {
      await pumpOwnerPanel(tester, AppRoutes.adminCourts);

      await tester.tap(find.byKey(AdminCourtsKeys.create));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(CourtDialogKeys.name), 'quadra 1');
      await tester.tap(find.byKey(CourtDialogKeys.save));
      await tester.pumpAndSettle();

      expect(find.text('Já existe uma quadra com esse nome.'), findsOneWidget);
      expect(find.byType(AlertDialog), findsOneWidget);
    });

    testWidgets('edita no mesmo formulário e a lista reflete a alteração', (
      tester,
    ) async {
      await pumpOwnerPanel(tester, AppRoutes.adminCourts);

      await tester.tap(find.byKey(AdminCourtsKeys.edit('2')));
      await tester.pumpAndSettle();
      expect(find.text('Editar quadra'), findsOneWidget);
      final price = tester.widget<TextField>(
        find.descendant(
          of: find.byKey(CourtDialogKeys.price),
          matching: find.byType(TextField),
        ),
      );
      expect(price.controller?.text, '80,00');

      await tester.enterText(
        find.byKey(CourtDialogKeys.name),
        'Quadra Coberta',
      );
      await tester.tap(find.byKey(CourtDialogKeys.save));
      await tester.pumpAndSettle();

      expect(find.text('Quadra Coberta'), findsOneWidget);
      expect(find.text('Quadra 2'), findsNothing);
    });

    testWidgets('remove a partir de uma data sem reservas', (tester) async {
      await pumpOwnerPanel(tester, AppRoutes.adminCourts);

      await tester.tap(find.byKey(AdminCourtsKeys.remove('2')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(CourtDialogKeys.removeDate),
        '10/12/2026',
      );
      await tester.tap(find.byKey(CourtDialogKeys.confirmRemove));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(find.text('Sai em 10/12/2026'), findsOneWidget);
      expect(find.byKey(AdminCourtsKeys.remove('2')), findsNothing);
    });

    testWidgets(
      'remoção recusada mostra a mensagem e quantas reservas faltam tratar',
      (tester) async {
        await pumpOwnerPanel(tester, AppRoutes.adminCourts);

        await tester.tap(find.byKey(AdminCourtsKeys.remove('1')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(CourtDialogKeys.confirmRemove));
        await tester.pumpAndSettle();

        expect(
          find.textContaining('há 3 reservas ativas a partir desta data'),
          findsOneWidget,
        );
        expect(find.byType(AlertDialog), findsOneWidget);
        expect(find.text('Sai em'), findsNothing);
      },
    );

    testWidgets('remoção com data no passado é recusada no formulário', (
      tester,
    ) async {
      await pumpOwnerPanel(tester, AppRoutes.adminCourts);

      await tester.tap(find.byKey(AdminCourtsKeys.remove('2')));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(CourtDialogKeys.removeDate),
        '30/11/2026',
      );
      await tester.tap(find.byKey(CourtDialogKeys.confirmRemove));
      await tester.pumpAndSettle();

      expect(find.text('A data não pode ser no passado.'), findsOneWidget);
    });

    testWidgets('sem sessão, a tela de quadras leva ao login', (tester) async {
      await pumpTennisHub(tester, location: AppRoutes.adminCourts);

      expect(find.byKey(LoginKeys.submit), findsOneWidget);
      expect(find.byKey(AdminCourtsKeys.create), findsNothing);
    });
  });

  group('horários', () {
    testWidgets('a ação "Horários" abre o horário da quadra', (tester) async {
      await pumpOwnerPanel(tester, AppRoutes.adminCourts);

      await tester.tap(find.byKey(AdminCourtsKeys.schedule('1')));
      await tester.pumpAndSettle();

      expect(find.text('Horários · Quadra 1'), findsOneWidget);
      expect(find.text('07:00 – 22:00'), findsNWidgets(5));
      expect(find.text('08:00 – 18:00'), findsOneWidget);
      expect(find.text('Fechado'), findsOneWidget);
    });

    testWidgets('faixas sobrepostas no mesmo dia são recusadas no editor', (
      tester,
    ) async {
      await pumpOwnerPanel(tester, AppRoutes.adminCourtSchedule('1'));

      await tester.tap(find.byKey(CourtScheduleKeys.editHours));
      await tester.pumpAndSettle();
      // Segunda já vai das 07:00 às 22:00; a nova faixa começa às 22:00.
      await tester.tap(find.byKey(ScheduleDialogKeys.addRange(1)));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ScheduleDialogKeys.rangeStart(1, 1)));
      await tester.pumpAndSettle();
      await tester.tap(find.text('21:00').last);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ScheduleDialogKeys.save));
      await tester.pumpAndSettle();

      expect(find.byKey(ScheduleDialogKeys.weekdayError(1)), findsOneWidget);
      expect(find.text('As faixas deste dia se sobrepõem.'), findsOneWidget);
      expect(find.byType(AlertDialog), findsOneWidget);
    });

    testWidgets('salvar novo horário avisa as reservas que ficaram de fora', (
      tester,
    ) async {
      await pumpOwnerPanel(tester, AppRoutes.adminCourtSchedule('1'));

      await tester.tap(find.byKey(CourtScheduleKeys.editHours));
      await tester.pumpAndSettle();
      // Fecha a quarta-feira, que tem 2 reservas na Quadra 1 em 02/12.
      await tester.tap(find.byKey(ScheduleDialogKeys.removeRange(3, 0)));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ScheduleDialogKeys.save));
      await tester.pumpAndSettle();

      expect(find.byType(AlertDialog), findsNothing);
      expect(
        find.textContaining('2 reservas ficaram fora do novo horário'),
        findsOneWidget,
      );
      expect(find.text('Fechado'), findsNWidgets(2));
    });

    testWidgets('bloqueia um dia específico e remove um bloqueio', (
      tester,
    ) async {
      await pumpOwnerPanel(tester, AppRoutes.adminCourtSchedule('2'));
      expect(find.text('Manutenção do piso'), findsOneWidget);

      await tester.tap(find.byKey(CourtScheduleKeys.addBlock));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(ScheduleDialogKeys.blockDate),
        '05/12/2026',
      );
      await tester.enterText(
        find.byKey(ScheduleDialogKeys.blockReason),
        'Torneio interno',
      );
      await tester.tap(find.byKey(ScheduleDialogKeys.saveBlock));
      await tester.pumpAndSettle();

      expect(find.text('Torneio interno'), findsOneWidget);
      expect(find.text('05/12/2026 · 00:00 – 24:00'), findsOneWidget);

      await tester.tap(find.byTooltip('Remover bloqueio').first);
      await tester.pumpAndSettle();

      expect(find.text('Manutenção do piso'), findsNothing);
      expect(find.text('Torneio interno'), findsOneWidget);
    });

    testWidgets('bloqueio sem motivo não é salvo', (tester) async {
      await pumpOwnerPanel(tester, AppRoutes.adminCourtSchedule('2'));

      await tester.tap(find.byKey(CourtScheduleKeys.addBlock));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(ScheduleDialogKeys.saveBlock));
      await tester.pumpAndSettle();

      expect(find.text('Informe o motivo do bloqueio.'), findsOneWidget);
      expect(find.byType(AlertDialog), findsOneWidget);
    });
  });
}
