import 'package:flutter/material.dart';
import '../services/family_service.dart';
import '../widgets/app_feedback.dart';

class AiChatScreen extends StatefulWidget {
  const AiChatScreen({super.key});

  @override
  State<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends State<AiChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isTyping = false;

  // Cada mensaje: { role, content, time, eventProposal? }
  final List<Map<String, dynamic>> _messages = [
    {
      'role': 'assistant',
      'content':
          'Hola, soy el Mediador IA de su familia. Estoy aquí para ayudarles a comunicarse mejor y coordinar actividades. ¿En qué puedo ayudarles hoy?\n\n💡 Tip: Puedo agendar eventos directamente en el calendario cuando ambas partes lleguen a un acuerdo.',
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
              'Primero crea o únete a una familia para usar el Mediador IA.',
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

    setState(() {
      _isTyping = false;
      final message = result['message'] as String?;
      final eventProposal = result['eventProposal'];

      if (message != null && message.isNotEmpty) {
        _messages.add({
          'role': 'assistant',
          'content': message,
          'time': _nowString(),
          'eventProposal': eventProposal,
        });
      } else {
        _messages.add({
          'role': 'assistant',
          'content':
              'Lo siento, tuve un problema conectando con el servidor. ¿Podrías intentar de nuevo?',
          'time': _nowString(),
          'eventProposal': null,
        });
      }
    });
    _scrollToBottom();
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

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Image.asset('assets/images/logo.png', width: 24, height: 24),
                const SizedBox(width: 8),
                const Text(
                  'CoParenting',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF0B1C30),
                    fontSize: 17,
                  ),
                ),
              ],
            ),
            const Text(
              'Mediación IA Activa',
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
            icon: const Icon(
              Icons.notifications_outlined,
              color: Color(0xFF424754),
            ),
            onPressed: () => showFeatureSnackBar(context),
          ),
        ],
      ),
      body: Column(
        children: [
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
                    'Escribiendo...',
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                  ),
                ],
              ),
            ),
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 4,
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
                      decoration: InputDecoration(
                        hintText: 'Escribe un mensaje...',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                        filled: true,
                        fillColor: Colors.grey.shade100,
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
                  CircleAvatar(
                    backgroundColor: theme.colorScheme.primary,
                    child: IconButton(
                      icon: const Icon(Icons.send, color: Colors.white),
                      onPressed: _sendMessage,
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
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 4),
        constraints: const BoxConstraints(maxWidth: 270),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isUser ? const Color(0xFF0058BE) : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: Radius.circular(isUser ? 16 : 0),
            bottomRight: Radius.circular(isUser ? 0 : 16),
          ),
          boxShadow: isUser
              ? []
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 4,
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
                color: isUser ? Colors.white : const Color(0xFF0B1C30),
                fontSize: 15,
                height: 1.3,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              time,
              style: TextStyle(
                color: isUser ? Colors.white70 : const Color(0xFF9AA0AE),
                fontSize: 10,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
