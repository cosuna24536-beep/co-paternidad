import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:coparenting_flutter/services/offline_cache_service.dart';
import 'package:leak_tracker/leak_tracker.dart';
import 'package:flutter/material.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('OfflineCacheService & Offline Mutation Queue Tests', () {
    test('guarda y recupera datos cacheados con timestamp y tiempo humano', () async {
      final cache = OfflineCacheService();
      await cache.set('test_key', {'status': 'active', 'amount': 1500});

      final result = await cache.get('test_key');
      expect(result, isNotNull);
      expect(result!.data['status'], 'active');
      expect(result.data['amount'], 1500);
      expect(result.humanAge, 'hace un momento');
    });

    test('encola mutaciones offline y las procesa con dispatcher FIFO', () async {
      final cache = OfflineCacheService();

      // Encolar dos mutaciones
      await cache.enqueueMutation(
        action: 'create_expense',
        payload: {'amountMXN': 500, 'description': 'Uniforme escolar'},
      );
      await cache.enqueueMutation(
        action: 'toggle_task',
        payload: {'taskId': 'task_123', 'isCompleted': true},
      );

      final pending = await cache.getPendingMutations();
      expect(pending.length, 2);
      expect(pending[0]['action'], 'create_expense');
      expect(pending[1]['action'], 'toggle_task');

      // Procesar cola: simulamos que el primero se sincroniza con éxito y el segundo falla
      final processedCount = await cache.processOfflineQueue((action, payload) async {
        if (action == 'create_expense') return true;
        return false;
      });

      expect(processedCount, 1);

      // Debe quedar exactamente 1 mutación pendiente
      final remaining = await cache.getPendingMutations();
      expect(remaining.length, 1);
      expect(remaining[0]['action'], 'toggle_task');
    });
  });

  group('Leak Tracker & Resource Lifecycle Tests', () {
    testWidgets('TextEditingController se desecha correctamente sin memory leak', (tester) async {
      LeakTracking.start(resetIfAlreadyStarted: true);

      final controller = TextEditingController(text: 'Prueba de memoria');
      expect(controller.text, 'Prueba de memoria');

      // Disponer adecuadamente
      controller.dispose();

      final leaks = await LeakTracking.collectLeaks();
      expect(leaks.total, 0, reason: 'No deben existir memory leaks en controladores desechados');
      LeakTracking.stop();
    });
  });
}
