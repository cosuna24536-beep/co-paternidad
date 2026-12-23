import 'dart:io';
import 'dart:math' as math;

import 'package:coparenting_flutter/models/expense_logic.dart';
import 'package:coparenting_flutter/models/form_hints.dart';
import 'package:coparenting_flutter/models/home_summary.dart';
import 'package:coparenting_flutter/models/settings_summary.dart';
import 'package:coparenting_flutter/screens/profile_screen.dart';
import 'package:coparenting_flutter/services/theme_service.dart';
import 'package:coparenting_flutter/theme/app_theme.dart';
import 'package:coparenting_flutter/widgets/app_motion.dart';
import 'package:coparenting_flutter/widgets/biff_composer.dart';
import 'package:coparenting_flutter/widgets/disabled_reason.dart';
import 'package:coparenting_flutter/widgets/home_attention_section.dart';
import 'package:coparenting_flutter/widgets/settings_summary_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _wrap(Widget child, {bool reduce = false}) => MaterialApp(
  theme: AppTheme.lightTheme,
  builder: (c, w) => MediaQuery(
    data: MediaQuery.of(c).copyWith(disableAnimations: reduce),
    child: w!,
  ),
  home: Scaffold(body: SingleChildScrollView(child: child)),
);

double _lum(Color c) {
  double ch(double v) =>
      v <= 0.03928 ? v / 12.92 : math.pow((v + 0.055) / 1.055, 2.4).toDouble();
  return 0.2126 * ch(c.r) + 0.7152 * ch(c.g) + 0.0722 * ch(c.b);
}

