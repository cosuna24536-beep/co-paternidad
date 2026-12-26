import '../models/expense_logic.dart';
import 'demo_mode.dart';
import 'demo_store.dart';

/// Respuestas locales del modo demo. Por defecto: Valeria Ríos (tú) y Diego
/// Herrera, con Emilia (7) y Leo (4); los nombres los puede cambiar el usuario
/// ([DemoStore]). Todas las fechas son relativas a "hoy". Las lecturas salen
/// de datos de ejemplo + lo que el usuario creó en el demo; las escrituras
/// permitidas (gastos, eventos, mensajes, recuerdos) se guardan SOLO en
/// [DemoStore] (almacén local propio). Nada sale a la red.
class DemoBackend {
  DemoBackend({DateTime Function()? now}) : _now = now ?? DateTime.now;

  final DateTime Function() _now;

  static final DemoBackend instance = DemoBackend();

  static const String _me = DemoMode.meId;
  static const String _other = DemoMode.coParentId;
  static const String _emilia = DemoMode.childEmiliaId;
  static const String _leo = DemoMode.childLeoId;
  static const String _child3 = 'demo-child-3';
  static const List<String> _kidIds = [_emilia, _leo, _child3];

  DemoStore get _store => DemoStore.instance;
  String get _meName => _store.meName;
  String get _otherName => _store.otherName;

  /// Id del hijo `i` (0..2) acotado a los hijos que existen.
  String _kid(int i) => _kidIds[i.clamp(0, _store.children.length - 1)];

  /// Nombre del hijo `i` acotado a los hijos que existen.
  String _kidName(int i) =>
      _store.children[i.clamp(0, _store.children.length - 1)];

  DateTime get _today {
    final n = _now();
    return DateTime(n.year, n.month, n.day);
  }

  DateTime _day(int offset) => _today.add(Duration(days: offset));

