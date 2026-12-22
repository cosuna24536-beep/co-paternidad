import 'package:coparenting_flutter/models/expense_reminder.dart';
import 'package:coparenting_flutter/models/expense_summary.dart';
import 'package:coparenting_flutter/models/message_topics.dart';
import 'package:coparenting_flutter/theme/app_theme.dart';
import 'package:coparenting_flutter/widgets/expense_reminder_sheet.dart';
import 'package:coparenting_flutter/widgets/expense_state_summary_row.dart';
import 'package:coparenting_flutter/widgets/message_filter_bar.dart';
import 'package:coparenting_flutter/widgets/state_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _wrap(Widget child) => MaterialApp(
  theme: AppTheme.lightTheme,
  home: Scaffold(body: SingleChildScrollView(child: child)),
);

Map<String, dynamic> _exp({
  String id = 'e1',
  String payer = 'me',
  num amount = 1000,
  String status = 'pending',
  String? due,
  int pct = 50,
}) => {
  'id': id,
  'description': 'Colegiatura',
  'paidByUserId': payer,
  'amountMXN': amount,
  'status': status,
  'dueDate': due,
  'splitPctA': pct,
};

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = true;

  group('1. AppStateView', () {
    testWidgets('primer uso: titulo, frase y un CTA', (t) async {
      var taps = 0;
      await t.pumpWidget(_wrap(AppStateView(
        kind: AppStateKind.firstUse,
        title: 'Sin gastos',
        message: 'Aún no hay gastos.',
        actionLabel: 'Registrar gasto',
        onAction: () => taps++,
      )));
      expect(find.text('Sin gastos'), findsOneWidget);
      expect(find.byType(OutlinedButton), findsOneWidget);
      await t.tap(find.text('Registrar gasto'));
      expect(taps, 1);
    });

    testWidgets('sin resultados: CTA quitar filtros y titulo con semantics',
        (t) async {
      var cleared = false;
      await t.pumpWidget(_wrap(AppStateView.noResults(
        message: 'Nada coincide.',
        onAction: () => cleared = true,
      )));
      expect(find.text('Sin resultados'), findsOneWidget);
      await t.tap(find.text('Quitar filtros'));
      expect(cleared, isTrue);
      expect(
        t.getSemantics(find.text('Sin resultados')),
        matchesSemantics(label: 'Sin resultados', isHeader: true, isLiveRegion: true),
      );
    });

    testWidgets('error recuperable: Reintentar; icono fuera de semantics',
        (t) async {
      var retried = false;
      await t.pumpWidget(_wrap(AppStateView.error(onAction: () => retried = true)));
      expect(find.text('Reintentar'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(AppStateView),
          matching: find.byType(ExcludeSemantics),
        ),
        findsWidgets,
      );
      await t.tap(find.text('Reintentar'));
      expect(retried, isTrue);
    });

    testWidgets('sin onAction no hay boton', (t) async {
      await t.pumpWidget(_wrap(const AppStateView(
        kind: AppStateKind.firstUse,
        title: 'Vacío',
        message: 'Nada aún.',
      )));
      expect(find.byType(OutlinedButton), findsNothing);
    });
  });

  group('5. tokens de estado', () {
    testWidgets('cada tono muestra texto y no solo color', (t) async {
      await t.pumpWidget(_wrap(Column(children: [
        for (final tone in StateTone.values) StateTokenChip(tone: tone),
      ])));
      expect(find.text('Pendiente'), findsOneWidget);
      expect(find.text('Vencido'), findsOneWidget);
      expect(find.text('Error'), findsOneWidget);
      expect(find.text('No disponible'), findsOneWidget);
      expect(find.byType(Icon), findsNWidgets(4));
    });

    test('pendiente y vencido tienen colores distintos', () {
      expect(
        stateToneColor(StateTone.pending, false) ==
            stateToneColor(StateTone.overdue, false),
        isFalse,
      );
    });
  });

  group('2. resumen de estados de gastos', () {
    final now = DateTime(2026, 12, 21);

    test('clasifica por pagar, por recibir, recibido y vencido', () {
      final s = summarizeExpenseStates(
        [
          _exp(id: 'a', payer: 'other', amount: 1000), // por pagar 500
          _exp(id: 'b', payer: 'me', amount: 400), // por recibir
          _exp(id: 'c', payer: 'me', amount: 200, status: 'settled'), // recibido 100
          _exp(id: 'd', payer: 'other', amount: 100, due: '2026-12-01'), // vencido
        ],
        myUserId: 'me',
        now: now,
      );
      expect(s.toPayCount, 2);
      expect(s.toPayAmount, 550);
      expect(s.pendingToReceiveCount, 1);
      expect(s.receivedCount, 1);
      expect(s.receivedAmount, 100);
      expect(s.overdueCount, 1);
    });

    test('ignora privados, rechazados y sugeridos; vacio es isEmpty', () {
      final s = summarizeExpenseStates(
        [
          {..._exp(payer: 'other'), 'isPrivate': true},
          {..._exp(payer: 'other'), 'approvalStatus': 'rejected'},
          {..._exp(payer: 'other'), 'approvalStatus': 'suggested'},
        ],
        myUserId: 'me',
        now: now,
      );
      expect(s.isEmpty, isTrue);
    });

    testWidgets('fila con etiquetas de texto y montos ocultables', (t) async {
      final s = summarizeExpenseStates(
        [
          _exp(id: 'a', payer: 'other', amount: 1000, due: '2026-12-01'),
          _exp(id: 'c', payer: 'me', amount: 200, status: 'settled'),
        ],
        myUserId: 'me',
        now: now,
      );
      await t.pumpWidget(_wrap(ExpenseStateSummaryRow(summary: s)));
      expect(find.textContaining('Por pagar: 1'), findsOneWidget);
      expect(find.textContaining('Recibido: 1'), findsOneWidget);
      expect(find.text('Vencido: 1'), findsOneWidget);
      await t.pumpWidget(
        _wrap(ExpenseStateSummaryRow(summary: s, hideAmounts: true)),
      );
      expect(find.textContaining('***'), findsWidgets);
    });

    testWidgets('sin datos no dibuja nada', (t) async {
      final s = summarizeExpenseStates([], myUserId: 'me', now: now);
      await t.pumpWidget(_wrap(ExpenseStateSummaryRow(summary: s)));
      expect(find.byKey(const Key('expense-state-summary')), findsNothing);
    });
  });

  group('2. recordatorio BIFF', () {
    test('borrador breve, informativo y sin culpar', () {
      final d = buildExpenseReminderDraft(
        _exp(amount: 1000, due: '2026-12-30'),
        otherName: 'Diego',
      );
      expect(d, contains('Hola Diego'));
      expect(d, contains('\$500.00'));
      expect(d, contains('30/12/2026'));
      expect(d.toLowerCase(), isNot(contains('culpa')));
      expect(d.toLowerCase(), isNot(contains('siempre')));
    });

    test('solo gasto propio, abierto y no privado', () {
      expect(canSendExpenseReminder(_exp(), isMine: true), isTrue);
      expect(canSendExpenseReminder(_exp(), isMine: false), isFalse);
      expect(
        canSendExpenseReminder(_exp(status: 'settled'), isMine: true),
        isFalse,
      );
      expect(
        canSendExpenseReminder({..._exp(), 'isPrivate': true}, isMine: true),
        isFalse,
      );
    });

    test('ultimo recordatorio persiste local y sin dato no hay fecha', () async {
      SharedPreferences.setMockInitialValues({});
      expect(await ExpenseReminderStore.lastSent('e1'), isNull);
      await ExpenseReminderStore.markSent('e1', DateTime(2026, 12, 20, 10));
      final d = await ExpenseReminderStore.lastSent('e1');
      expect(d?.year, 2026);
      expect(d?.month, 12);
      expect(d?.day, 20);
      expect(await ExpenseReminderStore.lastSent('e2'), isNull);
    });

    testWidgets('hoja: texto editable, cancelar devuelve null, enviar el texto',
        (t) async {
      String? result = 'sin-resultado';
      await t.pumpWidget(MaterialApp(
        theme: AppTheme.lightTheme,
        home: Builder(
          builder: (ctx) => Scaffold(
            body: TextButton(
              onPressed: () async => result = await showExpenseReminderSheet(
                ctx,
                draft: 'Borrador original',
                lastSent: DateTime(2026, 12, 15),
              ),
              child: const Text('abrir'),
            ),
          ),
        ),
      ));
      await t.tap(find.text('abrir'));
      await t.pumpAndSettle();
      expect(find.text('Último recordatorio: 15/12/2026'), findsOneWidget);
      await t.tap(find.text('Cancelar'));
      await t.pumpAndSettle();
      expect(result, isNull);

      await t.tap(find.text('abrir'));
      await t.pumpAndSettle();
      await t.enterText(find.byKey(const Key('reminder-text')), 'Texto editado');
      await t.tap(find.byKey(const Key('reminder-confirm')));
      await t.pumpAndSettle();
      expect(result, 'Texto editado');
    });

    testWidgets('hoja sin recordatorio previo no muestra fecha', (t) async {
      await t.pumpWidget(MaterialApp(
        theme: AppTheme.lightTheme,
        home: Builder(
          builder: (ctx) => Scaffold(
            body: TextButton(
              onPressed: () => showExpenseReminderSheet(ctx, draft: 'x'),
              child: const Text('abrir'),
            ),
          ),
        ),
      ));
      await t.tap(find.text('abrir'));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('reminder-last-sent')), findsNothing);
    });
  });

  group('3. mensajes: clasificacion local', () {
    test('palabras clave por tema, sin acentos ni mayusculas', () {
      expect(classifyMessage('¿Quién recoge a Sofía? Es mi fin de semana'),
          contains(MessageTopic.custodia));
      expect(classifyMessage('Te hice la TRANSFERENCIA de la colegiatura'),
          containsAll([MessageTopic.gastos]));
      expect(classifyMessage('Tiene fiebre, llamé al pediatra'),
          contains(MessageTopic.salud));
      expect(classifyMessage('Mañana hay junta en la escuela'),
          contains(MessageTopic.escuela));
      expect(classifyMessage('Te envío el acta y el PDF del convenio'),
          contains(MessageTopic.documentos));
    });

    test('sin coincidencia = sin tema y nunca se oculta en Todos', () {
      expect(classifyMessage('Hola, gracias por avisar'), isEmpty);
      final msgs = [
        {'content': 'Hola, gracias por avisar'},
        {'content': 'Pago de la colegiatura'},
      ];
      expect(filterMessages(msgs), hasLength(2));
      expect(filterMessages(msgs, topic: MessageTopic.gastos), hasLength(1));
    });

    test('coincide por inicio de palabra, no por subcadena', () {
      expect(classifyMessage('compagnia'), isEmpty); // contiene "pago"? no
      expect(classifyMessage('apagado'), isNot(contains(MessageTopic.gastos)));
    });

    test('buscador filtra por texto y combina con tema', () {
      final msgs = [
        {'content': 'Pago de la colegiatura'},
        {'content': 'Pago del médico'},
        {'content': 'Hola'},
      ];
      expect(filterMessages(msgs, query: 'medico'), hasLength(1));
      expect(
        filterMessages(msgs, topic: MessageTopic.gastos, query: 'colegiatura'),
        hasLength(1),
      );
      expect(filterMessages(msgs, query: 'zzz'), isEmpty);
      expect(filterMessages(msgs, query: '   '), hasLength(3));
    });

    test('la lista original no se modifica (sin borrar ni archivar)', () {
      final msgs = [
        {'content': 'a'},
        {'content': 'pago'},
      ];
      filterMessages(msgs, topic: MessageTopic.gastos);
      expect(msgs, hasLength(2));
    });

    test('lista de palabras visible y completa', () {
      for (final t in MessageTopic.values) {
        expect(kMessageTopicKeywords[t], isNotEmpty);
      }
    });

    test('sello de fecha y hora siempre completo', () {
      expect(messageStamp(DateTime(2026, 12, 5, 9, 7)), '5 dic 2026, 09:07');
    });
  });

  group('3. barra de filtros del chat', () {
    testWidgets('cinco temas + Todos, reversible', (t) async {
      MessageTopic? topic;
      final c = TextEditingController();
      Widget build() => _wrap(MessageFilterBar(
        topic: topic,
        onTopic: (x) => topic = x,
        searchController: c,
        onQuery: (_) {},
      ));
      await t.pumpWidget(build());
      for (final l in [
        'Todos', 'Custodia', 'Gastos', 'Salud', 'Escuela', 'Documentos',
      ]) {
        expect(find.text(l), findsOneWidget);
      }
      await t.tap(find.text('Gastos'));
      expect(topic, MessageTopic.gastos);
      await t.pumpWidget(build());
      await t.tap(find.text('Gastos')); // tocar de nuevo quita el filtro
      expect(topic, isNull);
      await t.tap(find.text('Salud'));
      await t.pumpWidget(build());
      await t.tap(find.text('Todos'));
      expect(topic, isNull);
    });

    testWidgets('buscador notifica el texto', (t) async {
      var q = '';
      await t.pumpWidget(_wrap(MessageFilterBar(
        topic: null,
        onTopic: (_) {},
        searchController: TextEditingController(),
        onQuery: (v) => q = v,
      )));
      await t.enterText(find.byKey(const Key('message-search')), 'colegio');
      expect(q, 'colegio');
    });
  });
}
