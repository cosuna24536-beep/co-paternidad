import 'dart:io';

import 'package:coparenting_flutter/models/custody_calendar.dart';
import 'package:coparenting_flutter/models/home_summary.dart';
import 'package:coparenting_flutter/screens/paywall_screen.dart';
import 'package:coparenting_flutter/theme/app_theme.dart';
import 'package:coparenting_flutter/widgets/app_empty_state.dart';
import 'package:coparenting_flutter/widgets/app_illustration.dart';
import 'package:coparenting_flutter/widgets/custody_month_grid.dart';
import 'package:coparenting_flutter/widgets/empty_state_card.dart';
import 'package:coparenting_flutter/widgets/home_cards.dart';
import 'package:coparenting_flutter/widgets/week_strip.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  testWidgets('HomePriorityCard y HomeBalanceCard con mini-semana y barra en claro/oscuro a 1.3', (
    t,
  ) async {
    await t.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => t.binding.setSurfaceSize(null));

    final now = DateTime(2026, 12, 2, 10);
    final run = CustodyRun(
      holderId: 'u_other',
      since: DateTime(2026, 11, 26),
      handoffDay: DateTime(2026, 12, 3),
      nextHolderId: 'u_me',
    );
    final monday = DateTime(2026, 11, 30);
    final weekDays = [
      for (var i = 0; i < 7; i++)
        (
          day: monday.add(Duration(days: i)),
          isMine: i >= 3,
          isHandover: i == 3,
        ),
    ];

    for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
      await t.pumpWidget(
        MaterialApp(
          theme: theme,
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
            child: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    HomePriorityCard(
                      run: run,
                      nameOf: (id) => id == 'u_me' ? 'Tú' : 'Google',
                      myUserId: 'u_me',
                      childrenLabel: 'Custodia de Mateo y Sofía',
                      arrangementLabel: 'Semana con cada uno',
                      flexibleOrNoTurn: false,
                      now: now,
                      weekStripDays: weekDays,
                      childNames: const ['Mateo', 'Sofía'],
                      otherInitial: 'Google',
                      onTap: () {},
                    ),
                    AppSpacing.v12,
                    HomeBalanceCard(
                      theyOwe: 1275,
                      iOwe: 0,
                      pendingCount: 3,
                      otherParentName: 'Google',
                      onOpenExpenses: () {},
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await t.pump();
      expect(find.text('Mañana'), findsOneWidget);
      expect(find.text('T'), findsWidgets);
      expect(find.text('G'), findsWidgets);
      expect(find.text('Google te debe'), findsOneWidget);
      expect(t.takeException(), isNull);
    }
  });

  testWidgets('Calendario Mes, WeekStrip y OvernightSummaryCard sin overflow a 1.3', (
    t,
  ) async {
    await t.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => t.binding.setSurfaceSize(null));

    final arr = {
      'status': 'active',
      'arrangement_type': 'alternating_weeks',
      'config': {
        'parent_a_user_id': 'A',
        'parent_b_user_id': 'B',
        'reference_date': '2026-11-30',
      },
    };
    final r = CustodyResolver(arrangement: arr, myUserId: 'A');
    final today = DateTime(2026, 12, 2);

    for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
      await t.pumpWidget(
        MaterialApp(
          theme: theme,
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
            child: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                    CustodyMonthGrid(
                      month: DateTime(2026, 12),
                      today: today,
                      selected: today,
                      ownerOf: r.ownerOn,
                      isHoliday: (_) => false,
                      eventCount: (d) => d.day == 2 ? 2 : 0,
                      hasCancelled: (_) => false,
                      isHandover: (d) => d.weekday == 1,
                      otherLabel: 'Google',
                      onSelect: (_) {},
                    ),
                    AppSpacing.v8,
                    const CustodyLegend(
                      otherLabel: 'Google',
                      showHandoverLegend: true,
                    ),
                    AppSpacing.v12,
                    const OvernightSummaryCard(
                      summary: OvernightSummary(16, 15, 0),
                      otherLabel: 'Google',
                    ),
                    AppSpacing.v12,
                    WeekStrip(
                      weekStart: DateTime(2026, 11, 30),
                      today: today,
                      selected: today,
                      ownerOf: (d) => r.ownerOn(d) == DayOwner.me,
                      hasEvents: (d) => d.day == 2,
                      isHandover: (d) => d.weekday == 1,
                      otherLabel: 'Google',
                      onSelect: (_) {},
                      mineColor: theme.colorScheme.primary,
                      otherColor: theme.colorScheme.secondary,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await t.pump();
      expect(find.text('Entrega'), findsOneWidget);
      expect(find.text('16 (52%)'), findsOneWidget);
      expect(find.text('15 (48%)'), findsOneWidget);
      expect(t.takeException(), isNull);
    }
  });

  testWidgets('PaywallScreen refinado conserva precios y chips en claro/oscuro a 1.3', (
    t,
  ) async {
    await t.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => t.binding.setSurfaceSize(null));

    for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
      await t.pumpWidget(
        MaterialApp(
          theme: theme,
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
            child: const PaywallScreen(),
          ),
        ),
      );
      await t.pump();
      expect(find.text('Cancela en Google Play'), findsOneWidget);
      expect(find.text('1 plan para ambos padres'), findsNothing);
      expect(find.text('\$119 MXN'), findsOneWidget);
      expect(find.text('\$69 MXN'), findsOneWidget);
      expect(t.takeException(), isNull);
    }
  });

  testWidgets('AppEmptyState y EmptyStateCard con marco ilustrado en claro/oscuro', (
    t,
  ) async {
    for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
      await t.pumpWidget(
        MaterialApp(
          theme: theme,
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  AppEmptyState(
                    icon: PhosphorIconsRegular.chatCircle,
                    illustration: AppIllustrations.messages,
                    title: 'Aquí empieza su conversación',
                    message: 'Envía el primer mensaje con calma.',
                    actionLabel: 'Escribir primer mensaje',
                    onAction: () {},
                  ),
                  EmptyStateCard(
                    icon: PhosphorIconsRegular.calendar,
                    illustration: AppIllustrations.calendar,
                    title: 'Sin actividades',
                    description: 'Puedes agregar un evento.',
                    actionLabel: 'Programar',
                    onActionPressed: () {},
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await t.pump();
      expect(t.takeException(), isNull);
    }
  });

  test('archivos editados en Fase 4 mantienen 0 Icons.*', () {
    const files = [
      'lib/widgets/home_cards.dart',
      'lib/widgets/custody_month_grid.dart',
      'lib/widgets/week_strip.dart',
      'lib/widgets/app_empty_state.dart',
      'lib/widgets/empty_state_card.dart',
      'lib/screens/dashboard_screen.dart',
      'lib/screens/calendar_screen.dart',
      'lib/screens/expenses_screen.dart',
      'lib/screens/messages_screen.dart',
      'lib/screens/p2p_chat_screen.dart',
      'lib/screens/paywall_screen.dart',
      'lib/screens/medical_record_screen.dart',
      'lib/screens/diary_screen.dart',
    ];
    final iconsRegex = RegExp(r'\bIcons\.[a-zA-Z0-9_]+');
    for (final path in files) {
      final content = File(path).readAsStringSync();
      expect(iconsRegex.hasMatch(content), isFalse, reason: path);
    }
  });
}
