import 'dart:io';

import 'package:coparenting_flutter/main.dart';
import 'package:coparenting_flutter/services/in_app_messaging_service.dart';
import 'package:coparenting_flutter/services/performance_service.dart';
import 'package:coparenting_flutter/services/remote_config_service.dart';
import 'package:coparenting_flutter/theme/app_theme.dart';
import 'package:coparenting_flutter/widgets/maintenance_banner.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

class _FakeRemoteConfigAdapter implements RemoteConfigAdapter {
  final bool shouldThrowOnFetch;
  final Duration fetchDelay;
  final Map<String, Object> remoteValues;
  Map<String, Object> _defaults = {};
  bool _activated = false;

  _FakeRemoteConfigAdapter({
    this.shouldThrowOnFetch = false,
    this.fetchDelay = Duration.zero,
    this.remoteValues = const {},
  });

  @override
  Future<void> setConfigSettings({
    required Duration fetchTimeout,
    required Duration minimumFetchInterval,
  }) async {}

  @override
  Future<void> setDefaults(Map<String, Object> defaults) async {
    _defaults = Map<String, Object>.from(defaults);
  }

  @override
  Future<bool> fetchAndActivate() async {
    if (fetchDelay > Duration.zero) {
      await Future<void>.delayed(fetchDelay);
    }
    if (shouldThrowOnFetch) {
      throw StateError('Error de red simulado');
    }
    _activated = true;
    return true;
  }

  @override
  bool getBool(String key) {
    final source = _activated ? {..._defaults, ...remoteValues} : _defaults;
    return source[key] == true;
  }

  @override
  String getString(String key) {
    final source = _activated ? {..._defaults, ...remoteValues} : _defaults;
    return source[key]?.toString() ?? '';
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  tearDown(() {
    remoteConfigService.resetForTesting();
  });

  group('RemoteConfigService', () {
    test('mantiene valores por defecto seguros antes de cualquier fetch', () {
      final rc = RemoteConfigService.forTesting();
      expect(rc.maintenanceMode, isFalse);
      expect(rc.maintenanceMessage, isEmpty);
      expect(rc.isInitialized, isFalse);
      expect(RemoteConfigService.defaults, {
        'maintenance_mode': false,
        'maintenance_message': '',
      });
    });

    test('conserva defaults y no rompe arranque si Firebase no está inicializado', () async {
      final rc = RemoteConfigService.forTesting();
      await rc.init();
      expect(rc.maintenanceMode, isFalse);
      expect(rc.maintenanceMessage, isEmpty);
    });

    test('conserva defaults cuando fetchAndActivate falla o excede timeout', () async {
      final failing = RemoteConfigService.forTesting(
        _FakeRemoteConfigAdapter(shouldThrowOnFetch: true),
      );
      await failing.init();
      expect(failing.maintenanceMode, isFalse);
      expect(failing.maintenanceMessage, isEmpty);

      final slow = RemoteConfigService.forTesting(
        _FakeRemoteConfigAdapter(
          fetchDelay: const Duration(milliseconds: 200),
          remoteValues: {
            RemoteConfigService.keyMaintenanceMode: true,
            RemoteConfigService.keyMaintenanceMessage: 'No debería aplicarse',
          },
        ),
      );
      await slow.init(fetchTimeout: const Duration(milliseconds: 20));
      expect(slow.maintenanceMode, isFalse);
      expect(slow.maintenanceMessage, isEmpty);
    });

    test('actualiza valores y notifica listeners cuando fetchAndActivate tiene éxito', () async {
      final rc = RemoteConfigService.forTesting(
        _FakeRemoteConfigAdapter(
          remoteValues: {
            RemoteConfigService.keyMaintenanceMode: true,
            RemoteConfigService.keyMaintenanceMessage:
                'Mantenimiento programado de 23:00 a 23:30.',
          },
        ),
      );
      var notifications = 0;
      rc.addListener(() => notifications++);

      await rc.init();

      expect(rc.isInitialized, isTrue);
      expect(rc.maintenanceMode, isTrue);
      expect(
        rc.maintenanceMessage,
        'Mantenimiento programado de 23:00 a 23:30.',
      );
      expect(notifications, greaterThanOrEqualTo(1));
    });
  });

  group('Inicialización tolerante a fallos', () {
    test('PerformanceService, InAppMessagingService e initFirebaseFreeServices no rompen sin Firebase', () async {
      await expectLater(initFirebaseFreeServices(), completes);
      expect(performanceService.instance, isNull);
      expect(inAppMessagingService.instance, isNull);

      final trace = await performanceService.startTrace('home_initial_load');
      expect(trace, isNull);
      await expectLater(performanceService.stopTrace(trace), completes);
    });
  });

  group('MaintenanceBanner', () {
    testWidgets('solo es visible cuando maintenance_mode es true y no desborda en 360dp', (
      t,
    ) async {
      await t.binding.setSurfaceSize(const Size(360, 800));
      addTearDown(() => t.binding.setSurfaceSize(null));

      remoteConfigService.setValuesForTesting(
        maintenanceMode: false,
        maintenanceMessage: 'Mensaje oculto',
      );

      await t.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: ListenableBuilder(
              listenable: remoteConfigService,
              builder: (context, _) => MaintenanceBanner(
                visible: remoteConfigService.maintenanceMode,
                message: remoteConfigService.maintenanceMessage,
              ),
            ),
          ),
        ),
      );

      expect(find.text('Aviso de mantenimiento'), findsNothing);
      expect(find.text('Mensaje oculto'), findsNothing);

      remoteConfigService.setValuesForTesting(
        maintenanceMode: true,
        maintenanceMessage: 'Actualización rápida de servidores en curso.',
      );
      await t.pump();

      expect(find.text('Aviso de mantenimiento'), findsOneWidget);
      expect(
        find.text('Actualización rápida de servidores en curso.'),
        findsOneWidget,
      );
      expect(t.takeException(), isNull);

      // Si maintenance_mode es true con mensaje vacío, muestra respaldo legible en oscuro a escala 1.3
      await t.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
            child: const Scaffold(
              body: Padding(
                padding: EdgeInsets.all(16),
                child: MaintenanceBanner(visible: true, message: ''),
              ),
            ),
          ),
        ),
      );
      await t.pump();

      expect(find.text('Aviso de mantenimiento'), findsOneWidget);
      expect(find.text(MaintenanceBanner.fallbackMessage), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  });

  test('archivos nuevos usan tokens del tema (0 Icons.*, 0 hex literales)', () {
    const files = [
      'lib/widgets/maintenance_banner.dart',
      'lib/services/remote_config_service.dart',
      'lib/services/performance_service.dart',
      'lib/services/in_app_messaging_service.dart',
    ];
    final iconsRegex = RegExp(r'\bIcons\.[a-zA-Z0-9_]+');
    final hexRegex = RegExp(r'Color\(0x[0-9a-fA-F]+\)');
    for (final path in files) {
      final content = File(path).readAsStringSync();
      expect(iconsRegex.hasMatch(content), isFalse, reason: path);
      expect(hexRegex.hasMatch(content), isFalse, reason: path);
    }
  });
}
