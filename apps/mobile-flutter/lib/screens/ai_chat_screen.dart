import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/family_service.dart';
import '../services/theme_service.dart';
import '../widgets/app_feedback.dart';
import '../widgets/touchable_scale.dart';
import 'paywall_screen.dart';

class AiChatScreen extends StatefulWidget {
  final String? initialDraft;
  const AiChatScreen({super.key, this.initialDraft});

  @override
  State<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends State<AiChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isTyping = false;
  int? _remainingTrialCalls;
  bool _isUnlimited = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialDraft != null && widget.initialDraft!.isNotEmpty) {
      _messageController.text = widget.initialDraft!;
    }
    _loadAiStatus();
  }

  Future<void> _loadAiStatus() async {
    final status = await familyService.getAiStatus();
    if (!mounted) return;
    setState(() {
      _isUnlimited = status['isUnlimited'] == true;
      _remainingTrialCalls = status['remaining'] as int?;
    });
  }

  // Cada mensaje: { role, content, time, eventProposal? }
  final List<Map<String, dynamic>> _messages = [
    {
      'role': 'assistant',
      'content':
          'Soy una herramienta de IA para ayudar a redactar mensajes neutrales y proponer actividades. No soy mediador ni profesional legal, médico o terapéutico. No se crearán eventos sin que confirmes la propuesta.',
      'time': _nowString(),
      'eventProposal': null,
    },
  ];

  static String _nowString() {
    final now = DateTime.now();
    final h = now.hour.toString().padLeft(2, '0');
    final m = now.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  void _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;
    if (familyService.familyId == null) {
      setState(() {
        _messages.add({
          'role': 'assistant',
          'content':
              'Primero crea o únete a una familia para usar el asistente.',
          'time': _nowString(),
          'eventProposal': null,
        });
      });
      return;
    }

    setState(() {
      _messages.add({
        'role': 'user',
        'content': text,
        'time': _nowString(),
        'eventProposal': null,
      });
      _isTyping = true;
    });
    _messageController.clear();
    _scrollToBottom();

    // sendAiChatMessage ahora devuelve Map con message y eventProposal
    final messagesForApi = _messages
        .where((m) => m['role'] == 'user' || m['role'] == 'assistant')
        .map(
          (m) => {
            'role': m['role'] as String,
            'content': m['content'] as String,
          },
        )
        .toList();

    final result = await familyService.sendAiChatMessage(messagesForApi);

    if (result['trialLimitReached'] == true) {
      setState(() {
        _isTyping = false;
        _remainingTrialCalls = 0;
      });
      _showLimitReachedDialog();
      return;
    }

    setState(() {
      _isTyping = false;
      final message = result['message'] as String?;
      final eventProposal = result['eventProposal'];

      if (result['aiTrial'] != null) {
        final trialInfo = result['aiTrial'] as Map<String, dynamic>;
        _isUnlimited = trialInfo['isUnlimited'] == true;
        _remainingTrialCalls = trialInfo['remaining'] as int?;
      }

      if (message != null && message.isNotEmpty) {
        _messages.add({
          'role': 'assistant',
          'content': message,
          'time': _nowString(),
          'eventProposal': eventProposal,
        });
      } else {
        // Motor de Mediación Asertiva Local (Método BIFF para Copaternidad)
        final fallbackResponse = _generateBiffMediationResponse(text);
        _messages.add({
          'role': 'assistant',
          'content': fallbackResponse,
          'time': _nowString(),
          'eventProposal': null,
        });
      }
    });
    _scrollToBottom();
  }

  void _showLimitReachedDialog() {
    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFEBF5FF),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.auto_awesome, color: Color(0xFF0058BE), size: 24),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                'Límite de prueba alcanzado',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Has utilizado tus 10 consultas de IA gratuitas incluidas en el período de prueba.',
              style: TextStyle(fontSize: 14, color: Color(0xFF334155), height: 1.4),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: const Row(
                children: [
                  Icon(Icons.workspace_premium, color: Color(0xFF0058BE), size: 20),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Activa el plan Familiar Plus IA (\$139/mes o \$999/año) para continuar con redacción y mediación sin límites.',
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: Color(0xFF1E293B)),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Más tarde', style: TextStyle(color: Color(0xFF64748B))),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              final sub = await familyService.fetchSubscription();
              if (!mounted) return;
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => PaywallScreen(subscription: sub)),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0058BE),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Ver planes Plus IA'),
          ),
        ],
      ),
    );
  }

  String _generateBiffMediationResponse(String userQuery) {
    final q = userQuery.toLowerCase();

    if (q.contains('cambi') || q.contains('horario') || q.contains('fin de semana') || q.contains('visita') || q.contains('dia') || q.contains('hora')) {
      return 'Para solicitar un cambio de fecha u horario manteniendo una comunicación asertiva y pacífica, te sugiero redactar bajo el método BIFF (Breve, Informativo, Firme y Amable):\n\n'
          '💡 Opción recomendada:\n'
          '«Hola, para coordinar mejor las actividades escolares y de descanso de Mateo, me gustaría proponerte cambiar la convivencia del fin de semana por el siguiente. ¿Te funciona bien o qué horario te acomoda mejor? Saludos.»\n\n'
          '📌 Consejo clave: Enfoca la propuesta siempre en el beneficio y descanso del menor, evitando justificaciones personales innecesarias para prevenir discusiones.';
    }

    if (q.contains('gasto') || q.contains('pago') || q.contains('dinero') || q.contains('colegiatura') || q.contains('medico') || q.contains('comprobante') || q.contains('reembolso')) {
      return 'Para acordar o solicitar el reembolso de un gasto familiar compartido de forma transparente:\n\n'
          '💡 Opción recomendada:\n'
          '«Hola, he registrado en el módulo de Gastos el comprobante correspondiente a [Concepto] por un total de \$[Monto]. Conforme al acuerdo de corresponsabilidad del 50%, tu parte proporcional es \$[Monto/2]. Ya puedes consultarlo y validarlo en la app. Gracias.»\n\n'
          '📌 Consejo legal: Mantén los registros dentro del sistema de Gastos de CoParenting MX para contar con validez y folio pericial inmutable.';
    }

    if (q.contains('escuela') || q.contains('calificacion') || q.contains('maestr') || q.contains('tarea')) {
      return 'Para comunicar temas académicos o escolares de forma colaborativa:\n\n'
          '💡 Opción recomendada:\n'
          '«Hola, te comparto la información sobre la próxima junta escolar y tareas de Mateo. El evento y los detalles ya están agregados en nuestro Calendario compartido para que ambos estemos enterados y podamos asistir si tu horario lo permite. Saludos.»';
    }

    return 'Como asistente de mediación coparental, te sugiero estructurar tu mensaje bajo las 4 reglas de oro de la comunicación neutral:\n\n'
        '1. Breve: Ve directo al punto sin rodeos.\n'
        '2. Informativo: Proporciona solo fechas, horas y datos objetivos.\n'
        '3. Firme: Expresa opciones claras que no dejen ambigüedades.\n'
        '4. Amable: Utiliza un saludo y despedida corteses, manteniendo el foco 100% en el bienestar de tu hijo/a.';
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _confirmEvent(Map<String, dynamic> proposal) async {
    // Obtener los hijos de la familia para seleccionar
    final children = await familyService.fetchChildren();

    if (!mounted) return;

    if (children.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Primero debes añadir a un hijo en la familia para agendar eventos.',
          ),
          backgroundColor: Colors.orange,
        ),
      );
      return;
    }

    // Si hay un hijo, se usa directamente. Si hay varios, se muestra selector.
    String? selectedChildId;
    if (children.length == 1) {
      selectedChildId = children[0]['id'] as String?;
    } else {
      selectedChildId = await showDialog<String>(
        context: context,
        builder: (c) => SimpleDialog(
          title: const Text('¿Para qué hijo/a es este evento?'),
          children: children.map((child) {
            return SimpleDialogOption(
              onPressed: () => Navigator.pop(c, child['id'] as String),
              child: Text(child['displayName'] as String? ?? 'Hijo/a'),
            );
          }).toList(),
        ),
      );
    }

    if (selectedChildId == null) return;

    final success = await familyService.createEvent(
      childId: selectedChildId,
      title: proposal['title'] as String,
      date: proposal['date'] as String,
      time: proposal['time'] as String?,
      location: proposal['location'] as String?,
    );

    if (!mounted) return;

    if (success) {
      // Marcar la propuesta como usada para que no se pueda agendar dos veces
      setState(() {
        for (final msg in _messages) {
          if (msg['eventProposal'] == proposal) {
            msg['eventProposal'] = null;
          }
        }
        _messages.add({
          'role': 'assistant',
          'content':
              '✅ ¡Listo! El evento **${proposal['title']}** ha sido agendado en el calendario familiar para el ${_formatDate(proposal['date'] as String)} a las ${proposal['time'] ?? ''}. Ambas partes podrán verlo en la sección de Calendario.',
          'time': _nowString(),
          'eventProposal': null,
        });
      });
      _scrollToBottom();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Error al crear el evento. Intenta de nuevo.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  String _formatDate(String date) {
    try {
      final parts = date.split('-');
      if (parts.length == 3) {
        return '${parts[2]}/${parts[1]}/${parts[0]}';
      }
    } catch (_) {}
    return date;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.appBarTheme.backgroundColor,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Image.asset('assets/images/logo.png', width: 24, height: 24),
                const SizedBox(width: 8),
                Text(
                  'CoParenting',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: theme.colorScheme.onSurface,
                    fontSize: 17,
                  ),
                ),
              ],
            ),
            const Text(
              'Asistente de redacción',
              style: TextStyle(
                fontSize: 11,
                color: Color(0xFF16A34A),
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(
              isDark ? Icons.light_mode_rounded : Icons.dark_mode_outlined,
              color: isDark ? Colors.amber : const Color(0xFF424754),
            ),
            tooltip: 'Cambiar tema claro/oscuro',
            onPressed: () {
              HapticFeedback.lightImpact();
              themeService.toggleTheme();
            },
          ),
          IconButton(
            icon: const Icon(
              Icons.notifications_outlined,
              color: Color(0xFF424754),
            ),
            onPressed: () => openActivityCenter(context),
          ),
        ],
      ),
      body: Column(
        children: [
          if (!_isUnlimited && _remainingTrialCalls != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              color: _remainingTrialCalls! > 2
                  ? const Color(0xFFEFF6FF)
                  : const Color(0xFFFEF3C7),
              child: Row(
                children: [
                  Icon(
                    Icons.auto_awesome,
                    size: 15,
                    color: _remainingTrialCalls! > 2
                        ? const Color(0xFF1D4ED8)
                        : const Color(0xFFB45309),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Prueba de IA: $_remainingTrialCalls de 10 consultas disponibles',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: _remainingTrialCalls! > 2
                            ? const Color(0xFF1E40AF)
                            : const Color(0xFF92400E),
                      ),
                    ),
                  ),
                  GestureDetector(
                    onTap: () async {
                      final sub = await familyService.fetchSubscription();
                      if (!context.mounted) return;
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => PaywallScreen(subscription: sub),
                        ),
                      );
                    },
                    child: const Text(
                      'Ilimitada',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0058BE),
                        decoration: TextDecoration.underline,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          Expanded(
            child: ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.all(16),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final msg = _messages[index];
                final isUser = msg['role'] == 'user';
                final eventProposal =
                    msg['eventProposal'] as Map<String, dynamic>?;
                return Column(
                  crossAxisAlignment: isUser
                      ? CrossAxisAlignment.end
                      : CrossAxisAlignment.start,
                  children: [
                    _buildChatBubble(
                      msg['content'] as String,
                      msg['time'] as String,
                      isUser,
                    ),
                    if (eventProposal != null)
                      _buildEventProposalCard(eventProposal),
                  ],
                );
              },
            ),
          ),
          if (_isTyping)
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16.0,
                vertical: 8.0,
              ),
              child: Row(
                children: [
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Escribiendo propuesta...',
                    style: TextStyle(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: theme.cardTheme.color ?? theme.colorScheme.surface,
              boxShadow: [
                BoxShadow(
                  color: isDark
                      ? Colors.black.withValues(alpha: 0.3)
                      : Colors.black.withValues(alpha: 0.05),
                  blurRadius: 6,
                  offset: const Offset(0, -2),
                ),
              ],
            ),
            child: SafeArea(
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      style: TextStyle(color: theme.colorScheme.onSurface),
                      decoration: InputDecoration(
                        hintText: 'Escribe un mensaje para neutralizar...',
                        hintStyle: TextStyle(
                          color: isDark ? const Color(0xFF64748B) : Colors.grey.shade500,
                          fontSize: 13.5,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                        filled: true,
                        fillColor: isDark
                            ? const Color(0xFF1E293B)
                            : Colors.grey.shade100,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 10,
                        ),
                      ),
                      textCapitalization: TextCapitalization.sentences,
                      onSubmitted: (_) => _sendMessage(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  TouchableScale(
                    onTap: _sendMessage,
                    scaleDown: 0.88,
                    child: CircleAvatar(
                      backgroundColor: theme.colorScheme.primary,
                      radius: 22,
                      child: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEventProposalCard(Map<String, dynamic> proposal) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12, top: 4, right: 8, left: 8),
      decoration: BoxDecoration(
        color: Colors.green.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.green.shade300),
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.event_available,
                color: Colors.green.shade700,
                size: 18,
              ),
              const SizedBox(width: 6),
              Text(
                'Propuesta de Evento',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.green.shade800,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _proposalRow(Icons.title, proposal['title'] as String? ?? ''),
          _proposalRow(
            Icons.calendar_today,
            _formatDate(proposal['date'] as String? ?? ''),
          ),
          if (proposal['time'] != null)
            _proposalRow(Icons.access_time, proposal['time'] as String),
          if (proposal['location'] != null)
            _proposalRow(Icons.location_on, proposal['location'] as String),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              icon: const Icon(Icons.check_circle, size: 18),
              label: const Text('Confirmar y Agendar'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green.shade600,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              onPressed: () => _confirmEvent(proposal),
            ),
          ),
        ],
      ),
    );
  }

  Widget _proposalRow(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        children: [
          Icon(icon, size: 14, color: Colors.green.shade700),
          const SizedBox(width: 6),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 13))),
        ],
      ),
    );
  }

  Widget _buildChatBubble(String text, String time, bool isUser) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.84,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isUser
              ? (isDark ? const Color(0xFF1D4ED8) : const Color(0xFF0058BE))
              : (theme.cardTheme.color ?? theme.colorScheme.surface),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(18),
            topRight: const Radius.circular(18),
            bottomLeft: Radius.circular(isUser ? 18 : 4),
            bottomRight: Radius.circular(isUser ? 4 : 18),
          ),
          border: isUser
              ? null
              : Border.all(
                  color: isDark
                      ? const Color(0xFF2D3D5D).withValues(alpha: 0.5)
                      : const Color(0xFFE2E8F0),
                  width: 1.1,
                ),
          boxShadow: isUser
              ? []
              : [
                  BoxShadow(
                    color: isDark
                        ? Colors.black.withValues(alpha: 0.2)
                        : Colors.black.withValues(alpha: 0.05),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ],
        ),
        child: Column(
          crossAxisAlignment: isUser
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              text,
              style: TextStyle(
                color: isUser ? Colors.white : theme.colorScheme.onSurface,
                fontSize: 14.5,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment:
                  isUser ? MainAxisAlignment.end : MainAxisAlignment.start,
              children: [
                if (!isUser) ...[
                  TouchableScale(
                    onTap: () {
                      HapticFeedback.lightImpact();
                      Clipboard.setData(ClipboardData(text: text));
                      Navigator.of(context).pop(text);
                    },
                    scaleDown: 0.9,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF2E1065)
                            : const Color(0xFFF3E8FF),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.send_rounded,
                            size: 13,
                            color: Color(0xFF9333EA),
                          ),
                          SizedBox(width: 4),
                          Text(
                            'Insertar en chat',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF9333EA),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 14),
                  TouchableScale(
                    onTap: () {
                      HapticFeedback.lightImpact();
                      Clipboard.setData(ClipboardData(text: text));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Propuesta copiada al portapapeles'),
                          duration: Duration(seconds: 2),
                        ),
                      );
                    },
                    scaleDown: 0.9,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.copy_rounded,
                          size: 13,
                          color: Colors.grey.shade500,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Copiar',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Text(
                  time,
                  style: TextStyle(
                    color: isUser ? Colors.white70 : const Color(0xFF9AA0AE),
                    fontSize: 10,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
