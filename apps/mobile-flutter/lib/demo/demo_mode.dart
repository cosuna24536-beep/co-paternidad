import 'package:flutter/foundation.dart';

import '../services/auth_service.dart';
import 'demo_store.dart';

/// Lanzada cuando el modo demo intercepta una escritura o accion real.
/// Nada llega al servidor ni se guarda.
class DemoBlockedException implements Exception {
  final String action;
  const DemoBlockedException(this.action);

  @override
  String toString() => 'Crea tu cuenta para guardar esto.';
}

/// Error de validación o tope del demo editable (mensaje legible; no abre la
/// hoja «Crea tu cuenta»).
class DemoLimitException implements Exception {
  final String message;
  const DemoLimitException(this.message);

  @override
  String toString() => message;
}

/// Modo demo local (Onboarding Fase C): familia ficticia, solo lectura,
/// sin red, sin cuenta y sin persistir nada.
///
/// Aislamiento:
/// - No toca el token guardado ni cierra una sesion real: solo sustituye en
///   memoria `currentUser` / `activeFamilyId` de [AuthService] y los restaura
///   al salir ([AuthService.beginDemoSession] / [AuthService.endDemoSession]).
/// - `ApiClient` responde desde [DemoBackend] mientras [active] sea true.
/// - Caches offline, banderas de onboarding/coach marks, personalizacion y
///   borradores de gasto quedan como no-op mientras [active] sea true.
class DemoMode {
  DemoMode._();
  static final DemoMode instance = DemoMode._();

  static const String familyId = 'demo-family';
  static const String meId = 'demo-user-me';
  static const String coParentId = 'demo-user-coparent';
  static const String childEmiliaId = 'demo-child-emilia';
  static const String childLeoId = 'demo-child-leo';

  final ValueNotifier<bool> _active = ValueNotifier<bool>(false);
  ValueListenable<bool> get listenable => _active;
  bool get active => _active.value;

  /// Contadores para verificar aislamiento (tests y depuracion).
  int blockedWrites = 0;
  int servedReads = 0;

  /// La UI (overlay raiz) registra aqui como mostrar la hoja
  /// «Crea tu cuenta para guardar esto».
  void Function(String action)? onBlocked;

  /// La UI registra aqui como abrir la hoja «Usa tus nombres».
  VoidCallback? onNamesPrompt;

  /// Primera entrada al demo: invita a usar los nombres propios (una vez).
  void requestNamesPromptIfNeeded() {
    if (!active || DemoStore.instance.namesPromptSeen) return;
    DemoStore.instance.markPromptSeen();
    onNamesPrompt?.call();
  }

  /// Vuelve a fijar el usuario demo en memoria tras cambiar nombres.
  void refreshIdentity() {
    if (!active) return;
    authService.endDemoSession();
    authService.beginDemoSession(
      User(
        id: meId,
        email: 'demo@ejemplo.invalid',
        displayName: DemoStore.instance.meName,
      ),
      familyId,
    );
  }

  /// La UI registra aqui como mostrar un aviso breve (topes/validacion).
  void Function(String message)? onNotice;

  /// Si [error] es un tope/validacion del demo, lo avisa al usuario.
  void noticeIfLimit(Object error) {
    if (error is DemoLimitException) onNotice?.call(error.message);
  }

  /// Entra al demo. Idempotente.
  void enter() {
    if (active) return;
    blockedWrites = 0;
    servedReads = 0;
    authService.beginDemoSession(
      User(
        id: meId,
        email: 'demo@ejemplo.invalid',
        displayName: DemoStore.instance.meName,
      ),
      familyId,
    );
    _active.value = true;
  }

  /// Sale del demo y restaura el estado de sesion previo. Idempotente.
  void exit() {
    if (!active) return;
    _active.value = false;
    authService.endDemoSession();
  }

  /// Registra y notifica una escritura bloqueada; devuelve la excepcion para
  /// lanzarla (`throw DemoMode.instance.block('...')`).
  DemoBlockedException block(String action) {
    blockedWrites++;
    onBlocked?.call(action);
    return DemoBlockedException(action);
  }

  /// Para entradas de UI que no deben abrirse en demo (perfil, ajustes de
  /// familia, IA, paywall...). Devuelve true si el demo las bloqueo.
  bool gate(String action) {
    if (!active) return false;
    blockedWrites++;
    onBlocked?.call(action);
    return true;
  }
}
