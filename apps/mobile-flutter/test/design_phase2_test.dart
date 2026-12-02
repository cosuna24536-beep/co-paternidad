import 'package:coparenting_flutter/screens/paywall_screen.dart';
import 'package:coparenting_flutter/theme/app_theme.dart';
import 'package:coparenting_flutter/widgets/app_custom_icon.dart';
import 'package:coparenting_flutter/widgets/app_illustration.dart';
import 'package:coparenting_flutter/widgets/family_avatar.dart';
import 'package:coparenting_flutter/widgets/home_cards.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('todas las ilustraciones, avatares e iconos de Fase 2 son SVG puros', () async {
    for (final name in AppIllustrations.custom) {
      final svg = await rootBundle.loadString(AppIllustrations.path(name));
      expect(svg, contains('<svg'), reason: name);
      expect(svg.toLowerCase(), isNot(contains('#6c63ff')), reason: name);
      expect(svg.toLowerCase(), isNot(contains('<image')), reason: name);
    }
    for (final avatar in FamilyAvatarVariant.values) {
      final svg = await rootBundle.loadString(avatar.assetPath);
      expect(svg, contains('<svg'), reason: avatar.name);
      expect(svg.toLowerCase(), isNot(contains('<image')), reason: avatar.name);
    }
    for (final icon in AppCustomIconId.values) {
      final svg = await rootBundle.loadString(icon.assetPath);
      expect(svg, contains('<svg'), reason: icon.name);
      expect(svg.toLowerCase(), isNot(contains('<image')), reason: icon.name);
    }
  });

  testWidgets('ilustraciones custom renderizan en claro/oscuro sin semántica', (
    t,
  ) async {
    final handle = t.ensureSemantics();
    for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
      for (final name in AppIllustrations.custom) {
        await t.pumpWidget(
          MaterialApp(
            theme: theme,
            home: Scaffold(
              body: Column(
                children: [
                  AppIllustration(name, height: 100),
                  const Text('Contexto'),
                ],
              ),
            ),
          ),
        );
        await t.pump();
        expect(find.byType(SvgPicture), findsOneWidget);
        expect(find.bySemanticsLabel(RegExp('.+')), findsOneWidget);
        expect(t.takeException(), isNull);
      }
    }
    handle.dispose();
  });

  testWidgets('AppCustomIcon expone semántica solo cuando tiene etiqueta', (
    t,
  ) async {
    final handle = t.ensureSemantics();
    for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
      for (final icon in AppCustomIconId.values) {
        await t.pumpWidget(
          MaterialApp(
            theme: theme,
            home: Scaffold(
              body: Column(
                children: [
                  AppCustomIcon(icon, size: 24),
                  AppCustomIcon(
                    icon,
                    size: 24,
                    semanticLabel: 'Etiqueta ${icon.name}',
                  ),
                ],
              ),
            ),
          ),
        );
        await t.pump();
        expect(find.byType(SvgPicture), findsNWidgets(2));
        expect(find.bySemanticsLabel('Etiqueta ${icon.name}'), findsOneWidget);
        expect(t.takeException(), isNull);
      }
    }
    handle.dispose();
  });

  testWidgets('FamilyAvatar renderiza las 4 variantes sin semántica decorativa', (
    t,
  ) async {
    final handle = t.ensureSemantics();
    expect(FamilyAvatarVariant.forChild(name: 'Sofía'), FamilyAvatarVariant.childGirl);
    expect(FamilyAvatarVariant.forChild(name: 'Mateo'), FamilyAvatarVariant.childBoy);

    for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
      await t.pumpWidget(
        MaterialApp(
          theme: theme,
          home: const Scaffold(
            body: Row(
              children: [
                FamilyAvatar(variant: FamilyAvatarVariant.adultA),
                FamilyAvatar(variant: FamilyAvatarVariant.adultB),
                FamilyAvatar(variant: FamilyAvatarVariant.childBoy),
                FamilyAvatar(variant: FamilyAvatarVariant.childGirl),
              ],
            ),
          ),
        ),
      );
      await t.pump();
      expect(find.byType(SvgPicture), findsNWidgets(4));
      expect(find.bySemanticsLabel(RegExp('.+')), findsNothing);
      expect(t.takeException(), isNull);
    }
    handle.dispose();
  });

  testWidgets('Paywall y tarjetas nuevas sin overflow a escala de texto 1.3', (
    t,
  ) async {
    await t.binding.setSurfaceSize(const Size(360, 800));
    addTearDown(() => t.binding.setSurfaceSize(null));

    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
          child: const PaywallScreen(),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);

    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.darkTheme,
        home: MediaQuery(
          data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
          child: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  HomePriorityCard(
                    run: null,
                    nameOf: (_) => 'Ana',
                    myUserId: '1',
                    childrenLabel: 'Mateo y Sofía',
                    flexibleOrNoTurn: true,
                    now: DateTime(2026, 12, 2),
                    onTap: () {},
                  ),
                  HomeMetricsRow(
                    metrics: [
                      HomeMetric(
                        icon: PhosphorIconsRegular.calendarCheck,
                        customIcon: AppCustomIconId.custodia,
                        label: 'Días contigo este mes',
                        value: '12 de 20',
                        detail: 'hasta hoy',
                        onTap: () {},
                      ),
                      HomeMetric(
                        icon: PhosphorIconsRegular.receipt,
                        customIcon: AppCustomIconId.comprobante,
                        label: 'Gastos pendientes',
                        value: '\$1,250',
                        detail: '2 solicitudes',
                        onTap: () {},
                      ),
                    ],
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
  });
}
