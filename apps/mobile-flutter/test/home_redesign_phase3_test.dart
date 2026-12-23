import 'dart:io';

import 'package:coparenting_flutter/models/expense_logic.dart';
import 'package:coparenting_flutter/models/home_summary.dart';
import 'package:coparenting_flutter/theme/app_theme.dart';
import 'package:coparenting_flutter/widgets/family_avatar.dart';
import 'package:coparenting_flutter/widgets/home_attention_section.dart';
import 'package:coparenting_flutter/widgets/home_cards.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  const members = [
    {'userId': 'u_me', 'displayName': 'Ana López'},
    {'userId': 'u_other', 'displayName': 'Carlos Ruiz'},
  ];

  test('resolveParentName y otherParentFirstName devuelven Tú y Carlos', () {
    expect(
      resolveParentName(
        userId: 'u_me',
        myUserId: 'u_me',
        members: members,
      ),
      'Tú',
    );
    expect(
      resolveParentName(
        userId: 'u_other',
        myUserId: 'u_me',
        members: members,
      ),
      'Carlos',
    );
    expect(
      resolveParentName(
        userId: 'desconocido',
        myUserId: 'u_me',
        members: members,
      ),
      'Otro progenitor',
    );
    expect(
      otherParentFirstName(myUserId: 'u_me', members: members),
      'Carlos',
    );
    expect(
      otherParentFirstName(
        myUserId: 'u_me',
        members: [members.first],
      ),
      isNull,
    );
  });

  test('extractChildAllergies ordena grave -> moderada -> leve y maneja vacío', () {
    expect(extractChildAllergies(null), isEmpty);
    expect(extractChildAllergies({'allergies': []}), isEmpty);

    final list = extractChildAllergies({
      'allergies': [
        {'name': 'Polen', 'severity': 'leve'},
        {'name': 'Cacahuate', 'severity': 'grave', 'notes': 'EpiPen'},
        {'name': 'Lácteos', 'severity': 'moderada'},
      ],
    });
    expect(list.map((a) => '${a.name}:${a.severity}').toList(), [
      'Cacahuate:grave',
      'Lácteos:moderada',
      'Polen:leve',
    ]);
    expect(list.first.isSevere, isTrue);
  });

  test('buildAttentionItems ordena por urgencia y deduplica por gasto', () {
    final now = DateTime(2026, 12, 2, 10);
    final expenses = [
      // Gasto del otro padre > 7 días sin comprobante: debe aparecer UNA vez como expenseToApprove
      {
        'id': 'exp_other',
        'description': 'Colegiatura',
        'amountMXN': '1500',
        'status': 'pending',
        'approvalStatus': 'open',
        'paidByUserId': 'u_other',
        'createdAt': '2026-11-20T10:00:00Z',
      },
      // Gasto propio > 7 días sin comprobante: aparece en expenseOverdue y no duplica en missingReceipt
      {
        'id': 'exp_mine_old',
        'description': 'Pediatra',
        'amountMXN': '900',
        'status': 'pending',
        'approvalStatus': 'open',
        'paidByUserId': 'u_me',
        'createdAt': '2026-11-20T10:00:00Z',
      },
      // Gasto propio reciente sin comprobante: aparece como missingReceipt
      {
        'id': 'exp_mine_recent',
        'description': 'Útiles',
        'amountMXN': '350',
        'status': 'pending',
        'approvalStatus': 'open',
        'paidByUserId': 'u_me',
        'createdAt': '2026-12-01T10:00:00Z',
      },
    ];
    final swaps = [
      {
        'id': 'sw_1',
        'status': 'pending',
        'requester_id': 'u_other',
      },
      {
        'id': 'sw_2',
        'status': 'accepted',
        'original_date': '2026-12-03',
        'proposed_date': '2026-12-03',
      },
    ];
    final alerts = deriveAlerts(
      expenses: expenses,
      swaps: swaps,
      myUserId: 'u_me',
      now: now,
    );
    final items = buildAttentionItems(
      arrangement: {'status': 'active'},
      swaps: swaps,
      expenses: expenses,
      alerts: alerts,
      unread: (count: 2, senderName: 'Carlos Ruiz'),
      myUserId: 'u_me',
      nameOf: (id) => resolveParentName(
        userId: id,
        myUserId: 'u_me',
        members: members,
      ),
      now: now,
      otherParentName: 'Carlos',
    );

    expect(items.map((i) => i.kind).toList(), [
      HomeAttentionKind.swapTomorrow,
      HomeAttentionKind.custodySwap,
      HomeAttentionKind.expenseToApprove,
      HomeAttentionKind.expenseOverdue,
      HomeAttentionKind.missingReceipt,
      HomeAttentionKind.unreadMessages,
    ]);
    expect(items[2].title, 'Colegiatura');
    expect(items[2].subtitle, contains('Carlos registró este gasto'));
    expect(items.last.title, '2 mensajes sin leer');
    expect(items.last.subtitle, 'Conversación con Carlos');
  });

  testWidgets('HomeAttentionSection muestra estado vacío y expansión', (t) async {
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: HomeAttentionSection(
            items: const [],
            onItemAction: (_) {},
          ),
        ),
      ),
    );
    expect(find.text('Requiere tu atención'), findsOneWidget);
    expect(find.text('Al día'), findsOneWidget);
    expect(find.text('Todo al día'), findsOneWidget);

    final items = List.generate(
      4,
      (i) => HomeAttentionItem(
        id: 'item_$i',
        kind: HomeAttentionKind.expenseToApprove,
        urgency: HomeAttentionUrgency.high,
        badgeLabel: 'Gasto por revisar',
        title: 'Gasto $i',
        subtitle: 'Carlos registró este gasto',
        actionLabel: 'Revisar gasto',
      ),
    );
    HomeAttentionItem? tapped;
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: SingleChildScrollView(
            child: HomeAttentionSection(
              items: items,
              onItemAction: (it) => tapped = it,
            ),
          ),
        ),
      ),
    );
    expect(find.text('4 pendientes'), findsOneWidget);
    expect(find.text('Gasto 3'), findsNothing);
    expect(find.text('Ver todas (4)'), findsOneWidget);

    await t.tap(find.text('Ver todas (4)'));
    await t.pumpAndSettle();
    expect(find.text('Gasto 3'), findsOneWidget);
    expect(find.text('Ver menos'), findsOneWidget);

    await t.tap(find.text('Gasto 0'));
    await t.pump();
    expect(tapped?.id, 'item_0');
  });

  testWidgets('HomeChildSummaryCard muestra alertas de alergia y estado sin alergias', (t) async {
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Column(
            children: [
              HomeChildSummaryCard(
                name: 'Mateo',
                subtitle: '7 años',
                avatarVariant: FamilyAvatarVariant.childBoy,
                heroTag: 'child-mateo',
                allergies: const [
                  ChildAllergyAlert(name: 'Cacahuate', severity: 'grave'),
                  ChildAllergyAlert(name: 'Polen', severity: 'leve'),
                ],
                onTap: () {},
              ),
              HomeChildSummaryCard(
                name: 'Sofía',
                subtitle: '4 años',
                avatarVariant: FamilyAvatarVariant.childGirl,
                heroTag: 'child-sofia',
                allergies: const [],
                onTap: () {},
              ),
            ],
          ),
        ),
      ),
    );
    expect(find.text('Alergia: Cacahuate (Grave)'), findsOneWidget);
    expect(find.text('Alergia: Polen'), findsOneWidget);
    expect(find.text('Sin alergias registradas'), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('Inicio rediseñado en 360dp claro/oscuro y escala 1.3 sin desbordes', (t) async {
    await t.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => t.binding.setSurfaceSize(null));

    final now = DateTime(2026, 12, 2, 10);
    final run = CustodyRun(
      holderId: 'u_other',
      since: DateTime(2026, 11, 26),
      handoffDay: DateTime(2026, 12, 3),
      nextHolderId: 'u_me',
    );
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
                      nameOf: (id) => id == 'u_me' ? 'Tú' : 'Carlos',
                      myUserId: 'u_me',
                      childrenLabel: 'Custodia de Mateo y Sofía',
                      arrangementLabel: 'Semanas alternas',
                      flexibleOrNoTurn: false,
                      now: now,
                      onTap: () {},
                    ),
                    AppSpacing.v12,
                    HomeAttentionSection(
                      items: const [
                        HomeAttentionItem(
                          id: '1',
                          kind: HomeAttentionKind.expenseToApprove,
                          urgency: HomeAttentionUrgency.high,
                          badgeLabel: 'Gasto por revisar',
                          title: 'Consulta pediátrica y medicamentos',
                          subtitle: 'Carlos registró este gasto · Tu parte: \$650',
                          actionLabel: 'Revisar gasto',
                          meta: '\$1,300',
                        ),
                      ],
                      onItemAction: (_) {},
                    ),
                    AppSpacing.v12,
                    HomeBalanceCard(
                      theyOwe: 1275,
                      iOwe: 350,
                      pendingCount: 3,
                      otherParentName: 'Carlos',
                      onOpenExpenses: () {},
                    ),
                    AppSpacing.v12,
                    HomeChildSummaryCard(
                      name: 'Mateo',
                      subtitle: '7 años',
                      avatarVariant: FamilyAvatarVariant.childBoy,
                      heroTag: 'child-mateo-scale',
                      allergies: const [
                        ChildAllergyAlert(name: 'Penicilina', severity: 'grave'),
                      ],
                      onTap: () {},
                    ),
                    AppSpacing.v12,
                    TodayPlanCard(
                      now: now,
                      items: const [
                        PlanItem(
                          PhosphorIconsRegular.arrowsLeftRight,
                          'Custodia: Carlos',
                          'Mañana entrega a Tú',
                        ),
                      ],
                      milestones: [
                        Milestone(
                          DateTime(2026, 12, 3),
                          'Te toca la custodia',
                          'entrega',
                        ),
                      ],
                      onOpenCalendar: () {},
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
    }
  });

  test('Inicio mantiene 0 Icons.* y fuentes >= 12 sp', () {
    const files = [
      'lib/screens/dashboard_screen.dart',
      'lib/widgets/home_cards.dart',
      'lib/widgets/home_attention_section.dart',
      'lib/widgets/home_sections.dart',
    ];
    final iconsRegex = RegExp(r'\bIcons\.[a-zA-Z0-9_]+');
    final fontSizeRegex = RegExp(r'fontSize:\s*([0-9]+(?:\.[0-9]+)?)');
    for (final path in files) {
      final content = File(path).readAsStringSync();
      expect(iconsRegex.hasMatch(content), isFalse, reason: path);
      for (final m in fontSizeRegex.allMatches(content)) {
        final size = double.parse(m.group(1)!);
        expect(size, greaterThanOrEqualTo(12.0), reason: '$path -> $size');
      }
    }
  });
}
