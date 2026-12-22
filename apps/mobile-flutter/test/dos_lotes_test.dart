import 'package:coparenting_flutter/demo/demo_store.dart';
import 'package:coparenting_flutter/models/custody_calendar.dart';
import 'dart:io';

import 'package:coparenting_flutter/models/diary_timeline.dart';
import 'package:coparenting_flutter/screens/onboarding_screen.dart';
import 'package:coparenting_flutter/models/expediente_completeness.dart';
import 'package:coparenting_flutter/models/expense_timeline.dart';
import 'package:coparenting_flutter/models/home_week_strip.dart';
import 'package:coparenting_flutter/models/pinned_agreement.dart';
import 'package:coparenting_flutter/models/settings_search.dart';
import 'package:coparenting_flutter/models/settings_summary.dart';
import 'package:coparenting_flutter/models/subscription.dart';
import 'package:coparenting_flutter/services/notification_priming.dart';
import 'package:coparenting_flutter/theme/app_theme.dart';
import 'package:coparenting_flutter/widgets/app_empty_state.dart';
import 'package:coparenting_flutter/widgets/app_state_panel.dart';
import 'package:coparenting_flutter/widgets/custody_month_grid.dart';
import 'package:coparenting_flutter/widgets/empty_state_card.dart';
import 'package:coparenting_flutter/widgets/error_retry_card.dart';
import 'package:coparenting_flutter/widgets/expediente_completeness_card.dart';
import 'package:coparenting_flutter/widgets/expense_sheet_parts.dart';
import 'package:coparenting_flutter/widgets/home_week_strip.dart';
import 'package:coparenting_flutter/widgets/onboarding_path_cards.dart';
import 'package:coparenting_flutter/widgets/pinned_agreement_banner.dart';
import 'package:coparenting_flutter/widgets/plan_comparison_table.dart';
import 'package:coparenting_flutter/widgets/settings_summary_card.dart';
import 'package:coparenting_flutter/widgets/state_view.dart';
import 'package:coparenting_flutter/widgets/week_strip.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

