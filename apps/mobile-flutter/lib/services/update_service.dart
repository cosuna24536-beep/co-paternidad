import 'dart:convert';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:in_app_update/in_app_update.dart';
import 'package:url_launcher/url_launcher.dart';

import 'api_client.dart';

class UpdateService {
  static const String _storeUrl =
      'https://play.google.com/store/apps/details?id=com.coparentingmx.app';

  // Keep in sync with pubspec.yaml version (major.minor.patch only)
  static const String _currentVersion = '1.0.26';

  Future<void> checkAndEnforce() async {
    if (!Platform.isAndroid) return;
    if (kDebugMode) return;

    try {
      // 1. Check Play Store via in_app_update
      final info = await InAppUpdate.checkForUpdate().timeout(
        const Duration(seconds: 10),
      );

      if (info.updateAvailability == UpdateAvailability.updateAvailable) {
        await _triggerImmediateUpdate();
        return;
      }

      // 2. Backend override — force update when server min_version > current
      await _checkBackendVersion();
    } catch (e) {
      debugPrint('[UpdateService] Check skipped (non-fatal): $e');
    }
  }

  Future<void> _checkBackendVersion() async {
    try {
      final response = await http
          .get(Uri.parse('${ApiClient.baseUrl}/app/version'))
          .timeout(const Duration(seconds: 5));

      if (response.statusCode != 200) return;

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final android = data['android'] as Map<String, dynamic>?;
      final minVersion = android?['min_version'] as String? ?? '0.0.0';

      if (_isVersionLower(_currentVersion, minVersion)) {
        await _triggerImmediateUpdate();
      }
    } catch (_) {
      // Network errors must never block the user
    }
  }

  Future<void> _triggerImmediateUpdate() async {
    try {
      final info = await InAppUpdate.checkForUpdate();
      if (info.updateAvailability == UpdateAvailability.updateAvailable &&
          info.immediateUpdateAllowed) {
        final result = await InAppUpdate.performImmediateUpdate();
        if (result == AppUpdateResult.userDeniedUpdate) {
          // Forced mode — do not allow bypass
          await SystemNavigator.pop();
        }
        return;
      }
    } catch (e) {
      debugPrint('[UpdateService] in_app_update error: $e');
    }

    // Fallback: open Play Store directly
    final uri = Uri.parse(_storeUrl);
    if (await canLaunchUrl(uri)) await launchUrl(uri);
    await SystemNavigator.pop();
  }

  bool _isVersionLower(String current, String minimum) {
    final curr = current.split('.').map((s) => int.tryParse(s) ?? 0).toList();
    final min = minimum.split('.').map((s) => int.tryParse(s) ?? 0).toList();
    for (var i = 0; i < 3; i++) {
      final a = i < curr.length ? curr[i] : 0;
      final b = i < min.length ? min[i] : 0;
      if (a < b) return true;
      if (a > b) return false;
    }
    return false;
  }
}

final updateService = UpdateService();