double _contrast(Color a, Color b) {
  final la = _lum(a), lb = _lum(b);
  final hi = la > lb ? la : lb;
  final lo = la > lb ? lb : la;
  return (hi + 0.05) / (lo + 0.05);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  group('1. Boton deshabilitado explicado', () {
    test('gasto: motivo por paso y null al completarse', () {
      expect(
        expenseStepHint(step: 0, title: ' ', amount: '', childId: null),
        'Escribe el título para continuar',
      );
      expect(
        expenseStepHint(step: 0, title: 'Uniforme', amount: '', childId: null),
        isNull,
      );
      expect(
        expenseStepHint(step: 1, title: 'x', amount: '', childId: null),
        'Completa el monto para continuar',
      );
      expect(
        expenseStepHint(step: 1, title: 'x', amount: '0', childId: null),
        'Completa el monto para continuar',
      );
      expect(
        expenseStepHint(step: 1, title: 'x', amount: '350,5', childId: null),
        isNull,
      );
      expect(
        expenseStepHint(step: 2, title: 'x', amount: '5', childId: null),
        'Elige un hijo/a para continuar',
      );
      expect(
        expenseStepHint(step: 2, title: 'x', amount: '5', childId: 'c1'),
        isNull,
      );
    });

    test('mensaje y evento', () {
      expect(messageSendHint('  '), 'Escribe un mensaje para enviar');
      expect(messageSendHint('Hola'), isNull);
      expect(eventSaveHint(title: ''), isNotNull);
      expect(eventSaveHint(title: 'Pediatra'), isNull);
    });

    test('registro: solo falta de datos, nunca revela si la cuenta existe', () {
      expect(
        registerStepHint(step: 0, email: '', name: '', password: ''),
        'Escribe tu correo para continuar',
      );
      expect(
        registerStepHint(step: 1, email: 'a@b.co', name: '', password: ''),
        'Escribe tu nombre para registrarte',
      );
      expect(
        registerStepHint(step: 1, email: 'a@b.co', name: 'Ana', password: ''),
        'Crea una contraseña para registrarte',
      );
      expect(
        registerStepHint(step: 1, email: 'a@b.co', name: 'Ana', password: 'x'),
        isNull,
      );
      for (final h in [
        registerStepHint(step: 0, email: '', name: '', password: ''),
        registerStepHint(step: 1, email: 'a', name: '', password: ''),
      ]) {
        expect(h!.toLowerCase(), isNot(contains('existe')));
        expect(h.toLowerCase(), isNot(contains('registrad')));
      }
    });

    testWidgets('DisabledReason: aparece, se anuncia y desaparece', (t) async {
      await t.pumpWidget(_wrap(const DisabledReason(reason: 'Falta algo')));
      final node = t.getSemantics(find.text('Falta algo'));
      expect(node.flagsCollection.isLiveRegion, isTrue);
      await t.pumpWidget(_wrap(const DisabledReason(reason: null)));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('disabled-reason')), findsNothing);
    });

    testWidgets('chat: enviar deshabilitado y explicado hasta escribir', (
      t,
    ) async {
      final c = TextEditingController();
      await t.pumpWidget(
        _wrap(BiffComposer(controller: c, isSending: false, onSend: () async {})),
      );
      IconButton send() => t.widget<IconButton>(
        find.byWidgetPredicate(
          (w) => w is IconButton && w.tooltip == 'Enviar',
        ),
      );
      expect(send().onPressed, isNull);
      expect(find.text('Escribe un mensaje para enviar'), findsOneWidget);
      c.text = 'Hola';
      await t.pump();
      await t.pumpAndSettle();
      expect(send().onPressed, isNotNull);
      expect(find.text('Escribe un mensaje para enviar'), findsNothing);
    });
  });

  group('2. Ajustes y Perfil con valores', () {
    test('resumen incluye reparto, tema y recordatorios solo si existen', () {
      final s = buildSettingsSummary(
        familyName: 'F',
        subscription: null,
        children: const [],
        members: const [],
        splitPctA: 60,
        darkTheme: true,
        custodyReminder: false,
      );
      expect(s.splitLabel, '60/40');
      expect(s.themeLabel, 'Oscuro');
      expect(s.remindersLabel, 'Desactivados');
      final none = buildSettingsSummary(
        familyName: 'F',
        subscription: null,
        children: const [],
        members: const [],
      );
      expect(none.splitLabel, isNull);
      expect(none.themeLabel, isNull);
      expect(none.remindersLabel, isNull);
      expect(splitPctLabel(99), '100/0');
    });

    testWidgets('la tarjeta muestra los valores sin entrar a la fila', (
      t,
    ) async {
      await t.pumpWidget(
        _wrap(
          const SettingsSummaryCard(
            summary: SettingsSummary(
              familyName: 'F',
              planLabel: 'Plan gratuito',
              childNames: ['Emilia'],
              memberCount: 1,
              invitePending: true,
              splitLabel: '50/50',
              themeLabel: 'Claro',
              remindersLabel: 'Activados',
            ),
          ),
        ),
      );
      expect(find.textContaining('Reparto de gastos'), findsOneWidget);
      expect(find.textContaining('50/50'), findsOneWidget);
      expect(find.textContaining('Tema'), findsOneWidget);
      expect(find.textContaining('Recordatorios de custodia'), findsOneWidget);
      expect(find.textContaining('Plan gratuito'), findsOneWidget);
      expect(find.textContaining('Emilia'), findsOneWidget);
      expect(find.byKey(const Key('settings-summary-invite')), findsOneWidget);
    });

    testWidgets('Perfil: valor de tema, filas sin flecha falsa y zona delicada', (
      t,
    ) async {
      SharedPreferences.setMockInitialValues({});
      await themeService.setThemeMode(ThemeMode.light);
      t.view.devicePixelRatio = 1;
      t.view.physicalSize = const Size(360, 800);
      addTearDown(t.view.reset);
      await t.pumpWidget(
        MaterialApp(theme: AppTheme.lightTheme, home: const ProfileScreen()),
      );
      await t.pumpAndSettle();
      expect(find.byKey(const Key('profile-theme-value')), findsOneWidget);
      expect(find.text('Actual: Claro'), findsOneWidget);
      final scroll = find.byType(Scrollable).first;
      await t.scrollUntilVisible(
        find.byKey(const Key('profile-danger-zone')),
        250,
        scrollable: scroll,
      );
      // Eliminar cuenta vive en su propia tarjeta y sin chevron.
      final zone = find.byKey(const Key('profile-danger-zone'));
      expect(
        find.descendant(of: zone, matching: find.text('Eliminar cuenta')),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: zone,
          matching: find.byIcon(Icons.chevron_right),
        ),
        findsNothing,
      );
      // Cerrar sesion (abre un dialogo) ya no lleva flecha de pantalla.
      final logoutTile = find.ancestor(
        of: find.text('Cerrar sesión'),
        matching: find.byType(ListTile),
      );
      expect(
        t.widget<ListTile>(logoutTile).trailing,
        isNull,
        reason: 'abre un dialogo, no otra pantalla',
      );
    });

    test('rojo destructivo cumple AA sobre la superficie', () {
      expect(
        _contrast(AppTheme.alertCoralTextLight, AppTheme.surfaceLight),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrast(AppTheme.secondaryDark, AppTheme.surfaceDark),
        greaterThanOrEqualTo(4.5),
      );
      // El rojo anterior del boton de confirmacion NO cumplia con texto blanco.
      expect(_contrast(AppTheme.errorColor, Colors.white), lessThan(4.5));
      expect(
        _contrast(AppTheme.alertCoralTextLight, Colors.white),
        greaterThanOrEqualTo(4.5),
      );
    });
  });

  group('3. Iconos con tooltip/semantica', () {
    test('ningun IconButton ni FAB de lib/ queda sin tooltip', () {
      final missing = <String>[];
      for (final f in Directory('lib').listSync(recursive: true)) {
        if (f is! File || !f.path.endsWith('.dart')) continue;
        final s = f.readAsStringSync();
        for (final m in RegExp(
          r'(IconButton(?:\.\w+)?|FloatingActionButton)\(',
        ).allMatches(s)) {
          var i = m.end, d = 1;
          while (d > 0 && i < s.length) {
            final c = s[i];
            if (c == '(') d++;
            if (c == ')') d--;
            i++;
          }
          final block = s.substring(m.start, i);
          if (block.contains('FloatingActionButton') &&
              block.contains('.extended')) {
            continue;
          }
          if (!block.contains('tooltip')) {
            final line = '\n'.allMatches(s.substring(0, m.start)).length + 1;
            missing.add('${f.path}:$line');
          }
        }
      }
      expect(missing, isEmpty, reason: missing.join(', '));
    });
  });

  group('4. Salida mas rapida que la entrada', () {
    test('constantes: salida < entrada', () {
      expect(AppMotion.popOut < AppMotion.popIn, isTrue);
    });

    testWidgets('AnimatedPresence: sale en popOut sin saltos y respeta reduce', (
      t,
    ) async {
      Widget host(bool show, {bool reduce = false}) => _wrap(
        AnimatedPresence(
          child: show
              ? const SizedBox(
                  key: ValueKey('b'),
                  height: 80,
                  child: Text('Banner'),
                )
              : null,
        ),
        reduce: reduce,
      );
      await t.pumpWidget(host(true));
      // Entrada: a los 150 ms aun no termina.
      await t.pump();
      await t.pump(const Duration(milliseconds: 150));
      expect(find.text('Banner'), findsOneWidget);
      await t.pumpAndSettle();
      await t.pumpWidget(host(false));
      await t.pump();
      // Salida: a los 160 ms (> popOut) ya no esta.
      await t.pump(const Duration(milliseconds: 160));
      expect(find.text('Banner'), findsNothing);

      // Reducir movimiento: cambio inmediato.
      await t.pumpWidget(host(true, reduce: true));
      await t.pump();
      expect(find.text('Banner'), findsOneWidget);
      await t.pumpWidget(host(false, reduce: true));
      await t.pump();
      expect(find.text('Banner'), findsNothing);
      expect(t.takeException(), isNull);
    });

    test('toda hoja inferior declara estilo de animacion consistente', () {
      final missing = <String>[];
      for (final f in Directory('lib').listSync(recursive: true)) {
        if (f is! File || !f.path.endsWith('.dart')) continue;
        final s = f.readAsStringSync();
        for (final m in RegExp(
          r'showModalBottomSheet(?:<[^(]*?>)?\(',
        ).allMatches(s)) {
          var i = m.end, d = 1;
          while (d > 0 && i < s.length) {
            if (s[i] == '(') d++;
            if (s[i] == ')') d--;
            i++;
          }
          if (!s.substring(m.start, i).contains('sheetAnimationStyle')) {
            missing.add(f.path);
          }
        }
      }
      expect(missing, isEmpty, reason: missing.join(', '));
    });
  });

  group('5. Etiquetas persistentes', () {
    test('el tema global fija la etiqueta flotante en claro y oscuro', () {
      expect(
        AppTheme.lightTheme.inputDecorationTheme.floatingLabelBehavior,
        FloatingLabelBehavior.always,
      );
      expect(
        AppTheme.darkTheme.inputDecorationTheme.floatingLabelBehavior,
        FloatingLabelBehavior.always,
      );
    });

    testWidgets('la etiqueta sigue visible al escribir y en reposo', (t) async {
      final c = TextEditingController();
      await t.pumpWidget(
        _wrap(
          TextField(
            controller: c,
            decoration: const InputDecoration(labelText: 'Título del gasto'),
          ),
        ),
      );
      expect(find.text('Título del gasto'), findsOneWidget);
      final dec = t.widget<InputDecorator>(find.byType(InputDecorator));
      expect(dec.decoration.labelText, 'Título del gasto');
      await t.enterText(find.byType(TextField), 'Uniforme');
      await t.pump();
      expect(find.text('Título del gasto'), findsOneWidget);
    });
  });

  group('6. Avisos de Inicio por urgencia real', () {
    final now = DateTime(2026, 12, 23, 10);

    List<HomeAttentionItem> build({
      Map<String, dynamic>? arrangement,
      List<dynamic> swaps = const [],
      List<dynamic> expenses = const [],
      ({int count, String? senderName})? unread,
    }) {
      final alerts = deriveAlerts(
        expenses: expenses,
        swaps: swaps,
        myUserId: 'me',
        now: now,
      );
      return buildAttentionItems(
        arrangement: arrangement,
        swaps: swaps,
        expenses: expenses,
        alerts: alerts,
        unread: unread,
        myUserId: 'me',
        nameOf: (_) => 'Carlos',
        now: now,
        otherParentName: 'Carlos',
      );
    }

    final expenses = [
      {
        'id': 'e1',
        'description': 'Colegiatura',
        'amountMXN': '1500',
        'status': 'pending',
        'approvalStatus': 'open',
        'paidByUserId': 'other',
        'dueDate': '2026-12-10',
        'evidenceFileId': 'f',
        'createdAt': '2026-12-20T10:00:00Z',
      },
      {
        'id': 'e2',
        'description': 'Útiles',
        'amountMXN': '300',
        'status': 'pending',
        'approvalStatus': 'open',
        'paidByUserId': 'other',
        'evidenceFileId': 'f',
        'createdAt': '2026-12-22T10:00:00Z',
      },
    ];
    final swaps = [
      {
        'id': 's1',
        'status': 'accepted',
        'original_date': '2026-12-24',
        'proposed_date': '2026-12-24',
      },
      {
        'id': 's2',
        'status': 'pending',
        'requester_id': 'other',
        'proposed_date': '2026-12-30',
      },
    ];

    test('orden: intercambio proximo, gasto vencido, acuerdo, resto, info', () {
      final items = build(
        arrangement: {'status': 'pending', 'proposed_by_user_id': 'other'},
        swaps: swaps,
        expenses: expenses,
        unread: (count: 3, senderName: 'Carlos'),
      );
      expect(items.map((i) => i.kind).toList(), [
        HomeAttentionKind.swapTomorrow,
        HomeAttentionKind.expensePastDue,
        HomeAttentionKind.custodyProposal,
        HomeAttentionKind.custodySwap,
        HomeAttentionKind.expenseToApprove,
        HomeAttentionKind.unreadMessages,
      ]);
    });

    test('cada aviso importante: que paso, cuando y una sola accion', () {
      final items = build(
        arrangement: {'status': 'pending', 'proposed_by_user_id': 'other'},
        swaps: swaps,
        expenses: expenses,
      );
      final past = items.firstWhere(
        (i) => i.kind == HomeAttentionKind.expensePastDue,
      );
      expect(past.badgeLabel, 'Gasto vencido');
      expect(past.title, 'Colegiatura');
      expect(past.whenLabel, 'Venció el 10/12');
      expect(past.actionLabel, isNotEmpty);
      final tomorrow = items.firstWhere(
        (i) => i.kind == HomeAttentionKind.swapTomorrow,
      );
      expect(tomorrow.whenLabel, 'Mañana');
      // Un gasto vencido no se duplica como "por revisar".
      expect(
        items.where((i) => i.id.contains('e1')).length,
        1,
        reason: 'dedupe por gasto',
      );
    });

    test('no inventa fechas: propuesta sin fecha no lleva "cuando"', () {
      final items = build(arrangement: {'status': 'pending'});
      final p = items.single;
      expect(p.kind, HomeAttentionKind.custodyProposal);
      expect(p.whenLabel, isNull);
    });

    test('sin gasto vencido ni intercambio no se fabrican avisos', () {
      final items = build(arrangement: {'status': 'active'});
      expect(items, isEmpty);
    });

    testWidgets('la tarjeta muestra el cuando y el banner de acuerdo va en su orden', (
      t,
    ) async {
      final items = build(
        arrangement: {'status': 'pending', 'proposed_by_user_id': 'other'},
        expenses: expenses,
      );
      await t.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              child: HomeAttentionSection(
                items: items,
                initialLimit: 5,
                pendingArrangementBanner: const SizedBox(
                  key: Key('banner-acuerdo'),
                  height: 40,
                ),
                onItemAction: (_) {},
              ),
            ),
          ),
        ),
      );
      expect(find.text('Venció el 10/12'), findsOneWidget);
      final pastY = t.getTopLeft(find.text('Gasto vencido')).dy;
      final bannerY = t.getTopLeft(find.byKey(const Key('banner-acuerdo'))).dy;
      final reviewY = t.getTopLeft(find.text('Gasto por revisar')).dy;
      expect(pastY < bannerY, isTrue, reason: 'vencido antes que acuerdo');
      expect(bannerY < reviewY, isTrue, reason: 'acuerdo antes que resto');
      // Un solo banner (no duplicado arriba).
      expect(find.byKey(const Key('banner-acuerdo')), findsOneWidget);
    });
  });

  group('8. Avisos: solo paywall queda con SnackBar directo', () {
    test('showSnackBar directo solo en paywall_screen y app_notice', () {
      final offenders = <String>{};
      for (final f in Directory('lib').listSync(recursive: true)) {
        if (f is! File || !f.path.endsWith('.dart')) continue;
        final p = f.path.replaceAll('\\', '/');
        if (p.endsWith('widgets/app_notice.dart') ||
            p.endsWith('screens/paywall_screen.dart')) {
          continue;
        }
        if (f.readAsStringSync().contains('.showSnackBar(')) offenders.add(p);
      }
      expect(offenders, isEmpty, reason: offenders.join(', '));
    });
  });
}