Widget _wrap(Widget child, {ThemeData? theme}) => MaterialApp(
  theme: theme ?? AppTheme.lightTheme,
  home: Scaffold(body: SingleChildScrollView(child: child)),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = true;

  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('Lote 1 · Paywall: tabla comparativa', () {
    test('maximo 5 filas y la fila «1 plan para ambos» esta destacada', () {
      expect(kPlanComparisonRows.length, lessThanOrEqualTo(5));
      final f = kPlanComparisonRows.firstWhere((r) => r.key == 'familia');
      expect(f.highlight, isTrue);
      expect(f.label, '1 plan para ambos');
      expect(kPlanComparisonRows.where((r) => r.highlight).length, 1);
    });

    testWidgets('muestra planes, precios tal como llegan y palomitas', (
      t,
    ) async {
      await t.pumpWidget(
        _wrap(
          const PlanComparisonTable(
            essentialPrice: r'$69 MXN',
            plusPrice: r'$119 MXN',
            periodSuffix: '/ mes',
          ),
        ),
      );
      Finder rich(String s) => find.byWidgetPredicate(
        (w) => w is RichText && w.text.toPlainText() == s,
      );
      expect(rich('Gratis'), findsOneWidget);
      expect(rich('Esencial'), findsOneWidget);
      expect(rich('Plus IA'), findsOneWidget);
      expect(rich(r'$69 MXN / mes'), findsOneWidget);
      expect(rich(r'$119 MXN / mes'), findsOneWidget);
      // No colisiona con los titulos de las tarjetas de plan (Text).
      expect(find.text('Plus IA'), findsNothing);
      expect(find.byKey(const Key('plan-row-familia')), findsOneWidget);
      // Cada celda de icono tiene semantica propia (no solo color).
      expect(
        find.bySemanticsLabel(RegExp('incluido en Plus IA')),
        findsWidgets,
      );
    });
  });

  group('Lote 1 · Gastos: barra de division y miniatura', () {
    test('respeta la division real (70/30) y no asume 50/50', () {
      final e = {'amountMXN': 1000, 'splitPctA': 70};
      final s = expenseSplitFor(e, payerName: 'Tú', otherName: 'Diego')!;
      expect(s.payerPct, 70);
      expect(s.otherPct, 30);
      expect(s.payerAmount, 700.0);
      expect(s.otherAmount, 300.0);
      expect(s.payerAmount + s.otherAmount, 1000.0);
    });

    test('gasto privado no tiene reparto', () {
      expect(
        expenseSplitFor(
          {'amountMXN': 100, 'isPrivate': true},
          payerName: 'a',
          otherName: 'b',
        ),
        isNull,
      );
    });

    testWidgets('barra con nombres y montos a cada lado y proporcion real', (
      t,
    ) async {
      final split = expenseSplitFor(
        {'amountMXN': 1000, 'splitPctA': 70},
        payerName: 'Tú',
        otherName: 'Diego',
      )!;
      await t.pumpWidget(_wrap(ExpenseSplitBar(split: split)));
      expect(find.text('Tú · 70%'), findsOneWidget);
      expect(find.text('Diego · 30%'), findsOneWidget);
      expect(find.textContaining('700.00'), findsOneWidget);
      expect(find.textContaining('300.00'), findsOneWidget);
      final p = t.widget<Expanded>(
        find.ancestor(
          of: find.byKey(const Key('split-bar-payer')),
          matching: find.byType(Expanded),
        ),
      );
      final o = t.widget<Expanded>(
        find.ancestor(
          of: find.byKey(const Key('split-bar-other')),
          matching: find.byType(Expanded),
        ),
      );
      expect(p.flex, 70);
      expect(o.flex, 30);
    });

    testWidgets('con montos ocultos no se muestran cifras', (t) async {
      final split = expenseSplitFor(
        {'amountMXN': 1000, 'splitPctA': 50},
        payerName: 'Tú',
        otherName: 'Diego',
      )!;
      await t.pumpWidget(_wrap(ExpenseSplitBar(split: split, hidden: true)));
      expect(find.text('***'), findsNWidgets(2));
      expect(find.textContaining('500'), findsNothing);
    });

    testWidgets('miniatura: sin token de sesion no se dibuja nada', (t) async {
      SharedPreferences.setMockInitialValues({});
      await t.pumpWidget(
        _wrap(
          const ReceiptThumb(familyId: 'f', fileId: 'x', tokenOverride: ''),
        ),
      );
      expect(find.byType(Image), findsNothing);
    });

    testWidgets('miniatura: con token de sesion pide la imagen autenticada', (
      t,
    ) async {
      await t.pumpWidget(
        _wrap(
          const ReceiptThumb(
            familyId: 'f',
            fileId: 'x',
            tokenOverride: 'tok',
            size: 32,
          ),
        ),
      );
      final img = t.widget<Image>(find.byType(Image));
      final provider = img.image;
      expect(provider.runtimeType.toString(), contains('Resize'));
    });
  });

  group('Lote 1 · Estados vacios: sistema unico', () {
    testWidgets('mismo tamano de icono en las tres variantes y componentes', (
      t,
    ) async {
      await t.pumpWidget(
        _wrap(
          Column(
            children: [
              AppEmptyState(
                icon: Icons.add,
                title: 'Vacio',
                message: 'm',
                actionLabel: 'Crear',
                onAction: () {},
              ),
              const EmptyStateCard(
                icon: Icons.add,
                title: 'Tarjeta',
                description: 'd',
              ),
              AppStateView.noResults(message: 'x', onAction: () {}),
              ErrorRetryCard(onRetry: () {}),
            ],
          ),
        ),
      );
      final frames = t.widgetList<Container>(
        find.byKey(const Key('state-icon-frame')),
      );
      expect(frames.length, 4);
      for (final f in frames) {
        final size = t.getSize(find.byWidget(f));
        expect(
          size,
          const Size(AppStatePanel.iconFrame, AppStatePanel.iconFrame),
        );
      }
    });

    testWidgets('error ofrece Reintentar y sin resultados ofrece quitar', (
      t,
    ) async {
      var retried = 0;
      var cleared = 0;
      await t.pumpWidget(
        _wrap(
          Column(
            children: [
              ErrorRetryCard(onRetry: () => retried++),
              AppStateView.noResults(message: 'x', onAction: () => cleared++),
            ],
          ),
        ),
      );
      await t.tap(find.text('Reintentar'));
      await t.tap(find.text('Quitar filtros'));
      expect(retried, 1);
      expect(cleared, 1);
    });

    testWidgets('claro y oscuro sin excepciones', (t) async {
      for (final th in [AppTheme.lightTheme, AppTheme.darkTheme]) {
        await t.pumpWidget(
          _wrap(
            const EmptyStateCard(
              icon: Icons.add,
              title: 'T',
              description: 'D',
              actionLabel: 'Accion',
            ),
            theme: th,
          ),
        );
        expect(t.takeException(), isNull);
      }
    });
  });

  group('Lote 1 · Ajustes: resumen y buscador', () {
    test('resumen: familia, plan, hijos e invitacion pendiente', () {
      final s = buildSettingsSummary(
        familyName: null,
        subscription: Subscription(
          status: 'active',
          currentPeriodEndsAt: null,
          entitlements: const ['ai_access'],
          store: 'google_play',
          planId: 'plus_monthly',
        ),
        children: const [
          {'displayName': 'Emilia'},
          {'displayName': 'Leo'},
        ],
        members: const [
          {'userId': 'a'},
        ],
      );
      expect(s.familyName, 'Tu espacio familiar');
      expect(s.planLabel, 'Familiar Plus IA');
      expect(s.childrenLabel, '2 hijos: Emilia, Leo');
      expect(s.invitePending, isTrue);
    });

    test('sin invitacion pendiente con dos miembros; sin plan = gratuito', () {
      final s = buildSettingsSummary(
        familyName: 'Familia Ríos',
        subscription: null,
        children: const [],
        members: const [
          {'userId': 'a'},
          {'userId': 'b'},
        ],
      );
      expect(s.invitePending, isFalse);
      expect(s.planLabel, 'Plan gratuito');
      expect(s.childrenLabel, 'Sin hijos registrados');
    });

    testWidgets('tarjeta muestra invitacion pendiente solo si aplica', (
      t,
    ) async {
      const pending = SettingsSummary(
        familyName: 'F',
        planLabel: 'Plan gratuito',
        childNames: ['Emilia'],
        memberCount: 1,
        invitePending: true,
      );
      var invited = 0;
      await t.pumpWidget(
        _wrap(SettingsSummaryCard(summary: pending, onInvite: () => invited++)),
      );
      expect(find.byKey(const Key('settings-summary-invite')), findsOneWidget);
      await t.tap(find.text('Invitar'));
      expect(invited, 1);
      await t.pumpWidget(
        _wrap(
          const SettingsSummaryCard(
            summary: SettingsSummary(
              familyName: 'F',
              planLabel: 'Plan gratuito',
              childNames: [],
              memberCount: 2,
              invitePending: false,
            ),
          ),
        ),
      );
      expect(find.byKey(const Key('settings-summary-invite')), findsNothing);
    });

    test(
      'buscador encuentra escuela, medicamentos y documentos con destino real',
      () {
        SettingsSearchEntry one(String q) =>
            filterSettingsEntries(q, hasFamily: true).first;
        expect(one('maestra').destination, SettingsDestination.school);
        expect(one('receta').destination, SettingsDestination.medical);
        expect(
          one('acta nacimiento').destination,
          SettingsDestination.documents,
        );
        expect(one('CURP').destination, SettingsDestination.documents);
        // sin familia no aparecen
        expect(filterSettingsEntries('escuela', hasFamily: false), isEmpty);
        // los anteriores siguen siendo secciones de Ajustes
        expect(one('invitar').destination, SettingsDestination.anchor);
      },
    );
  });

  group('Lote 1 · Onboarding: dos caminos, demo con miniatura real', () {
    testWidgets('tarjeta principal y secundaria con acciones separadas', (
      t,
    ) async {
      var created = 0;
      var demo = 0;
      await t.pumpWidget(
        _wrap(
          OnboardingPathCards(
            onCreateFamily: () => created++,
            onTryDemo: () => demo++,
          ),
        ),
      );
      expect(find.text('Comienza gratis'), findsOneWidget);
      expect(find.text('Probar con mis nombres'), findsOneWidget);
      await t.tap(find.byKey(const Key('onboarding-create-family')));
      await t.tap(find.byKey(const Key('onboarding-demo-entry')));
      expect(created, 1);
      expect(demo, 1);
    });

    testWidgets('la miniatura usa los nombres reales del demo', (t) async {
      DemoStore.instance.meName = 'Lucía Pérez';
      DemoStore.instance.otherName = 'Marco Ruiz';
      DemoStore.instance.children = ['Sol'];
      addTearDown(() {
        DemoStore.instance.meName = DemoStore.defaultMe;
        DemoStore.instance.otherName = DemoStore.defaultOther;
        DemoStore.instance.children = List.of(DemoStore.defaultChildren);
      });
      await t.pumpWidget(_wrap(const DemoMiniPreview()));
      expect(find.text('Hola, Lucía'), findsOneWidget);
      expect(find.textContaining('Sol'), findsOneWidget);
      expect(find.textContaining('Marco'), findsOneWidget);
    });

    test('priming: una vez, nunca en demo ni si el sistema ya permite', () {
      bool f({
        PrimingState s = PrimingState.never,
        bool enabled = false,
        bool demo = false,
      }) => shouldShowNotificationPriming(
        state: s,
        systemEnabled: enabled,
        demo: demo,
      );
      expect(f(), isTrue);
      expect(f(s: PrimingState.later), isFalse);
      expect(f(s: PrimingState.accepted), isFalse);
      expect(f(enabled: true), isFalse);
      expect(f(demo: true), isFalse);
      expect(
        kNotificationPrimingBody,
        'Te avisamos solo de intercambios y gastos por confirmar.',
      );
    });

    testWidgets('hoja de priming tiene Activar y Ahora no', (t) async {
      bool? result;
      await t.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Builder(
            builder: (c) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  result = await showModalBottomSheet<bool>(
                    context: c,
                    builder: (_) => const NotificationPrimingSheet(),
                  );
                },
                child: const Text('abrir'),
              ),
            ),
          ),
        ),
      );
      await t.tap(find.text('abrir'));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('priming-body')), findsOneWidget);
      await t.tap(find.byKey(const Key('priming-later')));
      await t.pumpAndSettle();
      expect(result, isFalse);
    });

    testWidgets(
      'pantalla final del onboarding: dos caminos y sin permiso del sistema',
      (t) async {
        t.view.devicePixelRatio = 1;
        t.view.physicalSize = const Size(412, 915);
        addTearDown(t.view.reset);
        await t.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: const OnboardingScreen(),
          ),
        );
        await t.pumpAndSettle();
        await t.tap(find.text('Siguiente'));
        await t.pumpAndSettle();
        await t.tap(find.text('Siguiente'));
        await t.pumpAndSettle();
        expect(
          find.byKey(const Key('onboarding-create-family')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('onboarding-demo-entry')), findsOneWidget);
        expect(find.byKey(const Key('demo-mini-preview')), findsOneWidget);
        expect(find.text('Siguiente'), findsNothing);
        // El onboarding no pide el permiso del sistema (se pide tras el primer valor).
        final src = File(
          'lib/screens/onboarding_screen.dart',
        ).readAsStringSync();
        expect(src.contains('requestPermission'), isFalse);
        expect(src.contains('notificationService'), isFalse);
        final svc = File(
          'lib/services/notification_service.dart',
        ).readAsStringSync();
        final init = svc.substring(
          svc.indexOf('Future<void> init()'),
          svc.indexOf('Future<bool> notificationsEnabled'),
        );
        expect(init.contains('requestNotificationsPermission'), isFalse);
        expect(init.contains('requestPermission('), isFalse);
      },
    );

    test('el estado del priming se guarda localmente', () async {
      expect(await NotificationPriming.load(), PrimingState.never);
      await NotificationPriming.save(PrimingState.later);
      expect(await NotificationPriming.load(), PrimingState.later);
    });
  });

  group('Lote 2 · Inicio: franja de 7 dias', () {
    final now = DateTime(2026, 12, 22, 15, 0); // martes 15:00
    final arr = {
      'arrangement_type': 'alternating_weeks',
      'status': 'active',
      'config': {
        'parent_a_user_id': 'me',
        'parent_b_user_id': 'otro',
        'reference_date': '2026-12-21',
      },
    };

    test('7 dias desde hoy, hoy marcado y turno Tu/Otro del resolutor', () {
      final week = buildHomeWeek(
        resolver: CustodyResolver(arrangement: arr, myUserId: 'me'),
        now: now,
      );
      expect(week.length, 7);
      expect(week.first.isToday, isTrue);
      expect(week.where((d) => d.isToday).length, 1);
      expect(week.first.day, DateTime(2026, 12, 22));
      expect(week.every((d) => d.isMine != null), isTrue);
    });

    test(
      'cuenta humana: hoy con hora, hoy sin hora, mañana y mas adelante',
      () {
        final today = DateTime(2026, 12, 22);
        expect(
          handoffLabel(NextHandoff(today, '18:00'), now),
          'Intercambio hoy 18:00 · en 3 h',
        );
        expect(
          handoffLabel(NextHandoff(today, '15:40'), now),
          'Intercambio hoy 15:40 · en 40 min',
        );
        expect(
          handoffLabel(NextHandoff(today, '09:00'), now),
          'Intercambio hoy 09:00 · ya pasó',
        );
        expect(
          handoffLabel(NextHandoff(today, null), now),
          'Intercambio hoy · sin hora registrada',
        );
        expect(
          handoffLabel(NextHandoff(DateTime(2026, 12, 23), null), now),
          'Intercambio mañana · sin hora registrada',
        );
        expect(
          handoffLabel(NextHandoff(DateTime(2026, 12, 27), null), now),
          'Intercambio el dom 27 · en 5 días',
        );
      },
    );

    test('la hora viene solo de un evento de entrega con hora', () {
      final day = DateTime(2026, 12, 22);
      final events = [
        {
          'eventDate': '2026-12-22',
          'title': 'Entrega escuela',
          'time': '18:00',
        },
        {'eventDate': '2026-12-22', 'title': 'Dentista', 'time': '10:00'},
        {
          'eventDate': '2026-12-22',
          'title': 'Entrega cancelada',
          'time': '07:00',
          'cancelledAt': '2026-12-20T00:00:00Z',
        },
      ];
      expect(handoffTimeOn(events, day), '18:00');
      expect(handoffTimeOn(const [], day), isNull);
    });

    testWidgets('franja: hoy marcado, Tu/Otro y UNA accion', (t) async {
      final week = [
        for (var i = 0; i < 7; i++)
          HomeWeekDay(
            day: DateTime(2026, 12, 22 + i),
            isMine: i < 3,
            isToday: i == 0,
            isHandover: i == 3,
          ),
      ];
      var opened = 0;
      await t.pumpWidget(
        _wrap(
          HomeWeekStrip(
            days: week,
            next: NextHandoff(DateTime(2026, 12, 25), '18:00'),
            now: DateTime(2026, 12, 22, 15),
            onOpenCalendar: () => opened++,
          ),
        ),
      );
      expect(find.text('Hoy'), findsOneWidget);
      expect(find.text('Tú'), findsNWidgets(3));
      expect(find.text('Otro'), findsNWidgets(4));
      expect(find.byType(TextButton), findsOneWidget);
      expect(find.textContaining('Intercambio'), findsOneWidget);
      await t.tap(find.byKey(const Key('home-week-action')));
      expect(opened, 1);
    });
  });

  group('Lote 2 · Calendario: celda simplificada y leyenda', () {
    Widget grid({DayOwner Function(DateTime)? ownerOf}) => CustodyMonthGrid(
      month: DateTime(2026, 12, 1),
      today: DateTime(2026, 12, 22),
      selected: null,
      ownerOf: ownerOf ?? (d) => d.day.isEven ? DayOwner.me : DayOwner.other,
      isHoliday: (d) => d.day == 25,
      eventCount: (d) => d.day == 10 ? 2 : 0,
      hasCancelled: (d) => d.day == 11,
      isHandover: (d) => d.day == 12,
      onSelect: (_) {},
      otherLabel: 'Diego',
    );

    testWidgets('maximo 3 senales: fondo, punto de evento y anillo de hoy', (
      t,
    ) async {
      await t.pumpWidget(_wrap(grid()));
      // anillo solo hoy
      expect(find.byKey(const Key('cell-today-ring-22')), findsOneWidget);
      expect(find.byKey(const Key('cell-today-ring-21')), findsNothing);
      // punto solo con eventos
      expect(find.byKey(const Key('cell-dot-10')), findsOneWidget);
      expect(find.byKey(const Key('cell-dot-9')), findsNothing);
      // fondo de custodia: rayado para el otro progenitor
      expect(find.byKey(const Key('cell-bg-other-21')), findsOneWidget);
      expect(find.byKey(const Key('cell-bg-mine-22')), findsOneWidget);
      // festivo, entrega y cancelado ya NO se dibujan en la celda
      expect(find.byIcon(Icons.flag), findsNothing);
      expect(find.byType(Icon), findsNothing);
    });

    testWidgets('la semantica conserva festivo, entrega y cancelados', (
      t,
    ) async {
      final h = t.ensureSemantics();
      await t.pumpWidget(_wrap(grid()));
      expect(find.bySemanticsLabel(RegExp('25.*festivo')), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('12.*entrega')), findsOneWidget);
      expect(find.bySemanticsLabel(RegExp('11.*cancelados')), findsOneWidget);
      h.dispose();
    });

    testWidgets('leyenda: abierta la primera vez y luego colapsada', (t) async {
      SharedPreferences.setMockInitialValues({});
      await t.pumpWidget(
        _wrap(const CollapsibleCustodyLegend(otherLabel: 'Diego')),
      );
      await t.pumpAndSettle();
      expect(find.byKey(const Key('calendar-legend-items')), findsOneWidget);
      // segunda vez: ya vista -> cerrada
      await t.pumpWidget(const SizedBox());
      await t.pumpWidget(
        _wrap(const CollapsibleCustodyLegend(otherLabel: 'Diego')),
      );
      await t.pumpAndSettle();
      expect(find.byKey(const Key('calendar-legend-items')), findsNothing);
      await t.tap(find.byKey(const Key('calendar-legend-toggle')));
      await t.pumpAndSettle();
      expect(find.byKey(const Key('calendar-legend-items')), findsOneWidget);
      expect(find.text('Hoy'), findsOneWidget);
      expect(find.text('Evento'), findsOneWidget);
    });

    testWidgets('claro y oscuro sin excepciones', (t) async {
      for (final th in [AppTheme.lightTheme, AppTheme.darkTheme]) {
        await t.pumpWidget(_wrap(grid(), theme: th));
        expect(t.takeException(), isNull);
      }
    });

    testWidgets(
      'Semana: bloque por progenitor y hora de intercambio destacada',
      (t) async {
        final start = DateTime(2026, 12, 21);
        await t.pumpWidget(
          _wrap(
            WeekStrip(
              weekStart: start,
              today: DateTime(2026, 12, 22),
              selected: null,
              ownerOf: (d) => d.day < 24,
              hasEvents: (_) => false,
              onSelect: (_) {},
              mineColor: Colors.blue,
              otherColor: Colors.teal,
              otherLabel: 'Diego',
              isHandover: (d) => d.day == 24,
              handoverTime: (d) => d.day == 24 ? '18:00' : null,
            ),
          ),
        );
        expect(find.byKey(const Key('week-handover-time-24')), findsOneWidget);
        expect(find.text('18:00'), findsOneWidget);
        expect(find.text('Tú'), findsNWidgets(3));
      },
    );
  });

  group('Lote 2 · Chat: acuerdo fijado', () {
    final agreement = PinnedAgreement(
      messageId: 'm1',
      text: 'Los viernes recoge Diego a las 6 pm en la escuela.',
      messageAt: DateTime(2026, 12, 10, 9, 30),
      pinnedById: 'me',
      pinnedByName: 'Valeria',
      pinnedAt: DateTime(2026, 12, 11, 20, 5),
    );

    test('quien lo fijo: Tu o el nombre guardado', () {
      expect(agreement.pinnedByLabel('me'), 'Tú');
      expect(agreement.pinnedByLabel('otro'), 'Valeria');
    });

    test('persistencia local por familia y ciclo guardar/borrar', () async {
      expect(await PinnedAgreementStore.load('f1'), isNull);
      await PinnedAgreementStore.save('f1', agreement);
      final back = await PinnedAgreementStore.load('f1');
      expect(back?.messageId, 'm1');
      expect(back?.pinnedAt, agreement.pinnedAt);
      expect(await PinnedAgreementStore.load('f2'), isNull);
      await PinnedAgreementStore.clear('f1');
      expect(await PinnedAgreementStore.load('f1'), isNull);
    });

    test('snippet recorta sin partir palabras', () {
      final s = pinnedSnippet('palabra ' * 40, max: 50);
      expect(s.length, lessThanOrEqualTo(51));
      expect(s.endsWith('…'), isTrue);
      expect(pinnedSnippet('  corto  '), 'corto');
    });

    testWidgets('banner: fecha, quien, cuando, enlace y nota de marca local', (
      t,
    ) async {
      var viewed = 0;
      var unpinned = 0;
      await t.pumpWidget(
        _wrap(
          PinnedAgreementBanner(
            agreement: agreement,
            myUserId: 'me',
            onViewOriginal: () => viewed++,
            onUnpin: () => unpinned++,
          ),
        ),
      );
      expect(find.text('Acuerdo fijado'), findsOneWidget);
      expect(find.byKey(const Key('pinned-text')), findsOneWidget);
      final meta = t.widget<Text>(find.byKey(const Key('pinned-meta'))).data!;
      expect(meta, contains('Mensaje del 10/12/2026 09:30'));
      expect(meta, contains('Fijado por Tú el 11/12/2026 20:05'));
      expect(find.byKey(const Key('pinned-local-note')), findsOneWidget);
      await t.tap(find.byKey(const Key('pinned-view-original')));
      await t.tap(find.byKey(const Key('pinned-unpin')));
      expect(viewed, 1);
      expect(unpinned, 1);
    });
  });

  group('Lote 2 · Diario: linea de tiempo por mes y edad', () {
    test('edad en la fecha del recuerdo', () {
      final b = DateTime(2024, 3, 10);
      expect(ageAtLabel(b, DateTime(2026, 12, 22)), '2 años 9 meses');
      expect(ageAtLabel(b, DateTime(2025, 3, 10)), '1 año');
      expect(ageAtLabel(b, DateTime(2024, 11, 10)), '8 meses');
      expect(ageAtLabel(b, DateTime(2024, 3, 28)), '2 semanas');
      expect(ageAtLabel(b, DateTime(2024, 3, 10)), 'Recién nacido/a');
      expect(ageAtLabel(b, DateTime(2023, 1, 1)), isNull);
      expect(ageAtLabel(null, DateTime(2026, 1, 1)), isNull);
    });

    test('sin fecha de nacimiento no hay edad; un hijo la usa por defecto', () {
      final post = {
        'createdAt': '2026-12-20T12:00:00Z',
        'content': 'Primer diente',
      };
      expect(
        diaryAgeLabel(post, [
          {'displayName': 'Leo'},
        ]),
        isNull,
      );
      expect(
        diaryAgeLabel(post, [
          {'displayName': 'Leo', 'birthDate': '2024-12-20'},
        ]),
        '2 años',
      );
    });

    test('con varios hijos se usa la etiqueta; sin etiqueta no se adivina', () {
      final kids = [
        {'displayName': 'Emilia', 'birthDate': '2019-12-01'},
        {'displayName': 'Leo', 'birthDate': '2022-12-01'},
      ];
      final tagged = {
        'createdAt': '2026-12-20T12:00:00',
        'content': '[Hito|Leo] Aprendió a nadar',
      };
      expect(diaryAgeLabel(tagged, kids), 'Leo · 4 años');
      expect(
        diaryAgeLabel({
          'createdAt': '2026-12-20T12:00:00',
          'content': 'Hola',
        }, kids),
        isNull,
      );
    });

    test('encabezados por mes intercalados', () {
      final rows = diaryRowsByMonth([
        {'createdAt': '2026-12-20T12:00:00'},
        {'createdAt': '2026-12-02T12:00:00'},
        {'createdAt': '2026-11-30T12:00:00'},
      ]);
      expect(rows.map((r) => r.heading).whereType<String>(), [
        'Diciembre 2026',
        'Noviembre 2026',
      ]);
      expect(rows.length, 5);
    });
  });

  group('Lote 2 · Expediente: completitud', () {
    final kids = [
      {'id': 'c1', 'displayName': 'Emilia'},
      {'id': 'c2', 'displayName': 'Leo'},
    ];

    test('denominador explicito: 3 documentos esenciales', () {
      expect(kEssentialDocs.map((d) => d.type), [
        'acta_nacimiento',
        'seguro',
        'convenio',
      ]);
    });

    test('cuenta por hijo y el convenio vale para todos', () {
      final r = expedienteCompleteness(
        children: kids,
        documents: [
          {'doc_type': 'acta_nacimiento', 'child_name': 'Emilia'},
          {'doc_type': 'convenio', 'child_name': null},
          {'doc_type': 'pasaporte', 'child_name': 'Leo'},
        ],
      );
      expect(r[0].label, 'Documentos 2 de 3');
      expect(r[0].missing.map((d) => d.type), ['seguro']);
      expect(r[1].label, 'Documentos 1 de 3');
      expect(r[1].missing.map((d) => d.type), ['acta_nacimiento', 'seguro']);
    });

    test('documento sin hijo cuenta solo si hay un unico hijo', () {
      final docs = [
        {'doc_type': 'acta_nacimiento', 'child_name': null},
      ];
      expect(
        expedienteCompleteness(
          children: [kids.first],
          documents: docs,
        ).first.have,
        1,
      );
      expect(
        expedienteCompleteness(children: kids, documents: docs).first.have,
        0,
      );
    });

    testWidgets('lista tranquila de faltantes y accion Agregar', (t) async {
      final items = expedienteCompleteness(children: kids, documents: const []);
      ChildCompleteness? tappedChild;
      EssentialDoc? tappedDoc;
      await t.pumpWidget(
        _wrap(
          ExpedienteCompletenessCard(
            items: items,
            onAdd: (c, d) {
              tappedChild = c;
              tappedDoc = d;
            },
          ),
        ),
      );
      expect(find.text('Documentos 0 de 3'), findsNWidgets(2));
      expect(find.text('Falta: Póliza de seguro'), findsNWidgets(2));
      await t.tap(
        find.descendant(
          of: find.byKey(const Key('missing-c1-seguro')),
          matching: find.byType(TextButton),
        ),
      );
      expect(tappedChild?.childId, 'c1');
      expect(tappedDoc?.type, 'seguro');
    });

    testWidgets('completo muestra «Todo al día»', (t) async {
      final items = expedienteCompleteness(
        children: [kids.first],
        documents: [
          {'doc_type': 'acta_nacimiento', 'child_name': 'Emilia'},
          {'doc_type': 'seguro', 'child_name': 'Emilia'},
          {'doc_type': 'convenio'},
        ],
      );
      await t.pumpWidget(
        _wrap(ExpedienteCompletenessCard(items: items, onAdd: (_, _) {})),
      );
      expect(find.text('Documentos 3 de 3'), findsOneWidget);
      expect(find.text('Todo al día'), findsOneWidget);
    });
  });

  group('Lote 2 · Gastos: linea de tiempo del gasto', () {
    test('registrado -> aprobado -> pagado con fecha y quien', () {
      final steps = expenseTimeline(
        {
          'createdAt': '2026-12-01T10:00:00',
          'paidByUserId': 'me',
          'approvalStatus': 'approved',
          'reviewedByUserId': 'otro',
          'reviewedAt': '2026-12-02T09:00:00',
          'status': 'settled',
          'settledAt': '2026-12-05T18:30:00',
          'settledByUserId': 'otro',
        },
        myUserId: 'me',
        otherName: 'Diego',
      );
      expect(steps.map((s) => s.label), ['Registrado', 'Aprobado', 'Pagado']);
      expect(steps[0].actor, 'Tú');
      expect(steps[1].actor, 'Diego');
      expect(steps[1].date, DateTime(2026, 12, 2, 9));
      expect(steps[2].actor, 'Diego');
      expect(steps.every((s) => s.done), isTrue);
    });

    test(
      '«visto» no existe: no se inventa; la revision sin fecha queda sin fecha',
      () {
        final steps = expenseTimeline(
          {
            'createdAt': '2026-12-01T10:00:00',
            'paidByUserId': 'otro',
            'approvalStatus': 'approved',
            'reviewedByUserId': 'me',
            'status': 'pending',
          },
          myUserId: 'me',
          otherName: 'Diego',
        );
        expect(steps.map((s) => s.label), [
          'Registrado',
          'Aprobado',
          'Pago pendiente',
        ]);
        expect(
          steps.any((s) => s.label.toLowerCase().contains('visto')),
          isFalse,
        );
        expect(steps[1].date, isNull);
        expect(steps.last.done, isFalse);
      },
    );

    test('rechazado muestra el motivo y no ofrece pago pendiente', () {
      final steps = expenseTimeline(
        {
          'createdAt': '2026-12-01T10:00:00',
          'paidByUserId': 'me',
          'approvalStatus': 'rejected',
          'rejectReason': 'Falta comprobante',
          'reviewedByUserId': 'otro',
          'status': 'pending',
        },
        myUserId: 'me',
        otherName: 'Diego',
      );
      expect(steps.map((s) => s.label), ['Registrado', 'Rechazado']);
      expect(steps.last.note, 'Falta comprobante');
    });

    testWidgets('vista muestra hito, quien y fecha', (t) async {
      final steps = expenseTimeline(
        {
          'createdAt': '2026-12-01T10:00:00',
          'paidByUserId': 'me',
          'status': 'pending',
        },
        myUserId: 'me',
        otherName: 'Diego',
      );
      await t.pumpWidget(_wrap(ExpenseTimelineView(steps: steps)));
      expect(find.text('Registrado · Tú · 01/12/2026'), findsOneWidget);
      expect(find.text('Pago pendiente'), findsOneWidget);
    });
  });
}
