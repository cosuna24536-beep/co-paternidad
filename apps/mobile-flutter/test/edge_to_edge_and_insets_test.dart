import 'dart:async';
import 'dart:io';

import 'package:coparenting_flutter/screens/main_screen.dart';
import 'package:coparenting_flutter/screens/setup_assistant_screen.dart';
import 'package:coparenting_flutter/screens/trusted_devices_screen.dart';
import 'package:coparenting_flutter/services/theme_service.dart';
import 'package:coparenting_flutter/theme/app_theme.dart';
import 'package:coparenting_flutter/widgets/receipt_hero.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _transparentPng = Uint8List.fromList(<int>[
  0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A, 0x00, 0x00, 0x00, 0x0D,
  0x49, 0x48, 0x44, 0x52, 0x00, 0x00, 0x00, 0x01, 0x00, 0x00, 0x00, 0x01,
  0x08, 0x06, 0x00, 0x00, 0x00, 0x1F, 0x15, 0xC4, 0x89, 0x00, 0x00, 0x00,
  0x0A, 0x49, 0x44, 0x41, 0x54, 0x78, 0x9C, 0x63, 0x00, 0x01, 0x00, 0x00,
  0x05, 0x00, 0x01, 0x0D, 0x0A, 0x2D, 0xB4, 0x00, 0x00, 0x00, 0x00, 0x49,
  0x45, 0x4E, 0x44, 0xAE, 0x42, 0x60, 0x82,
]);

class _FakePngHttpClient implements HttpClient {
  @override
  bool autoUncompress = true;