  static String _ymd(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String _iso(int dayOffset, int hour, int minute) => DateTime(
    _today.year,
    _today.month,
    _today.day + dayOffset,
    hour,
    minute,
  ).toUtc().toIso8601String();

  /// Punto unico de entrada para `ApiClient.request` en modo demo.
  /// GET: respuesta local. Cualquier otro metodo: bloqueado.
  dynamic handle(String method, String path, {Map<String, dynamic>? body}) {
    final clean = path.split('?').first;
    final prefix = '/families/${DemoMode.familyId}';
    if (method.toUpperCase() != 'GET') {
      return _write(method.toUpperCase(), clean, prefix, body ?? const {});
    }
    DemoMode.instance.servedReads++;

    if (clean == '/me') {
      return {
        'user': {
          'id': _me,
          'email': 'demo@ejemplo.invalid',
          'displayName': _meName,
        },
        'activeFamilyId': DemoMode.familyId,
      };
    }
    if (!clean.startsWith(prefix)) return {'items': <dynamic>[]};
    final route = clean.substring(prefix.length);

    switch (route) {
      case '':
        return family();
      case '/core/expenses':
        return {'items': expenses()};
      case '/core/events':
        return {'items': events()};
      case '/core/expenses/balance':
        return computeExpenseBalance(expenses(), _me);
      case '/custody':
        return custody();
      case '/chat':
        return {'messages': chat()};
      case '/chat/unread':
        final unread = chat().where(
          (m) => m['sender_user_id'] != _me && m['is_read'] == false,
        );
        return {'count': unread.length, 'senderName': _otherName};
      case '/diary':
        return {'items': diary()};
      case '/activity':
        return {'items': activity()};
      case '/tasks':
        return {'tasks': <dynamic>[]};
      case '/custody/swaps':
        return {'swaps': <dynamic>[]};
      case '/custody/holidays':
        return {'holidays': <dynamic>[]};
      case '/custody/checkins':
        return {'checkins': <dynamic>[]};
      case '/custody/checkin-settings':
        return {'custody_checkin_enabled': false};
      case '/ai/status':
        return {
          'isUnlimited': false,
          'remaining': 0,
          'maxCalls': 0,
          'hasAccess': false,
        };
    }
    return {'items': <dynamic>[]};
  }

  static String _firstName(String full) => full.trim().split(' ').first;

  // ── Escrituras permitidas (solo almacén local del demo) ────────────────

  dynamic _write(
    String method,
    String clean,
    String prefix,
    Map<String, dynamic> body,
  ) {
    final route = clean.startsWith(prefix)
        ? clean.substring(prefix.length)
        : '';
    final nowIso = _now().toUtc().toIso8601String();

    String text(String k, {int max = DemoLimits.maxTextLength}) {
      final v = '${body[k] ?? ''}'.trim();
      return v.length > max ? v.substring(0, max) : v;
    }

    DemoLimitException limit(String what, int max) => DemoLimitException(
      'Llegaste al máximo de $what del demo ($max). '
      'Usa «Restablecer demo» para empezar de nuevo.',
    );

    // Gasto nuevo.
    if (method == 'POST' && route == '/expenses') {
      final amount = (body['amountMXN'] as num?)?.toDouble() ?? 0;
      final description = text('description', max: 80);
      if (amount <= 0 || amount > 1000000 || description.isEmpty) {
        throw DemoLimitException('Escribe una descripción y un monto válido.');
      }
      final id = _store.nextId('demo-exp');
      final suggested = body['suggested'] == true;
      final ok = _store.add(_store.expenses, DemoLimits.maxExpenses, {
        'id': id,
        'amountMXN': amount,
        'childId': '${body['childId'] ?? _kid(0)}',
        'description': description,
        'paidByUserId': _me,
        'evidenceFileId': null,
        'category': body['category'] ?? 'otros',
        'dueDate': body['dueDate'],
        'createdAt': nowIso,
        'splitPctA': ((body['splitPctA'] as num?)?.toInt() ?? 50).clamp(0, 100),
        'status': 'pending',
        'settledByUserId': null,
        'settledAt': null,
        'settlementEvidenceFileId': null,
        'settlementNotes': null,
        'purchaseDate': body['purchaseDate'] ?? _ymd(_today),
        'notes': body['notes'],
        'isPrivate': body['isPrivate'] == true,
        'approvalStatus': suggested ? 'suggested' : 'open',
        'reviewedByUserId': null,
        'rejectReason': null,
        'receiptRequestedAt': null,
      });
      if (!ok) throw limit('gastos', DemoLimits.maxExpenses);
      return {'expenseId': id};
    }

    // Borrar gasto (de ejemplo o creado en el demo).
    if (method == 'DELETE' && route.startsWith('/expenses/')) {
      final id = route.substring('/expenses/'.length);
      _store.expenses.removeWhere((e) => e['id'] == id);
      _store.removedSeedIds.add(id);
      _store.touch();
      return {'success': true};
    }

    // Evento nuevo.
    if (method == 'POST' && route == '/events') {
      final title = text('title', max: 80);
      final date = text('date', max: 10);
      if (title.isEmpty || DateTime.tryParse(date) == null) {
        throw DemoLimitException('Escribe un título y una fecha válida.');
      }
      final id = _store.nextId('demo-ev');
      final ok = _store.add(_store.events, DemoLimits.maxEvents, {
        'id': id,
        'childId': '${body['childId'] ?? _kid(0)}',
        'createdByUserId': _me,
        'date': date,
        'location': body['location'],
        'notes': body['notes'],
        'recurrence': body['recurrence'],
        'recurrenceExceptions': <String>[],
        'cancelReason': null,
        'status': 'scheduled',
        'time': body['time'],
        'title': title,
        'type': body['type'],
      });
      if (!ok) throw limit('eventos', DemoLimits.maxEvents);
      return {'eventId': id};
    }

    // Cancelar evento (o un solo día de una serie).
    final cancelMatch = RegExp(r'^/events/([^/]+)/cancel$').firstMatch(route);
    if (method == 'POST' && cancelMatch != null) {
      final id = cancelMatch.group(1)!;
      final occurrence = body['occurrence_date']?.toString();
      if (occurrence != null && occurrence.isNotEmpty) {
        _store.cancelledEventIds.add('$id|$occurrence');
        _store.touch();
        return {'status': 'occurrence_cancelled'};
      }
      _store.cancelledEventIds.add(id);
      _store.touch();
      return {'status': 'cancelled'};
    }

    // Mensaje en el chat de ejemplo (nunca sale; sin respuesta real).
    if (method == 'POST' && route == '/chat') {
      final content = text('content');
      if (content.isEmpty) throw DemoLimitException('Escribe un mensaje.');
      final id = _store.nextId('demo-msg');
      // Siempre al final de la conversación, aunque los mensajes de ejemplo
      // de «hoy» tengan una hora posterior a la actual.
      var at = _now().toUtc();
      final lastAt = DateTime.tryParse('${chat().last['created_at']}');
      if (lastAt != null && !at.isAfter(lastAt)) {
        at = lastAt.add(const Duration(minutes: 1));
      }
      final ok = _store.add(_store.messages, DemoLimits.maxMessages, {
        'id': id,
        'sender_user_id': _me,
        'sender_name': _meName,
        'content': content,
        'is_read': true,
        'created_at': at.toIso8601String(),
      });
      if (!ok) throw limit('mensajes', DemoLimits.maxMessages);
      return {'messageId': id};
    }

    // Recuerdo de diario (sin fotos: no hay subida en el demo).
    if (method == 'POST' && route == '/diary') {
      final content = text('content');
      if (content.isEmpty) throw DemoLimitException('Escribe un recuerdo.');
      if (body['mediaFileId'] != null) {
        throw DemoMode.instance.block('diary-media');
      }
      final id = _store.nextId('demo-diary');
      final ok = _store.add(_store.diary, DemoLimits.maxDiary, {
        'id': id,
        'authorName': _meName,
        'content': content,
        'imageUrl': null,
        'avatarUrl': null,
        'createdAt': nowIso,
        'mediaFileId': null,
        'contentType': null,
      });
      if (!ok) throw limit('recuerdos', DemoLimits.maxDiary);
      return {'postId': id};
    }

    // Todo lo demás (invitar, IA, compras, liquidar, exportar, hijos,
    // custodia, etc.) sigue pidiendo crear cuenta.
    throw DemoMode.instance.block('$method $clean');
  }

  // ── Familia ────────────────────────────────────────────────────────────

  Map<String, dynamic> family() => {
    'children': [
      for (var i = 0; i < _store.children.length; i++)
        {
          'id': _kidIds[i],
          'displayName': _store.children[i],
          'avatarLabel': _store.children[i].substring(0, 1).toUpperCase(),
          'birthDate': _ymd(
            [
              DateTime(_today.year - 7, 3, 14),
              DateTime(_today.year - 4, 9, 2),
              DateTime(_today.year - 2, 6, 21),
            ][i],
          ),
          'isActive': true,
        },
    ],
    'members': [
      {
        'id': _me,
        'userId': _me,
        'displayName': _meName,
        'role': 'owner',
        'isActive': true,
        'avatarId': null,
        'photoUrl': null,
        'invitedByUserId': null,
        'joinedAt': _iso(-120, 9, 0),
      },
      {
        'id': _other,
        'userId': _other,
        'displayName': _otherName,
        'role': 'coparent',
        'isActive': true,
        'avatarId': null,
        'photoUrl': null,
        'invitedByUserId': _me,
        'joinedAt': _iso(-118, 9, 0),
      },
    ],
    // Sin trial, sin plan ni compra: acceso de solo lectura.
    'subscription': {
      'status': 'active',
      'currentPeriodEndsAt': null,
      'entitlements': <String>[],
      'familyId': DemoMode.familyId,
      'payerUserId': null,
      'planId': 'demo',
      'store': 'demo',
      'freeExpenseLimit': 5,
      'freeExpensesUsed': 0,
    },
  };

  // ── Custodia ───────────────────────────────────────────────────────────

  Map<String, dynamic> custody() {
    // Semanas alternas, el turno cambia cada lunes. Referencia: lunes de esta
    // semana => esta semana contigo, la siguiente con el otro progenitor.
    final monday = _today.subtract(Duration(days: _today.weekday - 1));
    return {
      'arrangement': {
        'id': 'demo-arrangement',
        'arrangement_type': 'alternating_weeks',
        'config': {
          'parent_a_user_id': _me,
          'parent_b_user_id': _other,
          'reference_date': _ymd(monday),
          'handover_time': '18:00',
          'handover_place': 'Casa de $_otherName',
        },
        'expense_split_pct_a': 50,
        'legal_basis': null,
        'status': 'active',
        'proposed_by_user_id': _me,
        'confirmed_by_user_id': _other,
        'proposed_at': _iso(-90, 10, 0),
        'confirmed_at': _iso(-89, 10, 0),
        'today_turno': {'parent_user_id': _me, 'display_name': _meName},
      },
      'pending_change_request': null,
    };
  }

  // ── Gastos ─────────────────────────────────────────────────────────────

  List<Map<String, dynamic>> expenses() {
    Map<String, dynamic> e({
      required String id,
      required String description,
      required double amount,
      required String paidBy,
      required String category,
      required String child,
      required int createdOffset,
      String approval = 'approved',
      String status = 'pending',
      int? dueOffset,
      String? notes,
    }) => {
      'id': id,
      'amountMXN': amount,
      'childId': child,
      'description': description,
      'paidByUserId': paidBy,
      'evidenceFileId': null,
      'category': category,
      'dueDate': dueOffset == null ? null : _ymd(_day(dueOffset)),
      'createdAt': _iso(createdOffset, 12, 30),
      'splitPctA': 50,
      'status': status,
      'settledByUserId': status == 'settled' ? _other : null,
      'settledAt': status == 'settled' ? _iso(createdOffset + 3, 12, 0) : null,
      'settlementEvidenceFileId': null,
      'settlementNotes': null,
      'purchaseDate': _ymd(_day(createdOffset)),
      'notes': notes,
      'isPrivate': false,
      'approvalStatus': approval,
      'reviewedByUserId': approval == 'approved' ? _other : null,
      'rejectReason': null,
      'receiptRequestedAt': null,
    };

    final seed = [
      e(
        id: 'demo-exp-1',
        description: 'Colegiatura del mes',
        amount: 3200,
        paidBy: _other,
        category: 'colegiatura',
        child: _kid(0),
        createdOffset: -6,
        dueOffset: 4,
      ),
      e(
        id: 'demo-exp-2',
        description: 'Consulta con la pediatra',
        amount: 850,
        paidBy: _me,
        category: 'salud',
        child: _kid(1),
        createdOffset: -4,
        notes: 'Revisión anual y vacuna de refuerzo.',
      ),
      e(
        id: 'demo-exp-3',
        description: 'Uniforme deportivo',
        amount: 1240,
        paidBy: _me,
        category: 'ropa',
        child: _kid(0),
        createdOffset: -3,
      ),
      e(
        id: 'demo-exp-4',
        description: 'Clases de natación',
        amount: 780,
        paidBy: _other,
        category: 'actividades',
        child: _kid(1),
        createdOffset: -2,
        approval: 'open',
        dueOffset: 6,
      ),
      e(
        id: 'demo-exp-5',
        description: 'Transporte escolar',
        amount: 600,
        paidBy: _me,
        category: 'transporte',
        child: _kid(0),
        createdOffset: -24,
        status: 'settled',
      ),
    ];
    return [
      ...seed.where((x) => !_store.removedSeedIds.contains(x['id'])),
      ..._store.expenses.where((x) => !_store.removedSeedIds.contains(x['id'])),
    ];
  }

  // ── Calendario ─────────────────────────────────────────────────────────

  List<Map<String, dynamic>> events() {
    Map<String, dynamic> ev({
      required String id,
      required String title,
      required int offset,
      String? time,
      String? location,
      String? notes,
      String? type,
      String? recurrence,
      String? child,
    }) => {
      'id': id,
      'childId': child ?? _kid(0),
      'createdByUserId': _me,
      'date': _ymd(_day(offset)),
      'location': location,
      'notes': notes,
      'recurrence': recurrence,
      'recurrenceExceptions': <String>[],
      'cancelReason': null,
      'status': 'scheduled',
      'time': time,
      'title': title,
      'type': type,
    };

    final nextMonday = _today.add(Duration(days: 8 - _today.weekday));
    final toNextMonday = nextMonday.difference(_today).inDays;

    final seed = [
      ev(
        id: 'demo-ev-1',
        title: 'Junta de padres en la escuela',
        offset: 2,
        time: '08:30',
        location: 'Primaria Benito Juárez',
        notes: 'Llevar la boleta del bimestre.',
      ),
      ev(
        id: 'demo-ev-2',
        title: 'Cita con la pediatra',
        offset: 4,
        time: '17:00',
        location: 'Consultorio Dra. Ortega',
        child: _kid(1),
      ),
      ev(
        id: 'demo-ev-3',
        title: 'Clase de natación',
        offset: 1,
        time: '16:30',
        location: 'Alberca Municipal',
        recurrence: 'weekly',
        child: _kid(1),
      ),
      ev(
        id: 'demo-ev-4',
        title: 'Entrega de los niños',
        offset: toNextMonday,
        time: '18:00',
        location: 'Casa de $_otherName',
        type: 'entrega',
      ),
      ev(
        id: 'demo-ev-5',
        title: 'Cumpleaños de la abuela',
        offset: 9,
        time: '14:00',
        location: 'Casa de la abuela Rosa',
        type: 'visita',
      ),
    ];
    return [
      for (final x in [...seed, ..._store.events])
        _applyCancellation(Map<String, dynamic>.from(x)),
    ];
  }

  Map<String, dynamic> _applyCancellation(Map<String, dynamic> e) {
    final id = '${e['id']}';
    if (_store.cancelledEventIds.contains(id)) {
      e['status'] = 'cancelled';
      e['cancelReason'] ??= 'Cancelado en el demo';
    }
    final skip = [
      for (final k in _store.cancelledEventIds)
        if (k.startsWith('$id|')) k.substring(id.length + 1),
    ];
    if (skip.isNotEmpty) e['recurrenceExceptions'] = skip;
    return e;
  }

  // ── Mensajes ───────────────────────────────────────────────────────────

  List<Map<String, dynamic>> chat() {
    Map<String, dynamic> m(
      String id,
      String sender,
      String name,
      String content,
      int dayOffset,
      int hour,
      int minute, {
      bool read = true,
    }) => {
      'id': id,
      'sender_user_id': sender,
      'sender_name': name,
      'content': content,
      'is_read': read,
      'created_at': _iso(dayOffset, hour, minute),
    };

    final seed = [
      m(
        'demo-msg-1',
        _me,
        _meName,
        'Hola ${_firstName(_otherName)}, te confirmo que el viernes paso por los niños a las 6.',
        -2,
        10,
        12,
      ),
      m(
        'demo-msg-2',
        _other,
        _otherName,
        'Perfecto, gracias por avisar. Yo los dejo listos con sus mochilas.',
        -2,
        10,
        40,
      ),
      m(
        'demo-msg-3',
        _me,
        _meName,
        'Registré el gasto de la consulta de ${_kidName(1)}. Te dejo el detalle en Gastos.',
        -1,
        9,
        5,
      ),
      m(
        'demo-msg-4',
        _other,
        _otherName,
        'Lo reviso hoy. ¿Podemos hablar de la junta de la escuela del jueves?',
        0,
        8,
        20,
        read: false,
      ),
    ];
    final all = [...seed, ..._store.messages];
    all.sort((a, b) => '${a['created_at']}'.compareTo('${b['created_at']}'));
    return all;
  }

  // ── Diario ─────────────────────────────────────────────────────────────

  List<Map<String, dynamic>> diary() {
    Map<String, dynamic> d(
      String id,
      String author,
      String content,
      int dayOffset,
      int hour,
    ) => {
      'id': id,
      'authorName': author,
      'content': content,
      'imageUrl': null,
      'avatarUrl': null,
      'createdAt': _iso(dayOffset, hour, 0),
      'mediaFileId': null,
      'contentType': null,
    };

    final seed = [
      d(
        'demo-diary-1',
        _meName,
        '[Hito|${_kidName(1)}] Aprendió a nadar sin flotadores. Estaba felicísimo.',
        -1,
        18,
      ),
      d(
        'demo-diary-2',
        _otherName,
        '[Escuela|${_kidName(0)}] Sacó 10 en su examen de lectura y quiso contárselo a todos.',
        -3,
        15,
      ),
      d(
        'demo-diary-3',
        _meName,
        '[Ánimo|${_kidName(0)}] Muy contenta después de la tarde en el parque.',
        -5,
        19,
      ),
      d(
        'demo-diary-4',
        _otherName,
        'Hoy hicimos pizza casera los tres. ${_kidName(1)} se encargó de los champiñones.',
        -8,
        21,
      ),
    ];
    final all = [..._store.diary, ...seed];
    all.sort((a, b) => '${b['createdAt']}'.compareTo('${a['createdAt']}'));
    return all;
  }

  // ── Actividad ──────────────────────────────────────────────────────────

  List<Map<String, dynamic>> activity() => [
    {
      'id': 'demo-act-1',
      'action': 'expense.created',
      'resource_type': 'expenses',
      'resource_id': 'demo-exp-3',
      'metadata': {'description': 'Uniforme deportivo'},
      'created_at': _iso(-3, 12, 30),
      'actor_name': _meName,
    },
    {
      'id': 'demo-act-2',
      'action': 'expense.created',
      'resource_type': 'expenses',
      'resource_id': 'demo-exp-1',
      'metadata': {'description': 'Colegiatura del mes'},
      'created_at': _iso(-6, 12, 30),
      'actor_name': _otherName,
    },
  ];
}
