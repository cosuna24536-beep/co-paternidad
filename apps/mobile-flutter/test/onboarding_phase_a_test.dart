import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:coparenting_flutter/screens/calendar_screen.dart';
import 'package:coparenting_flutter/screens/family_setup_screen.dart';
import 'package:coparenting_flutter/screens/login_screen.dart';
import 'package:coparenting_flutter/screens/main_screen.dart';
import 'package:coparenting_flutter/screens/onboarding_screen.dart';
import 'package:coparenting_flutter/screens/splash_screen.dart';
import 'package:coparenting_flutter/services/deep_link_service.dart';
import 'package:coparenting_flutter/services/onboarding_service.dart';
import 'package:coparenting_flutter/theme/app_theme.dart';
import 'package:coparenting_flutter/widgets/first_steps_card.dart';
import 'package:coparenting_flutter/widgets/success_check.dart';

Widget _wrap(Widget child, {bool reduceMotion = false}) {
  return MaterialApp(
    theme: AppTheme.lightTheme,
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: reduceMotion),
      child: child,
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    deepLinkService.consumePendingCode();
  });

  group('Tour de 3 pantallas y persistencia', () {
    testWidgets('recorre exactamente 3 láminas hasta Comienza gratis', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(412, 915);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_wrap(const OnboardingScreen()));
      await tester.pumpAndSettle();

      // Lámina 1
      expect(find.text('Bienvenido a\nCoParenting MX'), findsOneWidget);
      expect(find.text('Saltar'), findsOneWidget);
      expect(find.text('Siguiente'), findsOneWidget);
      expect(find.text('Comienza gratis'), findsNothing);

      // Lámina 2 (Calendario + Gastos en una sola lámina)
      await tester.tap(find.text('Siguiente'));
      await tester.pumpAndSettle();
      expect(find.text('Calendario y gastos\nclaros'), findsOneWidget);
      expect(find.text('Custodia y agenda'), findsOneWidget);
      expect(find.text('Gastos 50/50'), findsOneWidget);
      expect(find.text('Siguiente'), findsOneWidget);

      // Lámina 3 (final)
      await tester.tap(find.text('Siguiente'));
      await tester.pumpAndSettle();
      expect(find.text('Comienza gratis\npara tu familia'), findsOneWidget);
      expect(find.text('Comienza gratis'), findsOneWidget);
      expect(find.text('Siguiente'), findsNothing);
      expect(find.textContaining('modo demo'), findsNothing);
      expect(find.textContaining('sin registrarse'), findsNothing);

      // Al tocar Comienza gratis guarda bandera y va a LoginScreen
      await tester.tap(find.text('Comienza gratis'));
      await tester.pumpAndSettle();
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(await onboardingService.hasSeenTour(), isTrue);
    });

    testWidgets('Saltar guarda tour visto y va a LoginScreen', (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(412, 915);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(_wrap(const OnboardingScreen()));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Saltar'));
      await tester.pumpAndSettle();

      expect(find.byType(LoginScreen), findsOneWidget);
      expect(await onboardingService.hasSeenTour(), isTrue);
    });

    testWidgets(
      'SplashScreen sin sesión va a Onboarding si no se vio',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(412, 915);
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          _wrap(
            SplashScreen(
              hydrateUserOverride: () async => null,
              minDisplayDurationOverride: Duration.zero,
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 800));
        await tester.pumpAndSettle();
        expect(find.byType(OnboardingScreen), findsOneWidget);
      },
    );

    testWidgets(
      'SplashScreen sin sesión va directo a LoginScreen si tour ya se vio',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(412, 915);
        addTearDown(tester.view.reset);

        SharedPreferences.setMockInitialValues({
          OnboardingService.tourSeenKey: true,
        });

        await tester.pumpWidget(
          _wrap(
            SplashScreen(
              hydrateUserOverride: () async => null,
              minDisplayDurationOverride: Duration.zero,
            ),
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 800));
        await tester.pumpAndSettle();
        expect(find.byType(LoginScreen), findsOneWidget);
        expect(find.byType(OnboardingScreen), findsNothing);
      },
    );

    testWidgets(
      'OnboardingScreen en modo oscuro y texto 1.3x a 360dp no desborda',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(360, 740);
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.darkTheme,
            home: const MediaQuery(
              data: MediaQueryData(textScaler: TextScaler.linear(1.3)),
              child: OnboardingScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('Siguiente'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('Siguiente'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'LoginScreen permite reabrir la guía y vuelve sin perder sesión/estado',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(412, 915);
        addTearDown(tester.view.reset);

        await tester.pumpWidget(_wrap(const LoginScreen()));
        await tester.pumpAndSettle();

        final guideBtn = find.text('Ver guía de bienvenida');
        await tester.ensureVisible(guideBtn);
        await tester.tap(guideBtn);
        await tester.pumpAndSettle();

        expect(find.byType(OnboardingScreen), findsOneWidget);

        await tester.tap(find.text('Saltar'));
        await tester.pumpAndSettle();

        expect(find.byType(LoginScreen), findsOneWidget);
      },
    );

    testWidgets(
      'Deep link de invitación sigue abriendo FamilySetupScreen con su código',
      (tester) async {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(412, 915);
        addTearDown(tester.view.reset);

        deepLinkService.pendingInviteCode.value = 'FAM789';
        await tester.pumpWidget(
          _wrap(const FamilySetupScreen(isDismissible: true)),
        );
        await tester.pumpAndSettle();

        expect(find.text('FAM789'), findsOneWidget);
        expect(deepLinkService.pendingInviteCode.value, isNull);
      },
    );
  });

  group('Checklist Primeros pasos ampliado y cerrable', () {
    testWidgets(
      'muestra 5 pasos incluyendo Familia creada pendiente y Recordarme después',
      (tester) async {
        var dismissed = false;
        var familyTapped = false;

        await tester.pumpWidget(
          _wrap(
            Scaffold(
              body: SingleChildScrollView(
                child: FirstStepsCard(
                  onDismiss: () => dismissed = true,
                  steps: [
                    FirstStep(
                      label: 'Familia creada',
                      done: false,
                      onTap: () => familyTapped = true,
                    ),
                    FirstStep(
                      label: 'Registrar un hijo/a',
                      done: false,
                      onTap: () {},
                    ),
                    FirstStep(
                      label: 'Configurar la custodia',
                      done: false,
                      onTap: () {},
                    ),
                    FirstStep(
                      label: 'Invitar al otro progenitor',
                      done: false,
                      onTap: () {},
                    ),
                    FirstStep(
                      label: 'Primer gasto o primer evento',
                      done: false,
                      onTap: () {},
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 800));

        expect(find.text('0/5'), findsOneWidget);
        expect(find.text('0 de 5 listos'), findsOneWidget);
        expect(find.text('Invitar al otro progenitor'), findsOneWidget);
        expect(find.text('Primer gasto o primer evento'), findsOneWidget);

        await tester.tap(find.widgetWithText(ElevatedButton, 'Familia creada'));
        expect(familyTapped, isTrue);

        await tester.tap(find.text('Recordarme después'));
        expect(dismissed, isTrue);
      },
    );

    testWidgets(
      'muestra mensaje de cierre al completar 5/5 antes de desaparecer',
      (tester) async {
        var closed = false;

        await tester.pumpWidget(
          _wrap(
            Scaffold(
              body: FirstStepsCard(
                showCompletionCard: true,
                onCompletionClose: () => closed = true,
                steps: [
                  FirstStep(label: 'Familia creada', done: true, onTap: () {}),
                  FirstStep(
                    label: 'Registrar un hijo/a',
                    done: true,
                    onTap: () {},
                  ),
                  FirstStep(
                    label: 'Configurar la custodia',
                    done: true,
                    onTap: () {},
                  ),
                  FirstStep(
                    label: 'Invitar al otro progenitor',
                    done: true,
                    onTap: () {},
                  ),
                  FirstStep(
                    label: 'Primer gasto o primer evento',
                    done: true,
                    onTap: () {},
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 800));

        expect(find.text('5/5'), findsOneWidget);
        expect(find.text('¡Primeros pasos completos!'), findsOneWidget);
        expect(find.text('Listo, continuar'), findsOneWidget);

        await tester.tap(find.text('Listo, continuar'));
        expect(closed, isTrue);
      },
    );

    test('OnboardingService persiste cierre de checklist e invitación enviada', () async {
      expect(await onboardingService.isFirstStepsDismissed(userId: 'u1'), isFalse);
      await onboardingService.setFirstStepsDismissed(true, userId: 'u1');
      expect(await onboardingService.isFirstStepsDismissed(userId: 'u1'), isTrue);
      expect(await onboardingService.isFirstStepsDismissed(userId: 'u2'), isFalse);

      expect(await onboardingService.isInviteSent(familyId: 'fam1'), isFalse);
      await onboardingService.markInviteSent(familyId: 'fam1');
      expect(await onboardingService.isInviteSent(familyId: 'fam1'), isTrue);
    });

    testWidgets('MainScreen.openNewEvent cambia a Calendario y dispara formulario', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(412, 915);
      addTearDown(tester.view.reset);

      var formOpened = 0;
      late BuildContext homeCtx;

      await tester.pumpWidget(
        _wrap(
          MainScreen(
            screensOverride: [
              Builder(
                builder: (ctx) {
                  homeCtx = ctx;
                  return const Center(child: Text('Inicio'));
                },
              ),
              _FakeCalendarTab(onOpenForm: () => formOpened++),
              const Center(child: Text('Gastos')),
              const Center(child: Text('Mensajes')),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      MainScreen.openNewEvent(homeCtx);
      await tester.pumpAndSettle();

      expect(find.text('Calendario fake'), findsOneWidget);
      expect(formOpened, 1);
    });
  });

  group('Celebración de primera victoria sin repetición', () {
    test('primeras victorias se consumen una sola vez y persisten', () async {
      expect(
        await onboardingService.consumeFirstExpenseCelebration(familyId: 'f1'),
        isTrue,
      );
      expect(
        await onboardingService.consumeFirstExpenseCelebration(familyId: 'f1'),
        isFalse,
      );

      expect(
        await onboardingService.consumeFirstEventCelebration(familyId: 'f1'),
        isTrue,
      );
      expect(
        await onboardingService.consumeFirstEventCelebration(familyId: 'f1'),
        isFalse,
      );

      expect(
        await onboardingService.consumeFirstStepsCelebration(
          userId: 'u1',
          familyId: 'f1',
        ),
        isTrue,
      );
      expect(
        await onboardingService.consumeFirstStepsCelebration(
          userId: 'u1',
          familyId: 'f1',
        ),
        isFalse,
      );
    });

    testWidgets(
      'showSuccessCheck con badge de primera victoria respeta reducir movimiento y se retira solo',
      (tester) async {
        await tester.pumpWidget(
          _wrap(
            reduceMotion: true,
            Scaffold(
              body: Builder(
                builder: (ctx) => TextButton(
                  onPressed: () => showSuccessCheck(
                    ctx,
                    asset: kExpenseSuccessAnimation,
                    label: '¡Primer gasto registrado!',
                    badge: 'Primera victoria',
                    subtitle: 'Tu primer gasto compartido ya está en el balance.',
                  ),
                  child: const Text('celebrar'),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('celebrar'));
        await tester.pump();

        expect(find.text('Primera victoria'), findsOneWidget);
        expect(find.text('¡Primer gasto registrado!'), findsOneWidget);
        expect(
          find.text('Tu primer gasto compartido ya está en el balance.'),
          findsOneWidget,
        );

        await tester.pumpAndSettle();
        expect(find.text('¡Primer gasto registrado!'), findsNothing);
      },
    );
  });
}

class _FakeCalendarTab extends StatefulWidget {
  final VoidCallback onOpenForm;
  const _FakeCalendarTab({required this.onOpenForm});

  @override
  State<_FakeCalendarTab> createState() => _FakeCalendarTabState();
}

class _FakeCalendarTabState extends State<_FakeCalendarTab> {
  @override
  void initState() {
    super.initState();
    CalendarScreen.openAddEvent = widget.onOpenForm;
  }

  @override
  void dispose() {
    if (CalendarScreen.openAddEvent == widget.onOpenForm) {
      CalendarScreen.openAddEvent = null;
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return const Center(child: Text('Calendario fake'));
  }
}
