import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_remote_config/firebase_remote_config.dart';
import 'package:flutter/foundation.dart';

/// Adaptador mínimo sobre Remote Config para permitir pruebas unitarias sin Firebase real.
abstract class RemoteConfigAdapter {
  Future<void> setConfigSettings({
    required Duration fetchTimeout,
    required Duration minimumFetchInterval,
  });

  Future<void> setDefaults(Map<String, Object> defaults);

  Future<bool> fetchAndActivate();

  bool getBool(String key);

  String getString(String key);
}

class _FirebaseRemoteConfigAdapter implements RemoteConfigAdapter {
  final FirebaseRemoteConfig _rc;

  _FirebaseRemoteConfigAdapter(this._rc);

  @override
  Future<void> setConfigSettings({
    required Duration fetchTimeout,
    required Duration minimumFetchInterval,
  }) {
    return _rc.setConfigSettings(
      RemoteConfigSettings(
        fetchTimeout: fetchTimeout,
        minimumFetchInterval: minimumFetchInterval,
      ),
    );
  }

  @override
  Future<void> setDefaults(Map<String, Object> defaults) {
    return _rc.setDefaults(defaults);
  }

  @override
  Future<bool> fetchAndActivate() => _rc.fetchAndActivate();

  @override
  bool getBool(String key) => _rc.getBool(key);

  @override
  String getString(String key) => _rc.getString(key);
}

/// Servicio de Firebase Remote Config con valores por defecto seguros y arranque no bloqueante.
class RemoteConfigService extends ChangeNotifier {
  static final RemoteConfigService _instance = RemoteConfigService._internal();
  factory RemoteConfigService() => _instance;

  RemoteConfigService._internal() : _adapter = null;

  @visibleForTesting
  RemoteConfigService.forTesting([this._adapter]);

  static const String keyMaintenanceMode = 'maintenance_mode';
  static const String keyMaintenanceMessage = 'maintenance_message';

  static const Map<String, Object> defaults = {
    keyMaintenanceMode: false,
    keyMaintenanceMessage: '',
  };

  static const Duration defaultFetchTimeout = Duration(seconds: 5);

  RemoteConfigAdapter? _adapter;
  bool _maintenanceMode = false;
  String _maintenanceMessage = '';
  bool _initialized = false;

  bool get maintenanceMode => _maintenanceMode;
  String get maintenanceMessage => _maintenanceMessage;
  bool get isInitialized => _initialized;

  /// Inicializa defaults y ejecuta fetchAndActivate sin bloquear ni propagar errores.
  Future<void> init({Duration fetchTimeout = defaultFetchTimeout}) async {
    try {
      var adapter = _adapter;
      if (adapter == null) {
        if (Firebase.apps.isEmpty) {
          debugPrint(
            '[RemoteConfig] Firebase no inicializado; usando valores por defecto',
          );
          return;
        }
        adapter = _FirebaseRemoteConfigAdapter(FirebaseRemoteConfig.instance);
        _adapter = adapter;
      }

      await adapter.setConfigSettings(
        fetchTimeout: fetchTimeout,
        minimumFetchInterval: kDebugMode
            ? const Duration(minutes: 1)
            : const Duration(hours: 1),
      );
      await adapter.setDefaults(defaults);
      _syncFromAdapter(adapter);
      _initialized = true;

      final updated = await adapter.fetchAndActivate().timeout(fetchTimeout);
      _syncFromAdapter(adapter);
      debugPrint(
        '[RemoteConfig] Listo (updated=$updated, maintenance_mode=$_maintenanceMode)',
      );
    } catch (e) {
      debugPrint(
        '[RemoteConfig] Fetch falló o expiró, usando valores por defecto: $e',
      );
    }
  }

  void _syncFromAdapter(RemoteConfigAdapter adapter) {
    final nextMode = adapter.getBool(keyMaintenanceMode);
    final nextMessage = adapter.getString(keyMaintenanceMessage);
    final changed =
        nextMode != _maintenanceMode || nextMessage != _maintenanceMessage;
    _maintenanceMode = nextMode;
    _maintenanceMessage = nextMessage;
    if (changed) {
      notifyListeners();
    }
  }

  @visibleForTesting
  void setValuesForTesting({
    required bool maintenanceMode,
    required String maintenanceMessage,
  }) {
    final changed = maintenanceMode != _maintenanceMode ||
        maintenanceMessage != _maintenanceMessage;
    _maintenanceMode = maintenanceMode;
    _maintenanceMessage = maintenanceMessage;
    _initialized = true;
    if (changed) {
      notifyListeners();
    }
  }

  @visibleForTesting
  void resetForTesting() {
    _adapter = null;
    _maintenanceMode = false;
    _maintenanceMessage = '';
    _initialized = false;
    notifyListeners();
  }
}

final remoteConfigService = RemoteConfigService();