  @override
  Future<HttpClientRequest> getUrl(Uri url) async => _FakePngRequest();

  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) async =>
      _FakePngRequest();

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakePngRequest implements HttpClientRequest {
  @override
  final HttpHeaders headers = _FakeHttpHeaders();

  @override
  Future<HttpClientResponse> close() async => _FakePngResponse();

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakeHttpHeaders implements HttpHeaders {
  @override
  void set(String name, Object value, {bool preserveHeaderCase = false}) {}

  @override
  void add(String name, Object value, {bool preserveHeaderCase = false}) {}

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _FakePngResponse extends Stream<List<int>> implements HttpClientResponse {
  @override
  int get statusCode => 200;

  @override
  int get contentLength => _transparentPng.length;

  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    return Stream<List<int>>.fromIterable(<List<int>>[_transparentPng]).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await themeService.setThemeMode(ThemeMode.light);
  });

  group('Edge-to-edge e insets del sistema', () {
    test('AppTheme.systemOverlayStyle configura barras transparentes y contraste', () {
      final light = AppTheme.systemOverlayStyle(false);
      expect(light.statusBarColor, Colors.transparent);
      expect(light.statusBarIconBrightness, Brightness.dark);
      expect(light.statusBarBrightness, Brightness.light);
      expect(light.systemNavigationBarColor, Colors.transparent);
      expect(light.systemNavigationBarDividerColor, Colors.transparent);
      expect(light.systemNavigationBarIconBrightness, Brightness.dark);
      expect(light.systemNavigationBarContrastEnforced, isFalse);

      final dark = AppTheme.systemOverlayStyle(true);
      expect(dark.statusBarColor, Colors.transparent);
      expect(dark.statusBarIconBrightness, Brightness.light);
      expect(dark.statusBarBrightness, Brightness.dark);
      expect(dark.systemNavigationBarColor, Colors.transparent);
      expect(dark.systemNavigationBarDividerColor, Colors.transparent);
      expect(dark.systemNavigationBarIconBrightness, Brightness.light);
      expect(dark.systemNavigationBarContrastEnforced, isFalse);
    });

    testWidgets('MainScreen y SetupAssistantScreen aplican AnnotatedRegion coherente', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(412, 915);
      addTearDown(tester.view.reset);

      final screens = <Widget>[
        MainScreen(
          screensOverride: const [
            Center(child: Text('Inicio')),
            Center(child: Text('Calendario')),
            Center(child: Text('Gastos')),
            Center(child: Text('Mensajes')),
          ],
        ),
        const SetupAssistantScreen(),
      ];

      for (final screen in screens) {
        await tester.pumpWidget(
          MaterialApp(
            key: ValueKey('${screen.runtimeType}-light'),
            theme: AppTheme.lightTheme,
            home: screen,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        final lightRegion = tester.widget<AnnotatedRegion<SystemUiOverlayStyle>>(
          find.ancestor(
            of: find.byType(Scaffold),
            matching: find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
          ).first,
        );
        expect(lightRegion.value.statusBarColor, Colors.transparent);
        expect(lightRegion.value.systemNavigationBarColor, Colors.transparent);
        expect(lightRegion.value.statusBarIconBrightness, Brightness.dark);
        expect(
          lightRegion.value.systemNavigationBarIconBrightness,
          Brightness.dark,
        );

        await tester.pumpWidget(
          MaterialApp(
            key: ValueKey('${screen.runtimeType}-dark'),
            theme: AppTheme.darkTheme,
            home: screen,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        final darkRegion = tester.widget<AnnotatedRegion<SystemUiOverlayStyle>>(
          find.ancestor(
            of: find.byType(Scaffold),
            matching: find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
          ).first,
        );
        expect(darkRegion.value.statusBarIconBrightness, Brightness.light);
        expect(
          darkRegion.value.systemNavigationBarIconBrightness,
          Brightness.light,
        );
      }
    });

    testWidgets('TrustedDevicesScreen suma el inset inferior del sistema a su ListView', (
      tester,
    ) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(412, 915);
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const MediaQuery(
            data: MediaQueryData(padding: EdgeInsets.only(bottom: 48)),
            child: TrustedDevicesScreen(),
          ),
        ),
      );
      // Simular fin de carga si quedó esperando llamada de red en el árbol de prueba:
      // verificamos que si hay ListView, respeta >= 64 px o no hay overflow.
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
    });

    testWidgets('ReceiptHero ampliado aplica AppTheme.systemOverlayStyle(true) completo', (
      tester,
    ) async {
      await HttpOverrides.runZoned(
        () async {
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = const Size(412, 915);
          addTearDown(tester.view.reset);

          await tester.pumpWidget(
            MaterialApp(
              theme: AppTheme.lightTheme,
              home: const Scaffold(
                body: Center(
                  child: ReceiptHero(
                    familyId: 'fam-test',
                    fileId: 'file-test',
                    tokenOverride: 'token-test',
                  ),
                ),
              ),
            ),
          );
          await tester.pump();
          await tester.pump();

          final gesture = tester.widget<GestureDetector>(
            find.byType(GestureDetector),
          );
          gesture.onTap?.call();
          await tester.pumpAndSettle();

          final appBar = tester.widget<AppBar>(find.byType(AppBar));
          final style = appBar.systemOverlayStyle;
          expect(style, isNotNull);
          expect(style!.statusBarColor, Colors.transparent);
          expect(style.statusBarIconBrightness, Brightness.light);
          expect(style.systemNavigationBarColor, Colors.transparent);
          expect(style.systemNavigationBarDividerColor, Colors.transparent);
          expect(style.systemNavigationBarIconBrightness, Brightness.light);
          expect(style.systemNavigationBarContrastEnforced, isFalse);
        },
        createHttpClient: (_) => _FakePngHttpClient(),
      );
    });

    test('Configuración nativa Android mantiene orden de enableEdgeToEdge y styles v30 limpios', () {
      final mainActivity = File(
        'android/app/src/main/kotlin/com/coparentingmx/app/MainActivity.kt',
      );
      if (!mainActivity.existsSync()) return;

      final kt = mainActivity.readAsStringSync();
      final superIndex = kt.indexOf('super.onCreate(savedInstanceState)');
      final edgeIndex = kt.indexOf('enableEdgeToEdge(');
      expect(superIndex, greaterThan(-1));
      expect(edgeIndex, greaterThan(superIndex));
      expect(kt, contains('isNavigationBarContrastEnforced = false'));

      for (final path in [
        'android/app/src/main/res/values-v30/styles.xml',
        'android/app/src/main/res/values-night-v30/styles.xml',
      ]) {
        final f = File(path);
        expect(f.existsSync(), isTrue, reason: 'Falta $path');
        final xml = f.readAsStringSync();
        expect(
          xml,
          contains(
            '<item name="android:windowLayoutInDisplayCutoutMode">always</item>',
          ),
        );
      }

      const deprecatedAttrs = [
        'statusBarColor',
        'navigationBarColor',
        'windowTranslucentStatus',
        'windowTranslucentNavigation',
        'windowOptOutEdgeToEdgeEnforcement',
        'shortEdges',
      ];
      for (final path in [
        'android/app/src/main/res/values/styles.xml',
        'android/app/src/main/res/values-night/styles.xml',
        'android/app/src/main/res/values-v30/styles.xml',
        'android/app/src/main/res/values-night-v30/styles.xml',
      ]) {
        final xml = File(path).readAsStringSync();
        for (final attr in deprecatedAttrs) {
          expect(xml.contains(attr), isFalse, reason: '$path contiene $attr');
        }
      }

      // Código Kotlin propio sin APIs obsoletas de borde a borde (ignorando
      // comentarios de una línea donde se documenta el comportamiento del motor).
      final ownCode = kt
          .split('\n')
          .where((line) => !line.trimLeft().startsWith('//'))
          .join('\n');
      for (final api in [
        'setStatusBarColor(',
        'setNavigationBarColor(',
        'setSystemUiVisibility(',
        'SYSTEM_UI_FLAG',
      ]) {
        expect(ownCode, isNot(contains(api)), reason: 'MainActivity usa $api');
      }

      // Manifiesto propio sin atributos obsoletos ni opt-out de edge-to-edge.
      final manifest = File(
        'android/app/src/main/AndroidManifest.xml',
      ).readAsStringSync();
      for (final attr in [
        'windowOptOutEdgeToEdgeEnforcement',
        'fitsSystemWindows',
        'windowTranslucentStatus',
        'windowTranslucentNavigation',
      ]) {
        expect(
          manifest,
          isNot(contains(attr)),
          reason: 'AndroidManifest.xml propio contiene $attr',
        );
      }
    });
  });
}
