import 'api_client.dart';
import 'auth_service.dart';
import '../models/subscription.dart';

class FamilyService {
  String? get _familyId => authService.activeFamilyId;
  String? get familyId => _familyId;

  // Initialize service
  Future<void> init() async {
    await authService.refreshActiveFamilyId();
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
      print('Error creating family: $e');
      return false;
    }
  }

  // Suscripción (estado de prueba / pago). Verdad del servidor.
  Future<Subscription?> fetchSubscription() async {
    if (_familyId == null) return null;
    try {
      final response = await ApiClient.request('/families/$_familyId');
      if (response != null && response['subscription'] != null) {
        return Subscription.fromJson(
          Map<String, dynamic>.from(response['subscription']),
        );
      }
    } catch (e) {
      print('Error fetching subscription: $e');
    }
    return null;
  }

  // Gastos
  Future<List<dynamic>> fetchExpenses() async {
    if (_familyId == null) return [];
    try {
      final response = await ApiClient.request(
        '/families/$_familyId/core/expenses',
      );
      if (response != null && response['items'] != null) {
        return response['items'] as List<dynamic>;
      }
    } catch (e) {
      print('Error fetching expenses: $e');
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
        return response['items'] as List<dynamic>;
      }
    } catch (e) {
      print('Error fetching events: $e');
    }
    return [];
  }

  Future<bool> createExpense({
    required String childId,
    required String description,
    required double amountMXN,
    String? evidenceFileId,
  }) async {
    if (_familyId == null) return false;
    try {
      final response = await ApiClient.request(
        '/families/$_familyId/expenses',
        method: 'POST',
        body: {
          'childId': childId,
          'description': description,
          'amountMXN': amountMXN,
          'evidenceFileId': ?evidenceFileId,
        },
      );
      return response != null && response['expenseId'] != null;
    } catch (e) {
      print('Error creating expense: $e');
      return false;
    }
  }

  Future<String?> uploadFamilyFile(
    String folder,
    List<int> bytes,
    String filename,
  ) async {
    if (_familyId == null) return null;
    try {
      final response = await ApiClient.uploadFile(
        '/families/$_familyId/files',
        folder: folder,
        bytes: bytes,
        filename: filename,
      );
      if (response != null && response['file'] != null) {
        return response['file']['id'];
      }
      return null;
    } catch (e) {
      print('Error uploading file: $e');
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
        body:
            {}, // Podría requerir role u origin, enviar vacío por defecto si el backend lo permite
      );
      return response?['code'];
    } catch (e) {
      print('Error generating invite: $e');
      return null;
    }
  }

  Future<bool> joinFamily(String code) async {
    try {
      final response = await ApiClient.request(
        '/families/join',
        method: 'POST',
        body: {'code': code},
      );
      if (response != null && response['familyId'] != null) {
        await authService.refreshActiveFamilyId();
        return true;
      }
      return false;
    } catch (e) {
      print('Error joining family: $e');
      return false;
    }
  }

  // Chat Inteligente (IA)
  Future<Map<String, dynamic>> sendAiChatMessage(
    List<Map<String, String>> messages, {
    String? childId,
  }) async {
    if (_familyId == null) return {'message': null, 'eventProposal': null};
    try {
      final response = await ApiClient.request(
        '/families/$_familyId/ai/chat',
        method: 'POST',
        body: {'childId': ?childId, 'messages': messages},
      );
      return {
        'message':
            response?['message'] ?? response?['text'] ?? response?['content'],
        'eventProposal': response?['eventProposal'],
      };
    } catch (e) {
      print('Error en chat IA: $e');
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
  }) async {
    if (_familyId == null) return false;
    try {
      final response = await ApiClient.request(
        '/families/$_familyId/events',
        method: 'POST',
        body: {
          'childId': childId,
          'title': title,
          'date': date,
          'time': ?time,
          'location': ?location,
        },
      );
      return response != null && response['eventId'] != null;
    } catch (e) {
      print('Error creating event: $e');
      return false;
    }
  }

  // Obtener hijos activos de la familia
  Future<List<Map<String, dynamic>>> fetchChildren() async {
    if (_familyId == null) return [];
    try {
      final response = await ApiClient.request('/families/$_familyId');
      if (response != null && response['children'] != null) {
        return List<Map<String, dynamic>>.from(
          (response['children'] as List).map(
            (c) => Map<String, dynamic>.from(c),
          ),
        );
      }
    } catch (e) {
      print('Error fetching children: $e');
    }
    return [];
  }

  // Diario de Vida
  Future<List<dynamic>> fetchDiary() async {
    if (_familyId == null) return [];
    try {
      final response = await ApiClient.request('/families/$_familyId/diary');
      if (response != null && response['items'] != null) {
        return response['items'] as List<dynamic>;
      }
    } catch (e) {
      print('Error fetching diary: $e');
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
      final response = await ApiClient.request(
        '/families/$_familyId/diary',
        method: 'POST',
        body: {
          'content': content,
          'authorName': authorName,
          if (avatarUrl != null) 'avatarUrl': avatarUrl,
          if (mediaFileId != null) 'mediaFileId': mediaFileId,
        },
      );
      return response != null && response['postId'] != null;
    } catch (e) {
      print('Error creating diary post: $e');
      return false;
    }
  }

  // Módulo Médico
  Future<Map<String, dynamic>?> fetchMedical(String childId) async {
    if (_familyId == null) return null;
    try {
      return await ApiClient.request(
        '/families/$_familyId/children/$childId/medical',
      );
    } catch (e) {
      print('Error fetching medical: $e');
      return null;
    }
  }

  Future<bool> addAllergy(
    String childId, {
    required String name,
    String? notes,
    String severity = 'leve',
  }) async {
    if (_familyId == null) return false;
    try {
      final response = await ApiClient.request(
        '/families/$_familyId/children/$childId/medical/allergies',
        method: 'POST',
        body: {'name': name, 'notes': ?notes, 'severity': severity},
      );
      return response != null && response['allergyId'] != null;
    } catch (e) {
      print('Error adding allergy: $e');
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
      final response = await ApiClient.request(
        '/families/$_familyId/children/$childId/medical/vaccines',
        method: 'POST',
        body: {
          'vaccineName': vaccineName,
          'appliedDate': ?appliedDate,
          'nextDoseDate': ?nextDoseDate,
          'notes': ?notes,
        },
      );
      return response != null && response['vaccineId'] != null;
    } catch (e) {
      print('Error adding vaccine: $e');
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
  }) async {
    if (_familyId == null) return false;
    try {
      final response = await ApiClient.request(
        '/families/$_familyId/children/$childId/medical/records',
        method: 'POST',
        body: {
          'title': title,
          'recordDate': recordDate,
          'recordType': recordType,
          'description': ?description,
          'doctorName': ?doctorName,
        },
      );
      return response != null && response['recordId'] != null;
    } catch (e) {
      print('Error adding medical record: $e');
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
      print('Error deleting medical entry: $e');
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
      print('Error fetching school data: $e');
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
  }) async {
    if (_familyId == null) return false;
    try {
      final response = await ApiClient.request(
        '/families/$_familyId/children/$childId/school',
        method: 'POST',
        body: {
          'title': title,
          'category': category,
          'description': ?description,
          'eventDate': ?eventDate,
          'amountMxn': ?amountMxn,
        },
      );
      return response != null && response['itemId'] != null;
    } catch (e) {
      print('Error adding school announcement: $e');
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
      print('Error deleting school announcement: $e');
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
      print('Error fetching legal documents: $e');
    }
    return [];
  }

  Future<bool> addLegalDocument({
    required String title,
    String docType = 'otro',
    String? description,
    String? expiryDate,
    String? childId,
  }) async {
    if (_familyId == null) return false;
    try {
      final response = await ApiClient.request(
        '/families/$_familyId/legal',
        method: 'POST',
        body: {
          'title': title,
          'docType': docType,
          'description': ?description,
          'expiryDate': ?expiryDate,
          'childId': ?childId,
        },
      );
      return response != null && response['docId'] != null;
    } catch (e) {
      print('Error adding legal document: $e');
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
      print('Error deleting legal document: $e');
      return false;
    }
  }

  // Módulo de Gastos (Balance)
  Future<Map<String, dynamic>?> fetchExpensesBalance() async {
    if (_familyId == null) return null;
    try {
      return await ApiClient.request(
        '/families/$_familyId/core/expenses/balance',
      );
    } catch (e) {
      print('Error fetching expenses balance: $e');
      return null;
    }
  }

  // Módulo de Chat P2P
  Future<List<dynamic>> fetchChatMessages() async {
    if (_familyId == null) return [];
    try {
      final response = await ApiClient.request('/families/$_familyId/chat');
      if (response != null && response['messages'] != null) {
        return response['messages'] as List<dynamic>;
      }
    } catch (e) {
      print('Error fetching chat messages: $e');
    }
    return [];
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
      print('Error sending chat message: $e');
      return false;
    }
  }
}

final familyService = FamilyService();
