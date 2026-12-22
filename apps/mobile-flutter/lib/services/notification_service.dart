import 'dart:async';
import 'dart:convert';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;
import '../demo/demo_mode.dart';
import '../main.dart';
import '../models/subscription.dart';
import '../widgets/device_approval_dialog.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  debugPrint('[FCM] Mensaje recibido en segundo plano: ${message.messageId}');
}

/// Texto del aviso de gasto, en segunda persona cuando es propio.
String expenseNotificationBody(
  String paidBy,
  String description,
  double amount,
) {
  final verb = paidBy == 'Tú' ? 'registraste' : 'registró';
  return '$paidBy $verb: $description por \$${amount.toStringAsFixed(2)} MXN';
}

/// Texto del aviso del diario, en segunda persona cuando es propio.
String diaryNotificationBody(String author, String content) {
  final verb = author == 'Tú' ? 'compartiste' : 'compartió';
  return '$author $verb: $content';
}

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();
  final FirebaseMessaging _fcm = FirebaseMessaging.instance;

  bool _isInitialized = false;

  /// Emite cuando llega un push de mensaje de chat (para refrescar la insignia al instante).
  final StreamController<void> chatPushes = StreamController<void>.broadcast();

  static const int _weeklyReminderId = 1001;
  static const String channelId = 'coparenting_important';
  static const String channelName = 'Alertas CoParenting MX';
  static const String channelDescription =
      'Notificaciones prioritarias de gastos, acuerdos, eventos y salud familiar';

  Future<void> init() async {
    if (_isInitialized) return;

    try {
      tzdata.initializeTimeZones();

      const androidInitSettings = AndroidInitializationSettings(
        '@mipmap/ic_launcher',
      );
      const darwinInitSettings = DarwinInitializationSettings(
        // El permiso se pide despues del primer valor (ver
        // notification_priming.dart), no al abrir la app.
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );

      const initSettings = InitializationSettings(
        android: androidInitSettings,
        iOS: darwinInitSettings,
        macOS: darwinInitSettings,
      );

      await _notificationsPlugin.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: (response) {
          debugPrint('Notificación tocada: ${response.payload}');
          if (response.payload != null &&
              response.payload!.contains('DEVICE_AUTH_CHALLENGE')) {
            try {
              final data = jsonDecode(response.payload!);
              if (data is Map<String, dynamic>) {
                handleDeviceChallengePayload(data);
              }
            } catch (_) {}
          }
        },
      );

      // Crear canal en Android
      final androidPlatform = _notificationsPlugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();

      if (androidPlatform != null) {
        const androidChannel = AndroidNotificationChannel(
          channelId,
          channelName,
          description: channelDescription,
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
        );

        await androidPlatform.createNotificationChannel(androidChannel);
      }

      // Firebase Cloud Messaging (el permiso del sistema se pide despues del
      // primer valor, con `requestPermissions`).

      FirebaseMessaging.onBackgroundMessage(
        _firebaseMessagingBackgroundHandler,
      );

      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        debugPrint('[FCM] Mensaje recibido en primer plano: ${message.data}');
        final type = message.data['type']?.toString();
        if (type == 'chat_message') chatPushes.add(null);
        if (type == 'DEVICE_AUTH_CHALLENGE') {
          handleDeviceChallengePayload(message.data);
          showNotification(
            title: '¿Eres tú iniciando sesión?',
            body:
                'Confirma el intento de acceso desde ${message.data['deviceName'] ?? 'un nuevo dispositivo'}.',
            payload: jsonEncode(message.data),
          );
          return;
        }

        final notification = message.notification;
        if (notification != null) {
          showNotification(
            title: notification.title ?? 'CoParenting MX',
            body: notification.body ?? '',
            payload: message.data['type']?.toString(),
          );
        }
      });

      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
        final type = message.data['type']?.toString();
        if (type == 'DEVICE_AUTH_CHALLENGE') {
          handleDeviceChallengePayload(message.data);
        }
      });

      _isInitialized = true;
      debugPrint('NotificationService y FCM inicializados correctamente.');
    } catch (e) {
      debugPrint('Error inicializando NotificationService: $e');
    }
  }

  void handleDeviceChallengePayload(Map<String, dynamic> data) {
    try {
      final challengeId = data['challengeId']?.toString();
      final challengeCode = data['challengeCode']?.toString();
      final deviceName =
          data['deviceName']?.toString() ?? 'Dispositivo desconocido';
      final platform = data['platform']?.toString();

      if (challengeId == null || challengeCode == null) return;

      final navContext = rootNavigatorKey.currentContext;
      if (navContext != null) {
        DeviceApprovalDialog.show(
          navContext,
          challengeId: challengeId,
          challengeCode: challengeCode,
          deviceName: deviceName,
          platform: platform,
        );
      }
    } catch (e) {
      debugPrint('[NotificationService] Error abriendo diálogo de desafío: $e');
    }
  }

  /// Suscribe este dispositivo al topic de la familia para recibir broadcasts
  Future<void> subscribeToFamilyTopic(String? familyId) async {
    if (familyId == null || familyId.isEmpty) return;
    try {
      await _fcm.subscribeToTopic('family_$familyId');
      debugPrint('[FCM] Suscrito al topic family_$familyId');
    } catch (e) {
      debugPrint('[FCM] Error suscribiendo al topic: $e');
    }
  }

  Future<void> unsubscribeFromFamilyTopic(String? familyId) async {
    if (familyId == null || familyId.isEmpty) return;
    try {
      await _fcm.unsubscribeFromTopic('family_$familyId');
      debugPrint('[FCM] Desuscrito del topic family_$familyId');
    } catch (e) {
      debugPrint('[FCM] Error desuscribiendo del topic: $e');
    }
  }

  /// Obtiene el token FCM actual del dispositivo
  Future<String?> getFcmToken() async {
    try {
      // ignore: deprecated_member_use
      final token = await _fcm.getToken();
      debugPrint('[FCM] Token obtenido (${token == null ? 'null' : 'ok'})');
      return token;
    } catch (e) {
      debugPrint('[FCM] Error obteniendo FCM Token: $e');
      return null;
    }
  }

  /// true si el sistema ya permite mostrar avisos.
  Future<bool> notificationsEnabled() async {
    try {
      final android = _notificationsPlugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (android != null) {
        return (await android.areNotificationsEnabled()) ?? true;
      }
      final st = await _fcm.getNotificationSettings();
      return st.authorizationStatus == AuthorizationStatus.authorized ||
          st.authorizationStatus == AuthorizationStatus.provisional;
    } catch (e) {
      debugPrint('[Notifications] No se pudo leer el permiso: $e');
      return true; // ante la duda, no insistir
    }
  }

  /// Pide el permiso del sistema (Android 13+ / iOS). Solo debe llamarse
  /// desde el priming, tras el primer valor.
  Future<bool> requestPermissions() async {
    try {
      final android = _notificationsPlugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >();
      if (android != null) {
        final ok = await android.requestNotificationsPermission();
        await _fcm.requestPermission(alert: true, badge: true, sound: true);
        return ok ?? false;
      }
      final st = await _fcm.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      return st.authorizationStatus == AuthorizationStatus.authorized;
    } catch (e) {
      debugPrint('[Notifications] No se pudo pedir el permiso: $e');
      return false;
    }
  }

  Future<void> showNotification({
    required String title,
    required String body,
    String? payload,
    int? id,
  }) async {
    // Demo: nunca se muestran notificaciones reales.
    if (DemoMode.instance.active) return;
    if (!_isInitialized) await init();

    try {
      const androidDetails = AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDescription,
        importance: Importance.max,
        priority: Priority.high,
        ticker: 'ticker',
        icon: '@mipmap/ic_launcher',
      );

      const notificationDetails = NotificationDetails(
        android: androidDetails,
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      );

      final notifId = id ?? DateTime.now().millisecondsSinceEpoch ~/ 1000;
      await _notificationsPlugin.show(
        id: notifId,
        title: title,
        body: body,
        notificationDetails: notificationDetails,
        payload: payload,
      );
    } catch (e) {
      debugPrint('Error mostrando notificación: $e');
    }
  }

  Future<void> showExpenseNotification({
    required String paidBy,
    required String description,
    required double amount,
  }) async {
    await showNotification(
      title: 'Nuevo gasto registrado',
      body: expenseNotificationBody(paidBy, description, amount),
      payload: 'expenses',
    );
  }

  Future<void> showEventNotification({
    required String title,
    required String date,
    String? location,
  }) async {
    final locStr = location != null && location.isNotEmpty
        ? ' en $location'
        : '';
    await showNotification(
      title: 'Nuevo evento en calendario',
      body: '$title programado para el $date$locStr',
      payload: 'calendar',
    );
  }

  Future<void> showMedicalNotification({
    required String childName,
    required String recordTitle,
  }) async {
    await showNotification(
      title: 'Actualización médica de $childName',
      body: 'Se ha añadido: $recordTitle al expediente médico.',
      payload: 'medical',
    );
  }

  Future<void> showDiaryNotification({
    required String author,
    required String content,
  }) async {
    await showNotification(
      title: 'Nuevo recuerdo en el Diario',
      body: diaryNotificationBody(author, content),
      payload: 'diary',
    );
  }

  /// Programa un recordatorio semanal (lunes 9 am hora de México).
  /// Llamar después de init(); usa ID fijo para que re-agendar reemplace el anterior.
  Future<void> scheduleWeeklyReminder() async {
    if (DemoMode.instance.active) return;
    if (!_isInitialized) await init();

    try {
      final location = tz.getLocation('America/Mexico_City');
      final now = tz.TZDateTime.now(location);

      // Próximo lunes a las 9:00
      final daysToMonday = (DateTime.monday - now.weekday + 7) % 7;
      final nextMonday = tz.TZDateTime(
        location,
        now.year,
        now.month,
        now.day,
        9,
        0,
        0,
      ).add(Duration(days: daysToMonday == 0 ? 7 : daysToMonday));

      const androidDetails = AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDescription,
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
        icon: '@mipmap/ic_launcher',
      );

      await _notificationsPlugin.zonedSchedule(
        id: _weeklyReminderId,
        title: '¿Todo coordinado esta semana?',
        body: 'Revisa el calendario familiar y los gastos pendientes.',
        scheduledDate: nextMonday,
        notificationDetails: const NotificationDetails(
          android: androidDetails,
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: false,
            presentSound: true,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
        payload: 'weekly_reminder',
      );
      debugPrint('[Notifications] Recordatorio semanal agendado: $nextMonday');
    } catch (e) {
      debugPrint('[Notifications] Error agendando recordatorio semanal: $e');
    }
  }

  Future<void> cancelWeeklyReminder() async {
    await _notificationsPlugin.cancel(id: _weeklyReminderId);
    debugPrint('[Notifications] Recordatorio semanal cancelado.');
  }

  static const int _trialReminderId = 1003;

  /// Recordatorio del Día 5: se agenda solo con prueba activa y suena 2 días
  /// antes de que termine. Si ya pagó, canceló o venció, se cancela.
  Future<void> syncTrialReminder(Subscription sub) async {
    try {
      final end = sub.currentPeriodEndsAt;
      if (!sub.isTrialing || end == null) {
        await _notificationsPlugin.cancel(id: _trialReminderId);
        return;
      }
      if (!_isInitialized) await init();
      final location = tz.getLocation('America/Mexico_City');
      final when = tz.TZDateTime.from(
        end.subtract(const Duration(days: 2)),
        location,
      );
      if (!when.isAfter(tz.TZDateTime.now(location))) {
        await _notificationsPlugin.cancel(id: _trialReminderId);
        return;
      }
      await _notificationsPlugin.zonedSchedule(
        id: _trialReminderId,
        title: 'Tu prueba gratis termina en 2 días',
        body:
            'El cobro llega el Día 7. Puedes cancelar antes desde Google Play.',
        scheduledDate: when,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            channelName,
            channelDescription: channelDescription,
            importance: Importance.defaultImportance,
            priority: Priority.defaultPriority,
            icon: '@mipmap/ic_launcher',
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: false,
            presentSound: true,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: 'trial_reminder',
      );
      debugPrint('[Notifications] Recordatorio Día 5 agendado: $when');
    } catch (e) {
      debugPrint('[Notifications] Error agendando recordatorio Día 5: $e');
    }
  }

  static const int _custodyReminderId = 1002;
  static const String _keyCustodyReminderEnabled =
      'coparentingmx.notifications.custody_reminder_enabled';

  Future<bool> isCustodyReminderEnabled() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_keyCustodyReminderEnabled) ?? true;
  }

  Future<void> setCustodyReminderEnabled(bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_keyCustodyReminderEnabled, enabled);
    if (enabled) {
      await scheduleCustodyChangeReminder();
    } else {
      await cancelCustodyChangeReminder();
    }
  }

  /// Programa un recordatorio de cambio de custodia:
  /// Se ejecuta cada domingo a las 18:00 (hora de México) anticipando el inicio del régimen semanal.
  Future<void> scheduleCustodyChangeReminder({String? nextTurnMessage}) async {
    if (DemoMode.instance.active) return;
    if (!_isInitialized) await init();

    try {
      final enabled = await isCustodyReminderEnabled();
      if (!enabled) return;

      final location = tz.getLocation('America/Mexico_City');
      final now = tz.TZDateTime.now(location);

      // Próximo domingo a las 18:00
      final daysToSunday = (DateTime.sunday - now.weekday + 7) % 7;
      final nextSunday = tz.TZDateTime(
        location,
        now.year,
        now.month,
        now.day,
        18,
        0,
        0,
      ).add(Duration(days: daysToSunday == 0 ? 7 : daysToSunday));

      const androidDetails = AndroidNotificationDetails(
        channelId,
        channelName,
        channelDescription: channelDescription,
        importance: Importance.high,
        priority: Priority.high,
        icon: '@mipmap/ic_launcher',
      );

      final body =
          nextTurnMessage ??
          'Revisa el calendario para coordinar los traslados y el régimen de la semana.';

      await _notificationsPlugin.zonedSchedule(
        id: _custodyReminderId,
        title: '🗓️ Recordatorio de Régimen de Custodia',
        body: body,
        scheduledDate: nextSunday,
        notificationDetails: const NotificationDetails(
          android: androidDetails,
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
        payload: 'calendar',
      );
      debugPrint(
        '[Notifications] Recordatorio de custodia agendado para: $nextSunday',
      );
    } catch (e) {
      debugPrint(
        '[Notifications] Error agendando recordatorio de custodia: $e',
      );
    }
  }

  Future<void> cancelCustodyChangeReminder() async {
    await _notificationsPlugin.cancel(id: _custodyReminderId);
    debugPrint('[Notifications] Recordatorio de custodia cancelado.');
  }
}

final notificationService = NotificationService();
