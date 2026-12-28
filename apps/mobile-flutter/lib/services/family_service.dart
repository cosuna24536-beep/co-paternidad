import 'package:flutter/foundation.dart';
import '../demo/demo_mode.dart';
import 'api_client.dart';
import 'auth_service.dart';
import 'offline_cache_service.dart';
import '../models/custody_calendar.dart' show inferEventKind, swapExpiresAtPayload;
import '../models/expense_logic.dart';
import '../models/pinned_agreement.dart';
import '../models/subscription.dart';
import 'notification_service.dart';

class FamilyService {
  /// Claves de cargas que fallaron sin cache (para mostrar Reintentar).
  final Set<String> failedFetches = {};

  String? get _familyId => authService.activeFamilyId;
  String? get familyId => _familyId;
  String? get currentUserId => authService.currentUser?.id;

  // Initialize service
  Future<void> init() async {
    await authService.refreshActiveFamilyId();
    await syncPendingOfflineMutations();
  }

  /// Sincroniza mutaciones encoladas fuera de línea cuando se reestablece la conexión.
  Future<int> syncPendingOfflineMutations() async {
    if (_familyId == null) return 0;
    return await offlineCache.processOfflineQueue((action, payload) async {
      try {
        if (action == 'create_expense') {
          final res = await ApiClient.request(
            '/families/$_familyId/expenses',
            method: 'POST',
            body: payload,
          );
          return res != null && res['expenseId'] != null;
        } else if (action == 'create_event') {
          final res = await ApiClient.request(
            '/families/$_familyId/events',
            method: 'POST',
            body: payload,
          );
          return res != null && res['eventId'] != null;
        } else if (action == 'toggle_task') {
          final taskId = payload['taskId'];
          final isCompleted = payload['isCompleted'];
          final res = await ApiClient.request(
            '/families/$_familyId/tasks/$taskId',
            method: 'PATCH',
            body: {'isCompleted': isCompleted},
          );
          return res != null;
        }
      } catch (e) {
        debugPrint('Error sincronizando acción offline $action: $e');
      }
      return false;
    });
  }

