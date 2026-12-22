import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:coparenting_flutter/models/custody_change.dart';
import 'package:coparenting_flutter/theme/app_theme.dart';
import 'package:coparenting_flutter/widgets/app_notice.dart';
import 'package:coparenting_flutter/widgets/blur_validated_field.dart';
import 'package:coparenting_flutter/widgets/custody_change_card.dart';
import 'package:coparenting_flutter/widgets/option_choice.dart';

Widget _host(Widget child) => MaterialApp(
  theme: AppTheme.lightTheme,
  home: Scaffold(body: SingleChildScrollView(child: child)),
);

Map<String, dynamic> _swap({
  String id = 's1',
  String status = 'accepted',
  String responder = 'u2',
  DateTime? at,
}) => {
  'id': id,
  'status': status,
  'requester_id': 'u1',
  'requester_name': 'Valeria',
  'responded_by_id': responder,
  'responded_by_name': 'Diego',
  'original_date': '2026-12-24',
  'proposed_date': '2026-12-26',
  'responded_at': (at ?? DateTime.now()).toUtc().toIso8601String(),
};

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
  });

  group('3. Control segun cantidad de opciones', () {
    testWidgets('chips visibles, seleccion y toque >= 44 px', (t) async {
      String? picked = 'weekly';
      await t.pumpWidget(
        StatefulBuilder(
          builder: (c, set) => _host(
            OptionChoice<String?>(
              label: 'Repetir',
              value: picked,
              options: const [
                OptionChoiceItem<String?>(null, 'No se repite'),
                OptionChoiceItem<String?>('weekly', 'Cada semana'),
                OptionChoiceItem<String?>('monthly', 'Cada mes'),
              ],
              onChanged: (v) => set(() => picked = v),
            ),
          ),
        ),
      );
      expect(find.byType(DropdownButton), findsNothing);
      expect(find.text('Cada mes'), findsOneWidget);
      expect(t.getSize(find.byType(ChoiceChip).first).height,
          greaterThanOrEqualTo(44));
      await t.tap(find.text('No se repite'));
      await t.pump();
      expect(picked, isNull);
      expect(
        t.widget<ChoiceChip>(find.byKey(const ValueKey('option-null'))).selected,
        isTrue,
      );
    });

    test('los controles de menos de 5 opciones ya no son desplegables', () {
      final cases = {
        'lib/screens/calendar_screen.dart': ["labelText: 'Repetir'"],
        'lib/screens/custody_holidays_screen.dart': [
          "labelText: 'Asignación de turno'",
        ],
        'lib/screens/medical_record_screen.dart': [
          "labelText: 'Severidad'",
          "labelText: 'Tipo'",
        ],
        'lib/screens/school_screen.dart': ["labelText: 'Categoría'"],
      };
      cases.forEach((file, labels) {
        final src = File(file).readAsStringSync();
        for (final l in labels) {
          expect(src.contains(l), isFalse, reason: '$file $l sigue en dropdown');
        }
        expect(src.contains('OptionChoice<'), isTrue, reason: file);
      });
      expect(
        File('lib/screens/custody_setup_screen.dart')
            .readAsStringSync()
            .contains('DropdownButtonFormField<String?>'),
        isFalse,
      );
    });
  });

  group('4. Validar al salir del campo', () {
    testWidgets('error solo tras salir, se corrige y desaparece', (t) async {
      final ctrl = TextEditingController();
      final a = FocusNode();
      final b = FocusNode();
      await t.pumpWidget(
        _host(
          Column(
            children: [
              BlurValidatedField(
                controller: ctrl,
                focusNode: a,
                decoration: const InputDecoration(labelText: 'Título'),
                validator: (v) => (v ?? '').trim().isEmpty
                    ? 'Falta el título. Escribe cómo reconocer este gasto.'
                    : null,
              ),
              TextField(focusNode: b),
            ],
          ),
        ),
      );
      await t.tap(find.byType(TextFormField));
      await t.pump();
      expect(find.textContaining('Falta el título'), findsNothing);
      b.requestFocus();
      await t.pump();
      expect(find.textContaining('Falta el título'), findsOneWidget);
      await t.enterText(find.byType(TextFormField), 'Uniforme');
      await t.pump();
      expect(find.textContaining('Falta el título'), findsNothing);
    });

    test('teclado decimal en monto, textos tranquilos del gasto', () {
      final src = File('lib/screens/expense_form_screen.dart')
          .readAsStringSync();
      expect(src.contains('numberWithOptions(decimal: true)'), isTrue);
      expect(src.contains('BlurValidatedField('), isTrue);
      expect(src.contains('Escribe el monto en pesos'), isTrue);
      expect(src.contains("'Escribe un título'"), isFalse);
    });
  });

  group('2. Taxonomia de avisos', () {
    testWidgets('toast de exito se muestra y expone liveRegion', (t) async {
      final h = t.ensureSemantics();
      await t.pumpWidget(
        _host(
          Builder(
            builder: (c) => ElevatedButton(
              onPressed: () => showSuccessToast(c, 'Gasto guardado.'),
              child: const Text('go'),
            ),
          ),
        ),
      );
      await t.tap(find.text('go'));
      await t.pump();
      expect(find.text('Gasto guardado.'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (w) => w is Semantics && w.properties.liveRegion == true,
        ),
        findsWidgets,
      );
      h.dispose();
    });

    testWidgets('banner persistente: una accion, liveRegion, no se cierra solo',
        (t) async {
      final h = t.ensureSemantics();
      var taps = 0;
      await t.pumpWidget(
        _host(
          PersistentNotice(
            icon: kCustodyChangeIcon,
            title: 'Cambio',
            message: 'Detalle',
            actionLabel: 'Entendido',
            onAction: () => taps++,
          ),
        ),
      );
      await t.pump(const Duration(seconds: 10));
      expect(find.text('Cambio'), findsOneWidget);
      expect(find.byType(FilledButton), findsOneWidget);
      expect(t.getSize(find.byType(FilledButton)).height,
          greaterThanOrEqualTo(44));
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Semantics &&
              w.properties.liveRegion == true &&
              w.properties.label == 'Cambio. Detalle',
        ),
        findsOneWidget,
      );
      await t.tap(find.text('Entendido'));
      expect(taps, 1);
      h.dispose();
    });

    test('avisos de custodia ya no usan colores de alarma ni excepciones crudas',
        () {
      for (final f in [
        'lib/widgets/custody_checkin_card.dart',
        'lib/widgets/custody_swap_card.dart',
      ]) {
        final src = File(f).readAsStringSync();
        expect(src.contains("Text('Error"), isFalse, reason: f);
        expect(src.contains(r"$e')"), isFalse, reason: f);
        expect(
          RegExp("'[^'\\n]*[Cc]o-padre[^'\\n]*'").hasMatch(src),
          isFalse,
          reason: f,
        );
      }
    });
  });

  group('5. Cambio de custodia', () {
    final now = DateTime.now();

    test('solo aceptados, no confirmados por mi, sin reconocer, recientes', () {
      final list = CustodyChange.pending(
        swaps: [
          _swap(id: 'ok'),
          _swap(id: 'pendiente', status: 'pending'),
          _swap(id: 'mio', responder: 'me'),
          _swap(id: 'ack'),
          _swap(id: 'viejo', at: now.subtract(const Duration(days: 20))),
        ],
        currentUserId: 'me',
        acknowledged: {'ack'},
        now: now,
      );
      expect(list.map((c) => c.swapId), ['ok', 'viejo'].sublist(0, 1));
    });

    test('mensaje con nombres, fechas y sin rol de mama o papa', () {
      final c = CustodyChange.pending(
        swaps: [_swap()],
        currentUserId: 'me',
        acknowledged: {},
      ).single;
      expect(c.message,
          'Diego confirmó el cambio del 24 dic al 26 dic. El calendario ya lo refleja.');
      expect(c.message.toLowerCase(), isNot(contains('mamá')));
      expect(c.message.toLowerCase(), isNot(contains('papá')));
    });

    testWidgets('tarjeta persiste hasta Entendido y se recuerda en local',
        (t) async {
      final change = CustodyChange.pending(
        swaps: [_swap()],
        currentUserId: 'me',
        acknowledged: {},
      ).single;
      var acked = false;
      await t.pumpWidget(
        StatefulBuilder(
          builder: (c, set) => _host(
            acked
                ? const SizedBox()
                : CustodyChangeCard(
                    change: change,
                    onAcknowledge: () async {
                      await CustodyChangeAckStore.acknowledge(change.swapId);
                      set(() => acked = true);
                    },
                  ),
          ),
        ),
      );
      expect(find.text('Cambio de custodia confirmado'), findsOneWidget);
      expect(find.byType(FilledButton), findsOneWidget);
      await t.runAsync(() async {
        await t.tap(find.text('Entendido'));
        await Future<void>.delayed(const Duration(milliseconds: 50));
      });
      await t.pump();
      expect(find.text('Cambio de custodia confirmado'), findsNothing);
      final stored = await t.runAsync(CustodyChangeAckStore.load);
      expect(stored, contains('s1'));
    });
  });

  group('4. Area tactil y velo', () {
    test('escuela: botones de accion sin shrinkWrap y >= 44 px', () {
      final src = File('lib/screens/school_screen.dart').readAsStringSync();
      expect(src.contains('MaterialTapTargetSize.shrinkWrap'), isFalse);
      expect(src.contains('minimumSize: Size.zero'), isFalse);
    });

    test('diario: icono de reproduccion sobre video con velo oscuro', () {
      final src = File('lib/screens/diary_screen.dart').readAsStringSync();
      expect(src.contains("Key('diary-video-toggle')"), isTrue);
      expect(src.contains('Color(0x66000000)'), isTrue);
    });
  });
}
