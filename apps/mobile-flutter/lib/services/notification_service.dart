import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  bool _isInitialized = false;

  static const String channelId = 'coparenting_important';
  static const String channelName = 'Alertas CoParenting MX';
  static const String channelDescription =
      'Notificaciones prioritarias de gastos, acuerdos, eventos y salud familiar';

  Future<void> init() async {
    if (_isInitialized) return;

    try {
      const androidInitSettings =
          AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinInitSettings = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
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
        },
      );

      // Crear canal en Android
      final androidPlatform = _notificationsPlugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();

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

        // Solicitar permisos en Android 13+
        await androidPlatform.requestNotificationsPermission();
      }

      _isInitialized = true;
      debugPrint('NotificationService inicializado correctamente.');
    } catch (e) {
      debugPrint('Error inicializando NotificationService: $e');
    }
  }

  Future<void> showNotification({
    required String title,
    required String body,
    String? payload,
    int? id,
  }) async {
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
      body: '$paidBy registró: $description por \$${amount.toStringAsFixed(2)} MXN',
      payload: 'expenses',
    );
  }

  Future<void> showEventNotification({
    required String title,
    required String date,
    String? location,
  }) async {
    final locStr = location != null && location.isNotEmpty ? ' en $location' : '';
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
      body: '$author compartió: $content',
      payload: 'diary',
    );
  }
}

final notificationService = NotificationService();
