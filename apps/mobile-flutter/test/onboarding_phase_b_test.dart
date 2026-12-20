import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:coparenting_flutter/screens/setup_assistant_screen.dart';
import 'package:coparenting_flutter/services/onboarding_service.dart';
import 'package:coparenting_flutter/services/personalization_service.dart';
import 'package:coparenting_flutter/theme/app_theme.dart';
import 'package:coparenting_flutter/widgets/coach_mark.dart';
import 'package:coparenting_flutter/widgets/first_steps_card.dart';

Widget _app(Widget home) =>
    MaterialApp(theme: AppTheme.lightTheme, home: home);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    CoachMarks.resetForTest();
  });

  group('preguntas de personalizacion', () {
    testWidgets('son omitibles: omitir avanza y no guarda respuestas', (
      tester,
    ) async {
      await tester.pumpWidget(_app(const SetupAssistantScreen()));
      await tester.pump();
      expect(find.text('¿Eres mamá, papá u otro familiar?'), findsOneWidget);
      expect(find.text('¿Cuántos hijos/as van a compartir?'), findsOneWidget);
      expect(find.text('¿Qué quieres ordenar primero?'), findsOneWidget);

      await tester.tap(find.text('Omitir'));
      await tester.pumpAndSettle();
      expect(find.text('Paso 2 de 3'), findsOneWidget);

      final saved = await personalizationService.load();
      expect(saved.isEmpty, isTrue);
      expect(await personalizationService.isStepDone(), isTrue);
    });

    testWidgets('Continuar guarda las respuestas elegidas', (tester) async {
      await tester.pumpWidget(_app(const SetupAssistantScreen()));
      await tester.pump();
      await tester.tap(find.text('Mamá'));
      await tester.tap(find.text('2'));
      await tester.tap(find.text('Gastos'));
      await tester.pump();
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();

      final saved = await personalizationService.load();
      expect(saved.role, UserRole.mama);
      expect(saved.childrenCount, 2);
      expect(saved.goal, FirstGoal.gastos);
      expect(saved.roleWord, 'mamá');
      expect(find.text('Paso 2 de 3'), findsOneWidget);
    });

    testWidgets('con 2+ hijos invita (opcional) a registrar el segundo', (
      tester,
    ) async {
      await tester.pumpWidget(_app(const SetupAssistantScreen()));
      await tester.pump();
      await tester.tap(find.text('3 o más'));
      await tester.pump();
      await tester.tap(find.text('Continuar'));
      await tester.pumpAndSettle();
      expect(find.text('Paso 2 de 3'), findsOneWidget);
      // Sin hijo registrado aun no se ofrece el segundo; se puede omitir el paso.
      expect(find.textContaining('segundo hijo/a'), findsNothing);
      expect(find.text('Omitir este paso'), findsOneWidget);
    });

    test('solo se guardan las respuestas dadas', () async {
      await personalizationService.save(
        const Personalization(goal: FirstGoal.custodia),
        userId: 'u1',
      );
      final p = await personalizationService.load(userId: 'u1');
      expect(p.goal, FirstGoal.custodia);
      expect(p.role, isNull);
      expect(p.childrenCount, isNull);
      expect(p.roleWord, isNull);
    });
  });

  group('personalizacion visible', () {
    const base = FirstStepId.values;
    bool none(FirstStepId _) => false;

    test('el objetivo pone su paso primero', () {
      expect(
        orderFirstSteps(
          base,
          const Personalization(goal: FirstGoal.gastos),
          isDone: none,
        ).first,
        FirstStepId.activity,
      );
      expect(
        orderFirstSteps(
          base,
          const Personalization(goal: FirstGoal.custodia),
          isDone: none,
        ).first,
        FirstStepId.custody,
      );
      expect(
        orderFirstSteps(
          base,
          const Personalization(goal: FirstGoal.comunicacion),
          isDone: none,
        ).first,
        FirstStepId.invite,
      );
    });

    test('sin objetivo o con paso hecho no cambia el orden', () {
      expect(orderFirstSteps(base, Personalization.empty, isDone: none), base);
      expect(
        orderFirstSteps(
          base,
          const Personalization(goal: FirstGoal.custodia),
          isDone: (id) => id == FirstStepId.custody,
        ),
        base,
      );
    });

    test('el subtitulo usa el rol solo si se conoce', () {
      expect(
        firstStepsSubtitle(1, 5, const Personalization(role: UserRole.papa)),
        '1 de 5 listos · Vamos paso a paso, papá',
      );
      expect(
        firstStepsSubtitle(1, 5, const Personalization(role: UserRole.otro)),
        isNull,
      );
      expect(firstStepsSubtitle(1, 5, Personalization.empty), isNull);
    });

    testWidgets('el checklist muestra «Tu prioridad» y el subtitulo', (
      tester,
    ) async {
      await tester.pumpWidget(
        _app(
          Scaffold(
            body: SingleChildScrollView(
              child: FirstStepsCard(
                subtitle: '0 de 2 listos · Vamos paso a paso, mamá',
                steps: [
                  FirstStep(
                    label: 'Registrar tu primer gasto',
                    done: false,
                    badge: 'Tu prioridad',
                    onTap: () {},
                  ),
                  FirstStep(label: 'Invitar', done: false, onTap: () {}),
                ],
              ),
            ),
          ),
        ),
      );
      expect(find.text('Tu prioridad'), findsOneWidget);
      expect(find.textContaining('paso a paso, mamá'), findsOneWidget);
    });
  });

  group('coach marks', () {
    final targetKey = GlobalKey();
    late BuildContext ctx;

    Future<void> pumpHost(WidgetTester tester) => tester.pumpWidget(
      _app(
        Scaffold(
          body: Builder(
            builder: (c) {
              ctx = c;
              return Align(
                alignment: Alignment.bottomCenter,
                child: SizedBox(key: targetKey, width: 70, height: 70),
              );
            },
          ),
        ),
      ),
    );

    Future<bool> show(WidgetTester tester, String section) async {
      final f = CoachMarks.maybeShow(
        ctx,
        section: section,
        message: 'Toca + para registrar un gasto.',
        targetKey: targetKey,
      );
      await tester.pumpAndSettle();
      return f;
    }

    testWidgets('se muestra una vez y no se repite tras Entendido', (
      tester,
    ) async {
      await pumpHost(tester);
      expect(await show(tester, CoachMarks.expenses), isTrue);
      expect(find.text('Toca + para registrar un gasto.'), findsOneWidget);
      expect(find.text('Entendido'), findsOneWidget);

      // Objetivo tactil minimo 44x44.
      for (final label in ['Entendido', 'Saltar']) {
        final size = tester.getSize(
          find.ancestor(
            of: find.text(label),
            matching: find.byWidgetPredicate((w) => w is ButtonStyleButton),
          ),
        );
        expect(size.width, greaterThanOrEqualTo(44));
        expect(size.height, greaterThanOrEqualTo(44));
      }

      await tester.tap(find.text('Entendido'));
      await tester.pumpAndSettle();
      expect(find.text('Entendido'), findsNothing);
      expect(await onboardingService.hasSeenCoach(CoachMarks.expenses), isTrue);

      expect(await show(tester, CoachMarks.expenses), isFalse);
      expect(find.text('Entendido'), findsNothing);
    });

    testWidgets('Saltar lo cierra y tampoco se repite', (tester) async {
      await pumpHost(tester);
      expect(await show(tester, CoachMarks.calendar), isTrue);
      await tester.tap(find.text('Saltar'));
      await tester.pumpAndSettle();
      expect(find.text('Entendido'), findsNothing);
      expect(await show(tester, CoachMarks.calendar), isFalse);
    });

    testWidgets('cada seccion lleva su propio «visto»', (tester) async {
      await pumpHost(tester);
      expect(await show(tester, CoachMarks.calendar), isTrue);
      await tester.tap(find.text('Entendido'));
      await tester.pumpAndSettle();
      expect(await show(tester, CoachMarks.messages), isTrue);
      await tester.tap(find.text('Entendido'));
      await tester.pumpAndSettle();
    });

    testWidgets('no se muestra si la seccion ya ensena con su empty state', (
      tester,
    ) async {
      await pumpHost(tester);
      CoachMarks.reportEmpty(CoachMarks.messages, true);
      expect(await show(tester, CoachMarks.messages), isFalse);
      expect(find.text('Entendido'), findsNothing);
      // Al dejar de estar vacia (y sin haberse marcado visto) si aparece.
      CoachMarks.reportEmpty(CoachMarks.messages, false);
      expect(await show(tester, CoachMarks.messages), isTrue);
      await tester.tap(find.text('Entendido'));
      await tester.pumpAndSettle();
    });

    testWidgets('respeta reducir movimiento (aparece sin animar)', (
      tester,
    ) async {
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: _app(
            Scaffold(
              body: Builder(
                builder: (c) {
                  ctx = c;
                  return SizedBox(key: targetKey, width: 70, height: 70);
                },
              ),
            ),
          ),
        ),
      );
      final f = CoachMarks.maybeShow(
        ctx,
        section: CoachMarks.ai,
        message: 'Escribe aquí.',
        targetKey: targetKey,
      );
      await tester.pump();
      await tester.pump();
      expect(find.text('Entendido'), findsOneWidget);
      final fade = tester.widget<FadeTransition>(
        find.byType(FadeTransition).first,
      );
      expect(fade.opacity.value, 1.0);
      await f;
      await tester.tap(find.text('Entendido'));
      await tester.pumpAndSettle();
    });
  });
}
