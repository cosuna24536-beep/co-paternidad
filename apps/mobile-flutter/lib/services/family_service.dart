import 'api_client.dart';
import 'auth_service.dart';

class FamilyService {
  String? get _familyId => authService.activeFamilyId;

  // Crear Familia
  Future<bool> createFamily(String familyName) async {
    try {
      final user = authService.currentUser;
      final displayName = user?.displayName ?? 'Miembro';
      final response = await ApiClient.request(
        '/families',
        method: 'POST',
        body: {
          'familyName': familyName,
          'displayName': displayName,
        },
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

  // Gastos
  Future<List<dynamic>> fetchExpenses() async {
    if (_familyId == null) return [];
    try {
      final response = await ApiClient.request('/families/$_familyId/core/expenses');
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
      final response = await ApiClient.request('/families/$_familyId/core/events');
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
        },
      );
      return response != null && response['expenseId'] != null;
    } catch (e) {
      print('Error creating expense: $e');
      return false;
    }
  }

  // Invitaciones
  Future<String?> generateInviteCode() async {
    if (_familyId == null) return null;
    try {
      final response = await ApiClient.request(
        '/families/$_familyId/invites',
        method: 'POST',
        body: {}, // Podría requerir role u origin, enviar vacío por defecto si el backend lo permite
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
        body: {
          if (childId != null) 'childId': childId,
          'messages': messages,
        },
      );
      return {
        'message': response?['message'] ?? response?['text'] ?? response?['content'],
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
          if (time != null) 'time': time,
          if (location != null) 'location': location,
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
          (response['children'] as List).map((c) => Map<String, dynamic>.from(c))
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
        },
      );
      return response != null && response['postId'] != null;
    } catch (e) {
      print('Error creating diary post: $e');
      return false;
    }
  }
}

final familyService = FamilyService();
