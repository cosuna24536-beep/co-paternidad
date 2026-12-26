import 'package:coparenting_flutter/models/custody_calendar.dart';
import 'package:coparenting_flutter/models/home_week_strip.dart';
import 'package:coparenting_flutter/models/pinned_agreement.dart';
import 'package:coparenting_flutter/models/settings_summary.dart';
import 'package:coparenting_flutter/theme/app_theme.dart';
import 'package:coparenting_flutter/widgets/pinned_agreement_banner.dart';
import 'package:coparenting_flutter/widgets/settings_summary_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

Widget _wrap(Widget child) => MaterialApp(
  theme: AppTheme.lightTheme,
  home: Scaffold(body: SingleChildScrollView(child: child)),
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = true;

  group('Punto 5 A · mensaje fijado sincronizado', () {
    test('fromServer lee pinnedMessage y queda synced', () {
      final a = PinnedAgreement.fromServer({
        'id': 'm1',
        'content': 'Recoge Diego a las 6',
        'createdAt': '2026-12-10T15:30:00.000Z',
        'pinnedByUserId': 'u1',
        'pinnedByName': 'Valeria',
        'pinnedAt': '2026-12-11T02:05:00.000Z',
      });
      expect(a, isNotNull);
      expect(a!.synced, isTrue);
      expect(a.text, 'Recoge Diego a las 6');
      expect(a.pinnedByLabel('u1'), 'Tú');
    });

    test('fromServer: null o invalido = sin fijado', () {
      expect(PinnedAgreement.fromServer(null), isNull);
      expect(PinnedAgreement.fromServer({'id': ''}), isNull);
    });

    testWidgets('nota «solo en este dispositivo» solo si no esta sincronizado', (
      t,
    ) async {
      PinnedAgreement mk(bool synced) => PinnedAgreement(
        messageId: 'm',
        text: 'x',
        messageAt: null,
        pinnedById: 'me',
        pinnedByName: 'V',
        pinnedAt: DateTime(2026, 12, 11),
        synced: synced,
      );
      for (final synced in [false, true]) {
        await t.pumpWidget(
          _wrap(
            PinnedAgreementBanner(
              agreement: mk(synced),
              myUserId: 'me',
              onViewOriginal: () {},
              onUnpin: () {},
            ),
          ),
        );
        expect(
          find.byKey(const Key('pinned-local-note')),
          synced ? findsNothing : findsOneWidget,
        );
      }
    });
  });

  group('Punto 5 B · invitaciones reales', () {
    test('InviteInfo: estados y etiquetas, sin codigo completo', () {
      final p = InviteInfo.fromJson({
        'ref': 'abcd1234abcd1234',
        'maskedCode': 'AB****34',
        'status': 'pending',
        'expiresAt': '2026-12-30T00:00:00.000Z',
      })!;
      expect(p.isPending, isTrue);
      expect(p.statusLabel, 'Pendiente');
      expect(InviteInfo.fromJson({'status': 'pending'}), isNull);
      expect(
        InviteInfo.fromJson({'ref': 'r', 'status': 'revoked'})!.statusLabel,
        'Revocada',
      );
    });

    test('buildSettingsSummary: invites null = no disponible', () {
      final s = buildSettingsSummary(
        familyName: 'F',
        subscription: null,
        children: const [],
        members: const [{}],
      );
      expect(s.invites, isNull);
      final s2 = buildSettingsSummary(
        familyName: 'F',
        subscription: null,
        children: const [],
        members: const [{}],
        invites: const [
          {'ref': 'r1', 'maskedCode': 'AB****34', 'status': 'pending'},
        ],
      );
      expect(s2.invites!.single.ref, 'r1');
    });

    testWidgets('tarjeta lista invitaciones y revoca solo las pendientes', (
      t,
    ) async {
      InviteInfo? revoked;
      await t.pumpWidget(
        _wrap(
          SettingsSummaryCard(
            summary: const SettingsSummary(
              familyName: 'F',
              planLabel: 'Plan gratuito',
              childNames: [],
              memberCount: 1,
              invitePending: true,
              invites: [
                InviteInfo(
                  ref: 'p1',
                  maskedCode: 'AB****34',
                  status: 'pending',
                ),
                InviteInfo(
                  ref: 'a1',
                  maskedCode: 'CD****56',
                  status: 'accepted',
                ),
              ],
            ),
            onRevoke: (i) => revoked = i,
          ),
        ),
      );
      expect(find.text('Invitación AB****34 · Pendiente'), findsOneWidget);
      expect(find.text('Invitación CD****56 · Aceptada'), findsOneWidget);
      expect(find.byKey(const Key('settings-invite-revoke-p1')), findsOneWidget);
      expect(find.byKey(const Key('settings-invite-revoke-a1')), findsNothing);
      await t.tap(find.byKey(const Key('settings-invite-revoke-p1')));
      expect(revoked?.ref, 'p1');
    });
  });

  group('Punto 5 C · hora/lugar de intercambio', () {
    final now = DateTime(2026, 12, 22, 15, 0); // martes
    Map<String, dynamic> arr({String? time, String? place}) => {
      'arrangement_type': 'alternating_weeks',
      'status': 'active',
      'config': {
        'parent_a_user_id': 'me',
        'parent_b_user_id': 'otro',
        'reference_date': '2026-12-21',
        'handover_time': ?time,
        'handover_place': ?place,
      },
    };

    test('withHandover valida HH:mm, recorta lugar y quita vacios', () {
      final c = withHandover({'a': 1}, time: '18:30', place: '  Escuela ');
      expect(c, {'a': 1, 'handover_time': '18:30', 'handover_place': 'Escuela'});
      expect(withHandover(c, time: null, place: '  '), {'a': 1});
      expect(withHandover({}, time: '25:00'), isEmpty);
      expect(withHandover({}, time: '9:30'), isEmpty);
      expect(withHandover({}, place: 'x' * 200)['handover_place'].length, 120);
    });

    test('handoverTimeOf/handoverPlaceOf leen config, ignoran invalidos', () {
      expect(handoverTimeOf(arr(time: '18:00')), '18:00');
      expect(handoverTimeOf(arr(time: '99:00')), isNull);
      expect(handoverTimeOf(null), isNull);
      expect(handoverPlaceOf(arr(place: 'Escuela')), 'Escuela');
      expect(handoverPlaceOf(arr(place: '  ')), isNull);
    });

    test('config conserva handover en proponer -> cambio por hijo', () {
      final cfg = withHandover({'x': 1}, time: '07:15', place: 'Casa');
      final withChild = configWithChildPattern(cfg, 'c1', {'cycle': [1, 0]});
      expect(withChild['handover_time'], '07:15');
      expect(withChild['handover_place'], 'Casa');
    });

    test('proximo intercambio: hora de config manda, evento es respaldo', () {
      final a = arr(time: '19:00', place: 'Escuela');
      final week = buildHomeWeek(
        resolver: CustodyResolver(arrangement: a, myUserId: 'me'),
        now: now,
      );
      final events = [
        {'eventDate': '2026-12-28', 'type': 'entrega', 'time': '10:00'},
      ];
      final withCfg = findNextHandoff(week, events, now, arrangement: a)!;
      expect(withCfg.time, '19:00');
      expect(withCfg.place, 'Escuela');
      expect(handoffLabel(withCfg, now), contains('19:00'));
      expect(handoffLabel(withCfg, now), endsWith('· Escuela'));
      final noCfg = findNextHandoff(week, events, now, arrangement: arr())!;
      expect(noCfg.time, '10:00'); // respaldo: evento de entrega
      expect(noCfg.place, isNull);
      final none = findNextHandoff(week, const [], now, arrangement: arr())!;
      expect(none.time, isNull); // nunca se inventa
    });
  });
}