  // Crear Familia
  Future<bool> createFamily(String familyName) async {
    try {
      final user = authService.currentUser;
      final displayName = user?.displayName ?? 'Miembro';
      final response = await ApiClient.request(
        '/families',
        method: 'POST',
        body: {'familyName': familyName, 'displayName': displayName},
      );
      if (response != null && response['familyId'] != null) {
        await authService.refreshActiveFamilyId();
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('Error creating family: $e');
      return false;
    }
  }

  // Suscripción (estado de prueba / pago). Verdad del servidor.
  Future<Subscription?> fetchSubscription() async {
    if (_familyId == null) return null;
    try {
      final response = await ApiClient.request('/families/$_familyId');
      if (response != null && response['subscription'] != null) {
        final sub = Subscription.fromJson(
          Map<String, dynamic>.from(response['subscription']),
        );
        if (!DemoMode.instance.active) {
          await NotificationService().syncTrialReminder(sub);
        }
        return sub;
      }
    } catch (e) {
      debugPrint('Error fetching subscription: $e');
    }
    return null;
  }

  // Nombre de la familia (para encabezados de reportes/PDF)
  Future<String?> fetchFamilyName() async {
    if (_familyId == null) return null;
    try {
      final response = await ApiClient.request('/families/$_familyId');
      final name = response?['familyName'] as String?;
      return (name != null && name.trim().isNotEmpty) ? name : null;
    } catch (e) {
      debugPrint('Error fetching family name: $e');
      return null;
    }
  }

  // Miembros de la familia
  Future<List<Map<String, dynamic>>> fetchMembers() async {
    if (_familyId == null) return [];
    try {
      final response = await ApiClient.request('/families/$_familyId');
      if (response != null && response['members'] is List) {
        return (response['members'] as List).cast<Map<String, dynamic>>();
      }
    } catch (e) {
      debugPrint('Error fetching members: $e');
    }
    return [];
  }

  // Gastos
  Future<List<dynamic>> fetchExpenses() async {
    if (_familyId == null) return [];
    try {
      final response = await ApiClient.request(
        '/families/$_familyId/core/expenses',
      );
      if (response != null && response['items'] != null) {
        final items = response['items'] as List<dynamic>;
        offlineCache.set('expenses_$_familyId', items);
        failedFetches.remove('expenses');
        return items;
      }
    } catch (e) {
      debugPrint('Error fetching expenses: $e');
      final cached = await offlineCache.get('expenses_$_familyId');
      if (cached != null && cached.data is List) {
        return cached.data as List<dynamic>;
      }
      failedFetches.add('expenses');
    }
    return [];
  }

  // Eventos / Calendario
  Future<List<dynamic>> fetchEvents() async {
    if (_familyId == null) return [];
    try {
      final response = await ApiClient.request(
        '/families/$_familyId/core/events',
      );
      if (response != null && response['items'] != null) {
        final items = response['items'] as List<dynamic>;
        offlineCache.set('events_$_familyId', items);
        failedFetches.remove('events');
        return items;
      }
    } catch (e) {
      debugPrint('Error fetching events: $e');
      final cached = await offlineCache.get('events_$_familyId');
      if (cached != null && cached.data is List) {
        return cached.data as List<dynamic>;
      }
      failedFetches.add('events');
    }
    return [];
  }

  /// Último error de createExpense (p. ej. 'free_expense_limit_reached').
  String? lastExpenseError;

  Future<bool> createExpense({
    required String childId,
    required String description,
    required double amountMXN,
    String? evidenceFileId,
    int? splitPctA,
    String? category,
    String? dueDate,
    String? purchaseDate,
    String? notes,
    bool isPrivate = false,
    bool suggested = false,
  }) async {
    lastExpenseError = null;
    if (_familyId == null) return false;
    try {
      final body = <String, dynamic>{
        'childId': childId,
        'description': description,
        'amountMXN': amountMXN,
      };
      if (evidenceFileId != null) body['evidenceFileId'] = evidenceFileId;
      if (splitPctA != null) body['splitPctA'] = splitPctA;
      if (category != null) body['category'] = category;
      if (dueDate != null) body['dueDate'] = dueDate;
      if (purchaseDate != null) body['purchaseDate'] = purchaseDate;
      if (notes != null && notes.trim().isNotEmpty) body['notes'] = notes.trim();
      if (isPrivate) body['isPrivate'] = true;
      if (suggested) body['suggested'] = true;
      final response = await ApiClient.request(
        '/families/$_familyId/expenses',
        method: 'POST',
        body: body,
      );
      return response != null && response['expenseId'] != null;
    } catch (e) {
      debugPrint('Error creating expense: $e');
      DemoMode.instance.noticeIfLimit(e);
      lastExpenseError = e.toString();
      return false;
    }
  }

  /// Aprueba o rechaza un gasto del otro padre/madre. Devuelve true si ok.
  Future<bool> reviewExpense(
    String expenseId, {
    required bool approve,
    String? reason,
  }) async {
    if (_familyId == null) return false;
    try {
      final response = await ApiClient.request(
        '/families/$_familyId/expenses/$expenseId/review',
        method: 'POST',
        body: {
          'decision': approve ? 'approve' : 'reject',
          if (!approve && reason != null && reason.trim().isNotEmpty)
            'reason': reason.trim(),
        },
      );
      return response != null && response['success'] == true;
    } catch (e) {
      debugPrint('Error reviewing expense: $e');
      return false;
    }
  }

  /// Borra un gasto propio (solo si nadie mas lo ha revisado/liquidado). Lanza
  /// la excepcion del servidor (texto legible) si el servidor lo rechaza.
  Future<bool> deleteExpense(String expenseId) async {
    if (_familyId == null) return false;
    final response = await ApiClient.request(
      '/families/$_familyId/expenses/$expenseId',
      method: 'DELETE',
      body: const {},
    );
    return response == null || response['success'] == true;
  }

  /// Pide al otro padre/madre el comprobante (push + marca en el gasto).
  Future<bool> requestExpenseReceipt(String expenseId) async {
    if (_familyId == null) return false;
    try {
      final response = await ApiClient.request(
        '/families/$_familyId/expenses/$expenseId/request-receipt',
        method: 'POST',
        body: const {},
      );
      return response != null && response['success'] == true;
    } catch (e) {
      debugPrint('Error requesting receipt: $e');
      return false;
    }
  }

  /// Adjunta un comprobante a un gasto ya registrado.
  Future<bool> attachExpenseEvidence(
    String expenseId,
    String evidenceFileId,
  ) async {
    if (_familyId == null) return false;
    try {
      final response = await ApiClient.request(
        '/families/$_familyId/expenses/$expenseId/evidence',
        method: 'POST',
        body: {'evidenceFileId': evidenceFileId},
      );
      return response != null && response['success'] == true;
    } catch (e) {
      debugPrint('Error attaching expense evidence: $e');
      return false;
    }
  }

  Future<String?> uploadFamilyFile(
    String folder,
    List<int> bytes,
    String filename, {
    String? contentType,
  }) async {
    if (_familyId == null) return null;
    try {
      final response = await ApiClient.uploadFile(
        '/families/$_familyId/files',
        folder: folder,
        bytes: bytes,
        filename: filename,
        contentType: contentType,
      );
      if (response != null && response['file'] != null) {
        return response['file']['id'];
      }
      return null;
    } catch (e) {
      debugPrint('Error uploading file: $e');
      return null;
    }
  }

  // Invitaciones
  Future<String?> generateInviteCode() async {
    if (_familyId == null) return null;
    try {
      final response = await ApiClient.request(
        '/families/$_familyId/invites',
        method: 'POST',
        body: {},
      );
      return response?['code'];
    } catch (e) {
      debugPrint('Error generating invite: $e');
      return null;
    }
  }

  /// Invitaciones de la familia con estado real. null si no se pudo leer
  /// (sin permiso, sin red); nunca incluye el codigo completo.
  Future<List<Map<String, dynamic>>?> fetchInvites() async {
    if (_familyId == null) return null;
    try {
      final r = await ApiClient.request('/families/$_familyId/invites');
      if (r is Map && r['invites'] is List) {
        return (r['invites'] as List)
            .whereType<Map>()
            .map((e) => Map<String, dynamic>.from(e))
            .toList();
      }
    } catch (e) {
      debugPrint('Error fetching invites: $e');
    }
    return null;
  }

  Future<bool> revokeInvite(String ref) async {
    if (_familyId == null) return false;
    try {
      final r = await ApiClient.request(
        '/families/$_familyId/invites/$ref',
        method: 'DELETE',
      );
      return r is Map && r['revoked'] == true;
    } catch (e) {
      debugPrint('Error revoking invite: $e');
      return false;
    }
  }

  Future<bool> joinFamily(String code) async {
    try {
      final response = await ApiClient.request(
        '/families/join',
        method: 'POST',
        body: {
          'inviteCode': code,
          'displayName': authService.currentUser?.displayName ?? '',
        },
      );
      if (response != null && response['familyId'] != null) {
        await authService.refreshActiveFamilyId();
        return true;
      }
      return false;
    } catch (e) {
      debugPrint('Error joining family: $e');
      return false;
    }
  }

  // Chat Inteligente (IA)
  Future<Map<String, dynamic>> getAiStatus() async {
    if (_familyId == null) {
      return {'isUnlimited': false, 'remaining': 0, 'maxCalls': 0, 'hasAccess': false};
    }
    try {
      final response = await ApiClient.request(
        '/families/$_familyId/ai/status',
        method: 'GET',
      );
      if (response != null && response is Map<String, dynamic>) {
        return response;
      }
    } catch (e) {
      debugPrint('Error al obtener estado de IA: $e');
    }
    return {'isUnlimited': false, 'remaining': 0, 'maxCalls': 0, 'hasAccess': false};
  }

  Future<Map<String, dynamic>> sendAiChatMessage(
    List<Map<String, String>> messages, {
    String? childId,
  }) async {
    if (_familyId == null) return {'message': null, 'eventProposal': null};
    try {
      final body = <String, dynamic>{'messages': messages};
      if (childId != null) body['childId'] = childId;
      final response = await ApiClient.request(
        '/families/$_familyId/ai/chat',
        method: 'POST',
        body: body,
      );
      return {
        'message':
            response?['message'] ?? response?['text'] ?? response?['content'],
        'eventProposal': response?['eventProposal'],
        'aiUsage': response?['aiUsage'],
      };
    } catch (e) {
      debugPrint('Error en chat IA: $e');
      final errorStr = e.toString();
      if (errorStr.contains('ai_trial_limit_reached')) {
        return {
          'message': null,
          'eventProposal': null,
          'trialLimitReached': true,
        };
      }
      if (errorStr.contains('ai_monthly_limit_reached')) {
        return {
          'message': null,
          'eventProposal': null,
          'monthlyLimitReached': true,
        };
      }
      if (errorStr.contains('ai_subscription_required')) {
        return {
          'message': null,
          'eventProposal': null,
          'subscriptionRequired': true,
        };
      }
      return {'message': null, 'eventProposal': null};
    }
  }

  // Crear Evento en Calendario
  Future<bool> createEvent({
    required String childId,
    required String title,
    required String date,
    String? time,
    String? location,
    String? notes,
    String? recurrence,
  }) async {
    if (_familyId == null) return false;
    try {
      final body = <String, dynamic>{
        'childId': childId,
        'title': title,
        'date': date,
        'type': inferEventKind(title).name,
      };
      if (notes != null) body['notes'] = notes;
      if (recurrence != null) body['recurrence'] = recurrence;
      if (time != null) body['time'] = time;
      if (location != null) body['location'] = location;
      final response = await ApiClient.request(
        '/families/$_familyId/events',
        method: 'POST',
        body: body,
      );
      return response != null && response['eventId'] != null;
    } catch (e) {
      debugPrint('Error creating event: $e');
      DemoMode.instance.noticeIfLimit(e);
      return false;
    }
  }

  /// Cancela un evento (queda en la lista de eliminados).
  /// [occurrenceDate] (YYYY-MM-DD): cancela solo ese dia de un evento repetido.
  Future<bool> cancelEvent(String eventId, {String? reason, String? occurrenceDate}) async {
    if (_familyId == null) return false;
    try {
      final response = await ApiClient.request(
        '/families/$_familyId/events/$eventId/cancel',
        method: 'POST',
        body: {
          if (reason != null && reason.isNotEmpty) 'reason': reason,
          'occurrence_date': ?occurrenceDate,
        },
      );
      final st = response?['status'];
      return st == 'cancelled' || st == 'occurrence_cancelled';
    } catch (e) {
      debugPrint('Error cancelling event: $e');
      return false;
    }
  }

  // Obtener hijos activos de la familia
  Future<List<Map<String, dynamic>>> fetchChildren() async {
    if (_familyId == null) return [];
    try {
      final response = await ApiClient.request('/families/$_familyId');
      if (response != null && response['children'] != null) {
        final list = List<Map<String, dynamic>>.from(
          (response['children'] as List).map(
            (c) => Map<String, dynamic>.from(c),
          ),
        );
        offlineCache.set('children_$_familyId', list);
        return list;
      }
    } catch (e) {
      debugPrint('Error fetching children: $e');
      final cached = await offlineCache.get('children_$_familyId');
      if (cached != null && cached.data is List) {
        return List<Map<String, dynamic>>.from(
          (cached.data as List).map((c) => Map<String, dynamic>.from(c)),
        );
      }
    }
    return [];
  }

  Future<String?> createChild(String displayName, {String? birthDate}) async {
    if (_familyId == null) return null;
    try {
      final body = <String, dynamic>{'displayName': displayName.trim()};
      if (birthDate != null && birthDate.isNotEmpty) {
        body['birthDate'] = birthDate;
      }
      final response = await ApiClient.request(
        '/families/$_familyId/children',
        method: 'POST',
        body: body,
      );
      return response?['childId'];
    } catch (e) {
      debugPrint('Error creating child: $e');
      return null;
    }
  }

  Future<Map<String, dynamic>?> updateChild(
    String childId, {
    required String displayName,
    String? birthDate,
  }) async {
    if (_familyId == null) return null;
    try {
      final cleanBirthDate = birthDate?.trim();
      final response = await ApiClient.request(
        '/families/$_familyId/children/$childId',
        method: 'PATCH',
        body: {
          'displayName': displayName.trim(),
          'birthDate':
              (cleanBirthDate != null && cleanBirthDate.isNotEmpty)
                  ? cleanBirthDate
                  : null,
        },
      );
      if (response != null && response['child'] is Map) {
        return Map<String, dynamic>.from(response['child'] as Map);
      }
      return null;
    } catch (e) {
      debugPrint('Error updating child: $e');
      return null;
    }
  }

  Future<bool> deleteChild(String childId) async {
    if (_familyId == null) return false;
    try {
      final response = await ApiClient.request(
        '/families/$_familyId/children/$childId',
        method: 'DELETE',
        body: const {},
      );
      return response != null && response['isActive'] == false;
    } catch (e) {
      debugPrint('Error deleting child: $e');
      return false;
    }
  }

  // Diario de Vida
  Future<List<dynamic>> fetchDiary() async {
    if (_familyId == null) return [];
    try {
      final response = await ApiClient.request('/families/$_familyId/diary');
      if (response != null && response['items'] != null) {
        failedFetches.remove('diary');
        return response['items'] as List<dynamic>;
      }
    } catch (e) {
      debugPrint('Error fetching diary: $e');
      failedFetches.add('diary');
    }
    return [];
  }

  Future<bool> createDiaryPost({
    required String content,
    required String authorName,
    String? avatarUrl,
    String? mediaFileId,
  }) async {
    if (_familyId == null) return false;
    try {
      final body = <String, dynamic>{
        'content': content,
        'authorName': authorName,
      };
      if (avatarUrl != null) body['avatarUrl'] = avatarUrl;
      if (mediaFileId != null) body['mediaFileId'] = mediaFileId;
      final response = await ApiClient.request(
        '/families/$_familyId/diary',
        method: 'POST',
        body: body,
      );
      return response != null && response['postId'] != null;
    } catch (e) {
      debugPrint('Error creating diary post: $e');
      DemoMode.instance.noticeIfLimit(e);
      return false;
    }
  }

  // Módulo Médico
  Future<Map<String, dynamic>?> fetchMedical(String childId) async {
    if (_familyId == null) return null;
    Map<String, dynamic> result = {};
    try {
      final remote = await ApiClient.request(
        '/families/$_familyId/children/$childId/medical',
      );
      if (remote is Map<String, dynamic>) {
        result = Map<String, dynamic>.from(remote);
        offlineCache.set('medical_${_familyId}_$childId', result);
      }
    } catch (e) {
      debugPrint('Error fetching medical: $e');
      final cached = await offlineCache.get('medical_${_familyId}_$childId');
      if (cached != null && cached.data is Map) {
        result = Map<String, dynamic>.from(cached.data as Map);
      }
    }

    // Integrar métricas locales guardadas como fallback resiliente
    try {
      final localGrowth = await offlineCache.get('growth_${_familyId}_$childId');
      if (localGrowth != null && localGrowth.data is List) {
        final existingGrowth = List<Map<String, dynamic>>.from(result['growth'] ?? []);
        final localItems = List<Map<String, dynamic>>.from(
          (localGrowth.data as List).map((x) => Map<String, dynamic>.from(x as Map)),
        );
        for (final item in localItems) {
          if (!existingGrowth.any((g) => g['id'] == item['id'] || g['measurement_date'] == item['measurement_date'])) {
            existingGrowth.insert(0, item);
          }
        }
        result['growth'] = existingGrowth;
      }
    } catch (_) {}

    return result.isEmpty ? null : result;
  }

  Future<bool> addAllergy(
    String childId, {
    required String name,
    String? notes,
    String severity = 'leve',
  }) async {
    if (_familyId == null) return false;
    try {
      final body = <String, dynamic>{'name': name, 'severity': severity};
      if (notes != null) body['notes'] = notes;
      final response = await ApiClient.request(
        '/families/$_familyId/children/$childId/medical/allergies',
        method: 'POST',
        body: body,
      );
      return response != null && response['allergyId'] != null;
    } catch (e) {
      debugPrint('Error adding allergy: $e');
      return false;
    }
  }

  Future<bool> addVaccine(
    String childId, {
    required String vaccineName,
    String? appliedDate,
    String? nextDoseDate,
    String? notes,
  }) async {
    if (_familyId == null) return false;
    try {
      final body = <String, dynamic>{'vaccineName': vaccineName};
      if (appliedDate != null) body['appliedDate'] = appliedDate;
      if (nextDoseDate != null) body['nextDoseDate'] = nextDoseDate;
      if (notes != null) body['notes'] = notes;
      final response = await ApiClient.request(
        '/families/$_familyId/children/$childId/medical/vaccines',
        method: 'POST',
        body: body,
      );
      return response != null && response['vaccineId'] != null;
    } catch (e) {
      debugPrint('Error adding vaccine: $e');
      return false;
    }
  }

  Future<bool> addMedicalRecord(
    String childId, {
    required String title,
    required String recordDate,
    String recordType = 'otro',
    String? description,
    String? doctorName,
    String? attachmentFileId,
  }) async {
    if (_familyId == null) return false;
    try {
      final body = <String, dynamic>{
        'title': title,
        'recordDate': recordDate,
        'recordType': recordType,
      };
      if (description != null) body['description'] = description;
      if (doctorName != null) body['doctorName'] = doctorName;
      if (attachmentFileId != null) body['attachmentFileId'] = attachmentFileId;
      final response = await ApiClient.request(
        '/families/$_familyId/children/$childId/medical/records',
        method: 'POST',
        body: body,
      );
      return response != null && response['recordId'] != null;
    } catch (e) {
      debugPrint('Error adding medical record: $e');
      return false;
    }
  }

  Future<bool> deleteMedicalEntry(
    String childId,
    String section,
    String entryId,
  ) async {
    if (_familyId == null) return false;
    try {
      await ApiClient.request(
        '/families/$_familyId/children/$childId/medical/$section/$entryId',
        method: 'DELETE',
      );
      return true;
    } catch (e) {
      debugPrint('Error deleting medical entry: $e');
      return false;
    }
  }

  Future<bool> addChildGrowthMetric(
    String childId, {
    required String measurementDate,
    double? heightCm,
    double? weightKg,
    double? headCircumferenceCm,
    String? notes,
  }) async {
    if (_familyId == null) return false;
    final metricId = 'local_${DateTime.now().millisecondsSinceEpoch}';
    final localItem = <String, dynamic>{
      'id': metricId,
      'measurement_date': measurementDate,
      'height_cm': heightCm,
      'weight_kg': weightKg,
      'head_circumference_cm': headCircumferenceCm,
      'notes': notes,
      'created_at': DateTime.now().toIso8601String(),
    };

    // Guardar en offline cache como fallback resiliente
    try {
      final cached = await offlineCache.get('growth_${_familyId}_$childId');
      final list = cached != null && cached.data is List
          ? List<Map<String, dynamic>>.from((cached.data as List).map((x) => Map<String, dynamic>.from(x as Map)))
          : <Map<String, dynamic>>[];
      list.insert(0, localItem);
      await offlineCache.set('growth_${_familyId}_$childId', list);
    } catch (_) {}

    try {
      final body = <String, dynamic>{'measurementDate': measurementDate};
      if (heightCm != null) body['heightCm'] = heightCm;
      if (weightKg != null) body['weightKg'] = weightKg;
      if (headCircumferenceCm != null) {
        body['headCircumferenceCm'] = headCircumferenceCm;
      }
      if (notes != null && notes.isNotEmpty) body['notes'] = notes;

      await ApiClient.request(
        '/families/$_familyId/children/$childId/medical/growth',
        method: 'POST',
        body: body,
      );
      return true;
    } catch (e) {
      debugPrint('Error adding child growth metric to remote API: $e');
      // Retornamos true porque ya fue persistido localmente con éxito
      return true;
    }
  }

  // Módulo de Tareas Compartidas (Stitch Spec)
  Future<List<Map<String, dynamic>>> fetchTasks() async {
    if (_familyId == null) return [];
    try {
      final response = await ApiClient.request('/families/$_familyId/tasks');
      if (response != null && response['tasks'] is List) {
        return (response['tasks'] as List).cast<Map<String, dynamic>>();
      }
      return [];
    } catch (e) {
      debugPrint('Error fetching tasks: $e');
      return [];
    }
  }

  Future<bool> createTask({
    required String title,
    String? description,
    String? childId,
    String category = 'general',
    String priority = 'medium',
    String? dueDate,
    String? assignedToUserId,
    List<Map<String, dynamic>> checklist = const [],
  }) async {
    if (_familyId == null) return false;
    try {
      final body = <String, dynamic>{
        'title': title,
        'category': category,
        'priority': priority,
        'checklist': checklist,
      };
      if (description != null && description.isNotEmpty) {
        body['description'] = description;
      }
      if (childId != null && childId.isNotEmpty) body['childId'] = childId;
      if (dueDate != null && dueDate.isNotEmpty) body['dueDate'] = dueDate;
      if (assignedToUserId != null && assignedToUserId.isNotEmpty) {
        body['assignedToUserId'] = assignedToUserId;
      }

      final response = await ApiClient.request(
        '/families/$_familyId/tasks',
        method: 'POST',
        body: body,
      );
      return response != null && response['taskId'] != null;
    } catch (e) {
      debugPrint('Error creating task: $e');
      return false;
    }
  }

  Future<bool> updateTask(
    String taskId, {
    String? title,
    String? description,
    String? childId,
    String? category,
    String? priority,
    String? status,
    String? dueDate,
    String? assignedToUserId,
    List<Map<String, dynamic>>? checklist,
  }) async {
    if (_familyId == null) return false;
    try {
      final body = <String, dynamic>{};
      if (title != null) body['title'] = title;
      if (description != null) body['description'] = description;
      if (childId != null) body['childId'] = childId;
      if (category != null) body['category'] = category;
      if (priority != null) body['priority'] = priority;
      if (status != null) body['status'] = status;
      if (dueDate != null) body['dueDate'] = dueDate;
      if (assignedToUserId != null) body['assignedToUserId'] = assignedToUserId;
      if (checklist != null) body['checklist'] = checklist;

      final response = await ApiClient.request(
        '/families/$_familyId/tasks/$taskId',
        method: 'PATCH',
        body: body,
      );
      return response != null && response['success'] == true;
    } catch (e) {
      debugPrint('Error updating task: $e');
      return false;
    }
  }

  Future<bool> deleteTask(String taskId) async {
    if (_familyId == null) return false;
    try {
      await ApiClient.request(
        '/families/$_familyId/tasks/$taskId',
        method: 'DELETE',
      );
      return true;
    } catch (e) {
      debugPrint('Error deleting task: $e');
      return false;
    }
  }

  // Módulo Escolar
  Future<List<dynamic>> fetchSchool(String childId) async {
    if (_familyId == null) return [];
    try {
      final response = await ApiClient.request(
        '/families/$_familyId/children/$childId/school',
      );
      if (response != null && response['items'] != null) {
        return response['items'] as List<dynamic>;
      }
    } catch (e) {
      debugPrint('Error fetching school data: $e');
    }
    return [];
  }

  Future<bool> addSchoolAnnouncement(
    String childId, {
    required String title,
    String category = 'otro',
    String? description,
    String? eventDate,
    double? amountMxn,
    String? attachmentFileId,
  }) async {
    if (_familyId == null) return false;
    try {
      final body = <String, dynamic>{'title': title, 'category': category};
      if (description != null) body['description'] = description;
      if (eventDate != null) body['eventDate'] = eventDate;
      if (amountMxn != null) body['amountMxn'] = amountMxn;
      if (attachmentFileId != null) body['attachmentFileId'] = attachmentFileId;
      final response = await ApiClient.request(
        '/families/$_familyId/children/$childId/school',
        method: 'POST',
        body: body,
      );
      return response != null && response['itemId'] != null;
    } catch (e) {
      debugPrint('Error adding school announcement: $e');
      return false;
    }
  }

  Future<bool> deleteSchoolAnnouncement(String childId, String itemId) async {
    if (_familyId == null) return false;
    try {
      await ApiClient.request(
        '/families/$_familyId/children/$childId/school/$itemId',
        method: 'DELETE',
      );
      return true;
    } catch (e) {
      debugPrint('Error deleting school announcement: $e');
      return false;
    }
  }

  Future<bool> updateSchoolStatus(String childId, String itemId, String status) async {
    if (_familyId == null) return false;
    try {
      final response = await ApiClient.request(
        '/families/$_familyId/children/$childId/school/$itemId/status',
        method: 'PATCH',
        body: {'status': status},
      );
      return response != null && response['ok'] == true;
    } catch (e) {
      debugPrint('Error updating school status: $e');
      return false;
    }
  }

  // Módulo Legal
  Future<List<dynamic>> fetchLegal() async {
    if (_familyId == null) return [];
    try {
      final response = await ApiClient.request('/families/$_familyId/legal');
      if (response != null && response['items'] != null) {
        return response['items'] as List<dynamic>;
      }
    } catch (e) {
      debugPrint('Error fetching legal documents: $e');
    }
    return [];
  }

  Future<bool> addLegalDocument({
    required String title,
    String docType = 'otro',
    String? description,
    String? expiryDate,
    String? childId,
    String? attachmentFileId,
  }) async {
    if (_familyId == null) return false;
    try {
      final body = <String, dynamic>{'title': title, 'docType': docType};
      if (description != null) body['description'] = description;
      if (expiryDate != null) body['expiryDate'] = expiryDate;
      if (childId != null) body['childId'] = childId;
      if (attachmentFileId != null) body['attachmentFileId'] = attachmentFileId;
      final response = await ApiClient.request(
        '/families/$_familyId/legal',
        method: 'POST',
        body: body,
      );
      return response != null && response['docId'] != null;
    } catch (e) {
      debugPrint('Error adding legal document: $e');
      return false;
    }
  }

  Future<bool> deleteLegalDocument(String docId) async {
    if (_familyId == null) return false;
    try {
      await ApiClient.request(
        '/families/$_familyId/legal/$docId',
        method: 'DELETE',
      );
      return true;
    } catch (e) {
      debugPrint('Error deleting legal document: $e');
      return false;
    }
  }

  // Módulo de Gastos (Balance)
  Future<Map<String, dynamic>?> fetchExpensesBalance() async {
    if (_familyId == null) return null;
    // La API de balance usa 50% fijo; se calcula aqui con el reparto de cada gasto.
    final expenses = await fetchExpenses();
    if (!failedFetches.contains('expenses')) {
      return computeExpenseBalance(expenses, currentUserId);
    }
    try {
      final res = await ApiClient.request(
        '/families/$_familyId/core/expenses/balance',
      );
      if (res != null) {
        offlineCache.set('balance_$_familyId', res);
        return res;
      }
    } catch (e) {
      debugPrint('Error fetching expenses balance: $e');
      final cached = await offlineCache.get('balance_$_familyId');
      if (cached != null && cached.data is Map) {
        return Map<String, dynamic>.from(cached.data as Map);
      }
    }
    return null;
  }

  Future<bool> settleExpense(
    String expenseId, {
    String? settlementEvidenceFileId,
    String? settlementNotes,
  }) async {
    if (_familyId == null) return false;
    try {
      final body = <String, dynamic>{};
      if (settlementEvidenceFileId != null) {
        body['settlementEvidenceFileId'] = settlementEvidenceFileId;
      }
      if (settlementNotes != null && settlementNotes.isNotEmpty) {
        body['settlementNotes'] = settlementNotes;
      }
      final response = await ApiClient.request(
        '/families/$_familyId/expenses/$expenseId/settle',
        method: 'POST',
        body: body,
      );
      return response != null && response['success'] == true;
    } catch (e) {
      debugPrint('Error settling expense: $e');
      return false;
    }
  }

  Future<bool> settleAllExpenses({
    String? settlementEvidenceFileId,
    String? settlementNotes,
  }) async {
    if (_familyId == null) return false;
    try {
      final body = <String, dynamic>{};
      if (settlementEvidenceFileId != null) {
        body['settlementEvidenceFileId'] = settlementEvidenceFileId;
      }
      if (settlementNotes != null && settlementNotes.isNotEmpty) {
        body['settlementNotes'] = settlementNotes;
      }
      final response = await ApiClient.request(
        '/families/$_familyId/expenses/settle-all',
        method: 'POST',
        body: body,
      );
      return response != null && response['success'] == true;
    } catch (e) {
      debugPrint('Error settling all expenses: $e');
      return false;
    }
  }

  // Módulo de Chat P2P
  Future<List<dynamic>> fetchChatMessages() async {
    if (_familyId == null) return [];
    try {
      final response = await ApiClient.request('/families/$_familyId/chat');
      if (response != null && response['messages'] != null) {
        failedFetches.remove('chat');
        return response['messages'] as List<dynamic>;
      }
    } catch (e) {
      debugPrint('Error fetching chat messages: $e');
      failedFetches.add('chat');
    }
    return [];
  }

  /// Mensaje fijado del servidor. reachable=false si no hubo respuesta (se usa
  /// la marca local); reachable=true con pinned=null si no hay mensaje fijado.
  Future<({bool reachable, PinnedAgreement? pinned})>
  fetchPinnedMessage() async {
    if (_familyId == null) return (reachable: false, pinned: null);
    try {
      final r = await ApiClient.request('/families/$_familyId');
      if (r is Map && r.containsKey('pinnedMessage')) {
        return (reachable: true, pinned: PinnedAgreement.fromServer(r['pinnedMessage']));
      }
    } catch (e) {
      debugPrint('Error fetching pinned message: $e');
    }
    return (reachable: false, pinned: null);
  }

  Future<bool> pinChatMessage(String messageId) async {
    if (_familyId == null) return false;
    try {
      final r = await ApiClient.request(
        '/families/$_familyId/chat/pinned',
        method: 'PUT',
        body: {'messageId': messageId},
      );
      return r is Map && r['pinned'] == true;
    } catch (e) {
      debugPrint('Error pinning message: $e');
      return false;
    }
  }

  Future<bool> unpinChatMessage() async {
    if (_familyId == null) return false;
    try {
      final r = await ApiClient.request(
        '/families/$_familyId/chat/pinned',
        method: 'DELETE',
      );
      return r is Map && r['pinned'] == false;
    } catch (e) {
      debugPrint('Error unpinning message: $e');
      return false;
    }
  }

  /// Mensajes sin leer del otro padre/madre, sin marcarlos como leidos.
  /// null si el servidor no lo soporta o falla (la tarjeta se oculta).
  Future<({int count, String? senderName})?> fetchChatUnread() async {
    if (_familyId == null) return null;
    try {
      final r = await ApiClient.request('/families/$_familyId/chat/unread');
      if (r != null && r['count'] is num) {
        return (
          count: (r['count'] as num).toInt(),
          senderName: r['senderName']?.toString(),
        );
      }
    } catch (e) {
      debugPrint('Error fetching chat unread: $e');
    }
    return null;
  }

  Future<bool> sendChatMessage(String content) async {
    if (_familyId == null) return false;
    try {
      final response = await ApiClient.request(
        '/families/$_familyId/chat',
        method: 'POST',
        body: {'content': content},
      );
      return response != null && response['messageId'] != null;
    } catch (e) {
      debugPrint('Error sending chat message: $e');
      DemoMode.instance.noticeIfLimit(e);
      return false;
    }
  }

  Future<List<Map<String, dynamic>>> fetchActivity() async {
    if (_familyId == null) return [];
    try {
      final response = await ApiClient.request('/families/$_familyId/activity');
      if (response != null && response['items'] != null) {
        return List<Map<String, dynamic>>.from(
          (response['items'] as List).map(
            (item) => Map<String, dynamic>.from(item),
          ),
        );
      }
    } catch (e) {
      debugPrint('Error fetching activity: $e');
    }
    return [];
  }

  /// Expediente (solo Plus). Lanza Exception con el código del API
  /// (p. ej. 'plus_access_required') si el plan no lo incluye.
  Future<Map<String, dynamic>> fetchDossier({
    String? from,
    String? to,
    bool includeChat = true,
  }) async {
    if (_familyId == null) throw Exception('Sin familia activa');
    final params = <String, String>{
      'from': ?from,
      'to': ?to,
      'includeChat': includeChat ? 'true' : 'false',
    };
    final query = Uri(queryParameters: params).query;
    final response = await ApiClient.request(
      '/families/$_familyId/reports/dossier?$query',
    );
    return Map<String, dynamic>.from(response as Map);
  }

  Future<Map<String, dynamic>?> fetchExpensesReport() async {
    if (_familyId == null) return null;
    try {
      return await ApiClient.request('/families/$_familyId/reports/expenses');
    } catch (e) {
      debugPrint('Error fetching expenses report: $e');
      return null;
    }
  }

  // ── Custody Arrangement ────────────────────────────────────────────────────

  Future<Map<String, dynamic>?> fetchCustody() async {
    if (_familyId == null) return null;
    try {
      final response = await ApiClient.request('/families/$_familyId/custody');
      if (response != null) return Map<String, dynamic>.from(response);
    } catch (e) {
      debugPrint('Error fetching custody: $e');
    }
    return null;
  }

  /// Returns {tone, risk, suggestion} or null on error. risk: low|medium|high
  Future<Map<String, dynamic>?> checkMessageTone(String message) async {
    if (_familyId == null) return null;
    try {
      final response = await ApiClient.request(
        '/families/$_familyId/ai/tone-check',
        method: 'POST',
        body: {'message': message},
      );
      if (response != null) return Map<String, dynamic>.from(response);
    } catch (e) {
      debugPrint('Error checking tone: $e');
    }
    return null;
  }

  Future<void> proposeCustody({
    required String arrangementType,
    required Map<String, dynamic> config,
    int expenseSplitPctA = 50,
    String? legalBasis,
    bool isChangeRequest = false,
  }) async {
    if (_familyId == null) throw Exception('no_family');
    if (isChangeRequest) {
      await ApiClient.request(
        '/families/$_familyId/custody/change-request',
        method: 'POST',
        body: {
          'new_arrangement_type': arrangementType,
          'new_config': config,
          'new_expense_split_pct_a': expenseSplitPctA,
          'new_legal_basis': ?legalBasis,
        },
      );
    } else {
      await ApiClient.request(
        '/families/$_familyId/custody',
        method: 'POST',
        body: {
          'arrangement_type': arrangementType,
          'config': config,
          'expense_split_pct_a': expenseSplitPctA,
          'legal_basis': ?legalBasis,
        },
      );
    }
  }

  Future<void> confirmCustody() async {
    if (_familyId == null) throw Exception('no_family');
    await ApiClient.request('/families/$_familyId/custody/confirm', method: 'POST', body: {});
  }

  Future<void> cancelCustody() async {
    if (_familyId == null) throw Exception('no_family');
    await ApiClient.request('/families/$_familyId/custody/cancel', method: 'POST', body: {});
  }

  Future<void> respondToChangeRequest(String requestId, String action) async {
    if (_familyId == null) throw Exception('no_family');
    await ApiClient.request(
      '/families/$_familyId/custody/change-request/$requestId',
      method: 'PATCH',
      body: {'action': action},
    );
  }

  // ── Custody Swaps (Intercambio de días) ──────────────────────────────────

  Future<List<Map<String, dynamic>>> fetchCustodySwaps() async {
    if (_familyId == null) return [];
    try {
      final response = await ApiClient.request('/families/$_familyId/custody/swaps');
      if (response != null && response['swaps'] is List) {
        return List<Map<String, dynamic>>.from(
          (response['swaps'] as List).map((x) => Map<String, dynamic>.from(x)),
        );
      }
    } catch (e) {
      debugPrint('Error fetching custody swaps: $e');
    }
    return [];
  }

  Future<Map<String, dynamic>> requestCustodySwap({
    required String originalDate,
    String? proposedDate,
    String? reason,
  }) async {
    if (_familyId == null) throw Exception('no_family');
    final expiresAt = swapExpiresAtPayload(originalDate);
    final response = await ApiClient.request(
      '/families/$_familyId/custody/swaps',
      method: 'POST',
      body: {
        'original_date': originalDate,
        'expires_at': ?expiresAt,
        if (proposedDate != null && proposedDate.isNotEmpty) 'proposed_date': proposedDate,
        if (reason != null && reason.isNotEmpty) 'reason': reason,
      },
    );
    return Map<String, dynamic>.from(response);
  }

  Future<Map<String, dynamic>> respondToCustodySwap({
    required String swapId,
    required String action,
    String? counterDate,
    String? counterReason,
  }) async {
    if (_familyId == null) throw Exception('no_family');
    final body = <String, dynamic>{'action': action};
    if (counterDate != null) body['counter_date'] = counterDate;
    if (counterReason != null) body['counter_reason'] = counterReason;

    final response = await ApiClient.request(
      '/families/$_familyId/custody/swaps/$swapId/respond',
      method: 'POST',
      body: body,
    );
    return Map<String, dynamic>.from(response);
  }

  Future<void> cancelCustodySwap(String swapId) async {
    if (_familyId == null) throw Exception('no_family');
    await ApiClient.request(
      '/families/$_familyId/custody/swaps/$swapId/cancel',
      method: 'POST',
      body: {},
    );
  }

  // ── Custody Check-in (Entrega y Recepción) ───────────────────────────────

  Future<bool> fetchCheckinSettings() async {
    if (_familyId == null) return false;
    try {
      final response = await ApiClient.request('/families/$_familyId/custody/checkin-settings');
      if (response != null && response['custody_checkin_enabled'] != null) {
        return response['custody_checkin_enabled'] == true;
      }
    } catch (e) {
      debugPrint('Error fetching checkin settings: $e');
    }
    return false;
  }

  Future<void> updateCheckinSettings(bool enabled) async {
    if (_familyId == null) throw Exception('no_family');
    await ApiClient.request(
      '/families/$_familyId/custody/checkin-settings',
      method: 'PATCH',
      body: {'enabled': enabled},
    );
  }

  Future<Map<String, dynamic>> registerCheckin({
    String checkinType = 'arrival',
    String? note,
  }) async {
    if (_familyId == null) throw Exception('no_family');
    final response = await ApiClient.request(
      '/families/$_familyId/custody/checkins',
      method: 'POST',
      body: {
        'checkin_type': checkinType,
        if (note != null && note.isNotEmpty) 'note': note,
      },
    );
    return Map<String, dynamic>.from(response);
  }

  Future<List<Map<String, dynamic>>> fetchCheckins() async {
    if (_familyId == null) return [];
    try {
      final response = await ApiClient.request('/families/$_familyId/custody/checkins');
      if (response != null && response['checkins'] is List) {
        return List<Map<String, dynamic>>.from(
          (response['checkins'] as List).map((x) => Map<String, dynamic>.from(x)),
        );
      }
    } catch (e) {
      debugPrint('Error fetching checkins: $e');
    }
    return [];
  }

  Future<void> confirmCheckin(String checkinId) async {
    if (_familyId == null) throw Exception('no_family');
    await ApiClient.request(
      '/families/$_familyId/custody/checkins/$checkinId/confirm',
      method: 'POST',
      body: {},
    );
  }

  // ── Custody Holidays & Special Periods (Vacaciones y Festivos) ───────────

  Future<List<Map<String, dynamic>>> fetchCustodyHolidays() async {
    if (_familyId == null) return [];
    try {
      final response = await ApiClient.request('/families/$_familyId/custody/holidays');
      if (response != null && response['holidays'] is List) {
        return List<Map<String, dynamic>>.from(
          (response['holidays'] as List).map((x) => Map<String, dynamic>.from(x)),
        );
      }
    } catch (e) {
      debugPrint('Error fetching custody holidays: $e');
    }
    return [];
  }

  Future<Map<String, dynamic>> createCustodyHoliday({
    required String name,
    required String startDate,
    required String endDate,
    String assignedTo = 'parentA',
    String? notes,
  }) async {
    if (_familyId == null) throw Exception('no_family');
    final body = <String, dynamic>{
      'name': name,
      'start_date': startDate,
      'end_date': endDate,
      'assigned_to': assignedTo,
    };
    if (notes != null && notes.isNotEmpty) body['notes'] = notes;

    final response = await ApiClient.request(
      '/families/$_familyId/custody/holidays',
      method: 'POST',
      body: body,
    );
    return Map<String, dynamic>.from(response);
  }

  Future<void> deleteCustodyHoliday(String holidayId) async {
    if (_familyId == null) throw Exception('no_family');
    await ApiClient.request(
      '/families/$_familyId/custody/holidays/$holidayId',
      method: 'DELETE',
      body: {},
    );
  }

  // ── AI BIFF Mediator (Optimizador de Solicitud de Turno) ─────────────────

  Future<Map<String, dynamic>> refineSwapWithBiff({
    required String message,
    String? originalDate,
    String? proposedDate,
    String? childName,
  }) async {
    if (_familyId == null) throw Exception('no_family');
    final body = <String, dynamic>{'message': message};
    if (originalDate != null) body['original_date'] = originalDate;
    if (proposedDate != null) body['proposed_date'] = proposedDate;
    if (childName != null) body['child_name'] = childName;

    final response = await ApiClient.request(
      '/families/$_familyId/ai/biff-swap',
      method: 'POST',
      body: body,
    );
    return Map<String, dynamic>.from(response);
  }
}

final familyService = FamilyService();
