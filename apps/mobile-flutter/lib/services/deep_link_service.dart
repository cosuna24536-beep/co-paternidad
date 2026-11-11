import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'analytics_service.dart';

class DeepLinkService {
  static const MethodChannel _channel = MethodChannel('coparentingmx/deep_link');
  static final DeepLinkService _instance = DeepLinkService._internal();

  factory DeepLinkService() => _instance;

  DeepLinkService._internal() {
    _initChannelListener();
  }

  static const String baseJoinUrl = 'https://coparentingmx.caalisolutions.com/join';

  final ValueNotifier<String?> pendingInviteCode = ValueNotifier<String?>(null);

  void _initChannelListener() {
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onDeepLink') {
        final uri = call.arguments as String?;
        if (uri != null) {
          final code = extractInviteCode(uri);
          if (code != null) {
            pendingInviteCode.value = code;
            analyticsService.logDeepLinkReceived(
              source: uri.startsWith('http') ? 'app_link' : 'custom_scheme',
            );
          }
        }
      }
    });
  }

  /// Consulta si la app fue abierta desde un enlace profundo inicial
  Future<String?> checkInitialLink() async {
    try {
      final initialUri = await _channel.invokeMethod<String>('getInitialUri');
      if (initialUri != null) {
        final code = extractInviteCode(initialUri);
        if (code != null) {
          pendingInviteCode.value = code;
          analyticsService.logDeepLinkReceived(
            source: initialUri.startsWith('http') ? 'app_link_cold' : 'custom_scheme_cold',
          );
          return code;
        }
      }
    } catch (e) {
      debugPrint('Error leyendo Deep Link inicial: $e');
    }
    return null;
  }

  /// Limpia el código pendiente una vez consumido
  void consumePendingCode() {
    pendingInviteCode.value = null;
  }

  /// Extrae el código de invitación a partir de un enlace o texto libre
  static String? extractInviteCode(String input) {
    if (input.trim().isEmpty) return null;

    final trimmed = input.trim();

    // 1. Caso directo: URI parseada (query param `code`)
    try {
      final uri = Uri.parse(trimmed);
      final paramCode = uri.queryParameters['code'];
      if (paramCode != null && paramCode.trim().length >= 6) {
        return paramCode.trim().toUpperCase();
      }

      // Caso URI con path: coparentingmx://join/ABC123
      if (uri.pathSegments.isNotEmpty && (uri.host == 'join' || uri.pathSegments.first == 'join')) {
        for (final seg in uri.pathSegments) {
          if (seg != 'join' && seg.length >= 6) {
            return seg.trim().toUpperCase();
          }
        }
      }
    } catch (_) {}

    // 2. Caso Regex sobre texto (ejemplo: pegó el mensaje de WhatsApp o una URL suelta)
    final urlRegex = RegExp(r'[?&]code=([A-Za-z0-9_-]{6,16})');
    final match = urlRegex.firstMatch(trimmed);
    if (match != null) {
      return match.group(1)!.toUpperCase();
    }

    // 3. Caso código alfanumérico limpio de 6 a 12 caracteres (ej: "A1B2C3" o "DEMO99")
    final cleanAlpha = trimmed.replaceAll(RegExp(r'[^A-Za-z0-9]'), '');
    if (cleanAlpha.length >= 6 && cleanAlpha.length <= 12 && !cleanAlpha.contains('HTTP')) {
      return cleanAlpha.toUpperCase();
    }

    return null;
  }

  /// Genera el enlace directo para compartir
  static String getDirectJoinUrl(String code) {
    return '$baseJoinUrl?code=${code.trim().toUpperCase()}';
  }

  /// Construye el mensaje oficial de invitación con doble modalidad:
  /// Opción 1: Enlace directo (Deep Link de 1 toque)
  /// Opción 2: Código manual de acceso
  static String buildInviteMessage(String code) {
    final cleanCode = code.trim().toUpperCase();
    final url = getDirectJoinUrl(cleanCode);

    return 'Hola, te invito a unirte a nuestro espacio familiar en CoParenting MX para organizar los gastos, calendario y acuerdos de custodia con total transparencia y tranquilidad.\n\n'
        '🔗 1. Entra directamente con este enlace:\n'
        '$url\n\n'
        '👉 2. O si ya tienes la app abierta, ingresa este código:\n'
        '$cleanCode\n'
        '(Válido por 48 horas).\n\n'
        'Descarga CoParenting MX en Google Play o pulsa el enlace para vincularte automáticamente.';
  }
}

final deepLinkService = DeepLinkService();

