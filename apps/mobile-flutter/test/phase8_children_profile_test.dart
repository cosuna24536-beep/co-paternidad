import 'package:coparenting_flutter/screens/medical_record_screen.dart';
import 'package:coparenting_flutter/screens/profile_screen.dart';
import 'package:coparenting_flutter/services/api_client.dart';
import 'package:coparenting_flutter/theme/app_theme.dart';
import 'package:coparenting_flutter/widgets/child_form_sheet.dart';
import 'package:coparenting_flutter/widgets/family_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('FamilyAvatarVariant.fromId, resolveAdult y adult_neutro SVG puro', () async {
    expect(FamilyAvatarVariant.fromId('adult_a'), FamilyAvatarVariant.adultA);
    expect(FamilyAvatarVariant.fromId('adult_b'), FamilyAvatarVariant.adultB);
    expect(
      FamilyAvatarVariant.fromId('adult_neutral'),
      FamilyAvatarVariant.adultNeutral,
    );
    expect(FamilyAvatarVariant.fromId('initials'), isNull);
    expect(
      FamilyAvatarVariant.resolveAdult(avatarId: 'adult_a', seed: 'abc'),
      FamilyAvatarVariant.adultA,
    );
    expect(
      FamilyAvatarVariant.resolveAdult(avatarId: 'adult_neutral', seed: 'abc'),
      FamilyAvatarVariant.adultNeutral,
    );

    final svg = await rootBundle.loadString(FamilyAvatarVariant.adultNeutral.assetPath);
    expect(svg, contains('<svg'));
    expect(svg.toLowerCase(), isNot(contains('<image')));
    expect(svg.toLowerCase(), isNot(contains('#6c63ff')));

    expect(
      ApiClient.resolveUrl('/avatars/1234.jpg'),
      '${ApiClient.baseUrl}/avatars/1234.jpg',
    );
    expect(
      ApiClient.resolveUrl('https://ejemplo.com/foto.jpg'),
      'https://ejemplo.com/foto.jpg',
    );
  });

  testWidgets('FamilyAvatar renderiza iniciales cuando avatarId es initials', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: const Scaffold(
          body: Row(
            children: [
              FamilyAvatar(
                variant: FamilyAvatarVariant.adultNeutral,
                avatarId: 'initials',
                displayName: 'Cesar Osuna',
              ),
              FamilyAvatar(
                variant: FamilyAvatarVariant.adultNeutral,
                avatarId: 'adult_neutral',
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
    expect(find.text('CO'), findsOneWidget);
    expect(find.byType(SvgPicture), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  test('formatChildAge calcula años, meses y estado sin registrar', () {
    final now = DateTime(2026, 12, 2);
    expect(formatChildAge(null, now: now), 'Edad sin registrar');
    expect(formatChildAge(DateTime(2020, 5, 10), now: now), '6 años');
    expect(formatChildAge(DateTime(2025, 12, 1), now: now), '1 año');
    expect(formatChildAge(DateTime(2026, 4, 1), now: now), '8 meses');
    expect(formatChildAgeFromRaw('2020-05-10', now: now), '6 años');
    expect(formatChildAgeFromRaw('', now: now), 'Edad sin registrar');
  });

  testWidgets(
    'showChildFormSheet valida nombre, permite editar y limpiar fecha en 360x800 texto 1.3',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 800);
      addTearDown(tester.view.reset);

      ChildFormResult? captured;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: const TextScaler.linear(1.3),
            ),
            child: child!,
          ),
          home: Scaffold(
            body: Builder(
              builder: (context) => Center(
                child: ElevatedButton(
                  onPressed: () async {
                    captured = await showChildFormSheet(
                      context,
                      initialName: 'Prueba',
                      initialBirthDate: '2021-03-15',
                      isEditing: true,
                    );
                  },
                  child: const Text('Abrir'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();

      expect(find.text('Editar datos del hijo/a'), findsOneWidget);
      expect(find.text('15/03/2021'), findsOneWidget);

      await tester.tap(find.byTooltip('Quitar fecha'));
      await tester.pumpAndSettle();
      expect(find.text('Seleccionar fecha'), findsOneWidget);

      await tester.enterText(find.byType(TextField), '   ');
      await tester.tap(find.text('Guardar cambios'));
      await tester.pumpAndSettle();
      expect(find.text('Escribe el nombre del hijo/a'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'Prueba Editada');
      await tester.tap(find.text('Guardar cambios'));
      await tester.pumpAndSettle();

      expect(captured?.displayName, 'Prueba Editada');
      expect(captured?.birthDate, isNull);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('showDeleteChildConfirmation devuelve true al confirmar', (
    tester,
  ) async {
    bool? confirmed;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                confirmed = await showDeleteChildConfirmation(
                  context,
                  childName: 'Prueba',
                );
              },
              child: const Text('Quitar'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Quitar'));
    await tester.pumpAndSettle();
    expect(find.text('¿Quitar a Prueba?'), findsOneWidget);

    await tester.tap(find.text('Quitar hijo/a'));
    await tester.pumpAndSettle();
    expect(confirmed, isTrue);
  });

  testWidgets(
    'ProfileScreen abre Editar perfil con 4 avatares y sin desbordes a texto 1.3',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 800);
      addTearDown(tester.view.reset);

      for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: const TextScaler.linear(1.3),
              ),
              child: child!,
            ),
            home: const ProfileScreen(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Editar perfil'), findsOneWidget);
        await tester.tap(find.text('Editar perfil'));
        await tester.pumpAndSettle();

        expect(find.text('Nombre visible'), findsOneWidget);
        expect(find.text('Subir foto'), findsOneWidget);
        expect(find.text('Hombre'), findsOneWidget);
        expect(find.text('Mujer'), findsOneWidget);
        expect(find.text('Neutro'), findsOneWidget);
        expect(find.text('Iniciales'), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.text('Cancelar'));
        await tester.pumpAndSettle();
      }
    },
  );

  test('MedicalRecordScreen acepta initialChildId', () {
    const screen = MedicalRecordScreen(initialChildId: 'child-123');
    expect(screen.initialChildId, 'child-123');
  });
}
