import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:coparenting_flutter/models/biff_analyzer.dart';
import 'package:coparenting_flutter/widgets/biff_composer.dart';
import 'package:coparenting_flutter/widgets/biff_review_sheet.dart';

const _hostile =
    'Eres un irresponsable, como siempre llegas tarde. Recoge a Sofía a las 5 pm.';

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  group('analizador', () {
    test('mensaje hostil: hallazgos con frase exacta, prioridad y motivo', () {
      final a = analyzeMessage(_hostile);
      expect(a.isHostile, isTrue);
      expect(a.chipLabel, startsWith('Confrontativo'));
      final phrases = a.findings.map((f) => f.phrase).toList();
      expect(phrases, contains('Eres un irresponsable'));
      expect(phrases, contains('como siempre'));
      for (final f in a.findings) {
        expect(_hostile.substring(f.start, f.end), f.phrase);
        expect(f.why, isNotEmpty);
      }
      expect(a.findings.first.priority, BiffPriority.alta);
    });

    test('la reescritura conserva hora, nombre y peticion', () {
      final a = analyzeMessage(_hostile);
      for (final s in BiffStyle.values) {
        final out = buildSuggestion(a, s);
        expect(out, contains('Recoge a Sofía a las 5 pm'));
        expect(out.toLowerCase(), isNot(contains('irresponsable')));
        expect(out.toLowerCase(), isNot(contains('como siempre')));
        expect(analyzeMessage(out).isHostile, isFalse);
      }
    });

    test('mensaje cordial no tiene hallazgos y es colaborativo', () {
      final a = analyzeMessage('Hola, ¿podrías recoger a Sofía a las 5? Gracias.');
      expect(a.findings, isEmpty);
      expect(a.tone, ToneLabel.colaborativo);
      expect(a.isHostile, isFalse);
    });

    test('mayusculas y signos repetidos se normalizan', () {
      final a = analyzeMessage('LLEGA a tiempo!!');
      final out = applyFindings(a.text, a.findings);
      expect(out, 'Llega a tiempo!');
    });

    test('hallazgos sin reemplazo no se modifican solos', () {
      final a = analyzeMessage('Es tu culpa que no llegamos.');
      expect(a.findings.single.autoFixable, isFalse);
      expect(applyFindings(a.text, a.findings), a.text);
    });

    test('aviso de largo por modo', () {
      final a = analyzeMessage('x ' * 200, mode: BiffMode.directo);
      expect(a.lengthNote, isNotNull);
    });
  });

  group('compositor', () {
    Widget host(TextEditingController c, {Future<void> Function()? onSend}) =>
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                const Spacer(),
                BiffComposer(
                  controller: c,
                  isSending: false,
                  onSend: onSend ?? () async {},
                ),
              ],
            ),
          ),
        );

    testWidgets('modos con frase explicativa y chip de tono en vivo', (tester) async {
      final c = TextEditingController();
      await tester.pumpWidget(host(c));
      // Colapsado: solo un control de tono visible.
      expect(find.text('Directo'), findsNothing);
      await tester.tap(find.byKey(const Key('biff-tone-toggle')));
      await tester.pump();
      for (final m in ['BIFF', 'Directo', 'Cordial', 'Firme']) {
        expect(find.text(m), findsOneWidget);
      }
      expect(find.textContaining('Breve, Informativo'), findsOneWidget);
      await tester.tap(find.text('Cordial'));
      await tester.pump();
      expect(find.textContaining('amable y cooperativo'), findsOneWidget);

      c.text = _hostile;
      await tester.pump();
      expect(find.textContaining('Confrontativo'), findsOneWidget);

      await tester.tap(find.byType(Switch));
      await tester.pump();
      expect(find.textContaining('Confrontativo'), findsNothing);
      expect(find.text('Revisión apagada'), findsOneWidget);
    });

    testWidgets('botones tactiles >= 44 px y envio de 48 px', (tester) async {
      final c = TextEditingController(text: 'hola');
      await tester.pumpWidget(host(c));
      final send = tester.getSize(find.byTooltip('Enviar'));
      expect(send.width, greaterThanOrEqualTo(48));
      expect(send.height, greaterThanOrEqualTo(48));
      final review = tester.getSize(find.byTooltip('Revisar mensaje'));
      expect(review.width, greaterThanOrEqualTo(44));
      expect(review.height, greaterThanOrEqualTo(44));
    });
  });

  group('hoja de revision', () {
    Future<void> open(WidgetTester tester, String text) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 2.75;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (ctx) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => showBiffReviewSheet(
                    ctx,
                    initialText: text,
                    mode: BiffMode.biff,
                  ),
                  child: const Text('abrir'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('abrir'));
      await tester.pumpAndSettle();
    }

    testWidgets('hallazgos citan frase, prioridad y por que', (tester) async {
      await open(tester, _hostile);
      expect(find.text('1. Análisis'), findsOneWidget);
      expect(find.text('2. Hallazgos'), findsOneWidget);
      expect(find.textContaining('"Eres un irresponsable"'), findsOneWidget);
      expect(find.text('Prioridad Alta'), findsWidgets);
      expect(find.textContaining('Por qué cambiarla'), findsWidgets);
    });

    testWidgets('sugerencia 1 de 3, regenerar, original y aplicar', (tester) async {
      await open(tester, _hostile);
      final list = find
          .descendant(
            of: find.byType(BiffReviewSheet),
            matching: find.byType(Scrollable),
          )
          .first;
      await tester.scrollUntilVisible(
        find.text('Volver a generar'),
        300,
        scrollable: list,
      );
      await tester.ensureVisible(find.text('Volver a generar'));
      await tester.pumpAndSettle();
      expect(find.text('Sugerencia de revisión 1 de 3'), findsOneWidget);
      expect(find.text('Modificar tono'), findsOneWidget);
      expect(find.textContaining('Reescaneo:'), findsOneWidget);
      expect(
        find.textContaining('Tu retroalimentación es privada'),
        findsOneWidget,
      );
      await tester.tap(find.text('Volver a generar'));
      await tester.pump();
      expect(find.text('Sugerencia de revisión 2 de 3'), findsOneWidget);
      await tester.ensureVisible(find.text('Ver borrador original'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ver borrador original'));
      await tester.pump();
      expect(find.text('Borrador original'), findsOneWidget);
      expect(find.text(_hostile), findsOneWidget);
      expect(find.text('Aplicar al borrador'), findsOneWidget);
    });
  });
}
