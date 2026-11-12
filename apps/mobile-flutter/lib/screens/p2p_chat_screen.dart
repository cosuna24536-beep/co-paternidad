import 'dart:async';
import 'package:flutter/material.dart';
import '../services/family_service.dart';
import '../services/auth_service.dart';
import '../services/pdf_report_service.dart';
import '../services/notification_service.dart';
import 'package:open_filex/open_filex.dart';
import 'ai_chat_screen.dart';

class P2pChatScreen extends StatefulWidget {
  const P2pChatScreen({super.key});

  @override
  State<P2pChatScreen> createState() => _P2pChatScreenState();
}

class _P2pChatScreenState extends State<P2pChatScreen> {
  final _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  bool _isLoading = true;
  List<dynamic> _messages = [];
  bool _isSending = false;
  bool _isExporting = false;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    _loadMessages();
    _pollTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (mounted) _silentReloadMessages();
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _silentReloadMessages() async {
    try {
      final messages = await familyService.fetchChatMessages();
      if (!mounted) return;
      if (messages.length != _messages.length) {
        final myUserId = authService.currentUser?.id;
        if (messages.isNotEmpty && _messages.isNotEmpty) {
          final lastMsg = messages.last;
          if (lastMsg['sender_user_id'] != myUserId) {
            final sender = lastMsg['sender_name'] ?? 'Coprogenitor';
            final text = lastMsg['content'] ?? '';
            notificationService.showNotification(
              title: 'Mensaje de $sender',
              body: text.length > 80 ? '${text.substring(0, 80)}...' : text,
              payload: 'chat',
            );
          }
        }
        setState(() {
          _messages = messages;
        });
        _scrollToBottom();
      }
    } catch (_) {}
  }

  Future<void> _loadMessages() async {
    final messages = await familyService.fetchChatMessages();
    setState(() {
      _messages = messages;
      _isLoading = false;
    });
    _scrollToBottom();
  }

  Future<void> _exportChatPdf() async {
    if (_messages.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No hay mensajes registrados para exportar.')),
      );
      return;
    }

    final user = authService.currentUser;
    final familyName = user?.displayName != null
        ? 'Familia de ${user!.displayName}'
        : 'Núcleo Familiar';

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              const Row(
                children: [
                  Icon(Icons.description_outlined, color: Color(0xFF1E3A8A), size: 24),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Reporte de Comunicaciones',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF1E3A8A),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Documentación informativa de apoyo familiar para claridad en acuerdos. Carece de validez oficial por ley ni sustituye resoluciones judiciales.',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey.shade600,
                  height: 1.3,
                ),
              ),
              const SizedBox(height: 16),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.indigo.shade50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.download_rounded, color: Color(0xFF1E3A8A)),
                ),
                title: const Text(
                  'Descargar en el dispositivo',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF0F172A)),
                ),
                subtitle: const Text(
                  'Guarda el PDF directamente en tu carpeta de Descargas',
                  style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                ),
                onTap: () async {
                  Navigator.pop(ctx);
                  setState(() => _isExporting = true);
                  try {
                    final path = await pdfReportService.downloadChatReportToDevice(
                      familyName: familyName,
                      messages: _messages,
                    );
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Reporte guardado en Descargas:\n$path'),
                          backgroundColor: const Color(0xFF1B5E20),
                          duration: const Duration(seconds: 6),
                          action: SnackBarAction(
                            label: 'ABRIR',
                            textColor: Colors.amberAccent,
                            onPressed: () {
                              OpenFilex.open(path);
                            },
                          ),
                        ),
                      );
                    }
                  } catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Error al descargar reporte: $e')),
                      );
                    }
                  } finally {
                    if (mounted) setState(() => _isExporting = false);
                  }
                },
              ),
              const Divider(height: 16),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Icon(Icons.share_rounded, color: Colors.blue),
                ),
                title: const Text(
                  'Compartir PDF / Imprimir',
                  style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: Color(0xFF0F172A)),
                ),
                subtitle: const Text(
                  'Enviar a través de correo, Drive u otra aplicación',
                  style: TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                ),
                onTap: () async {
                  Navigator.pop(ctx);
                  setState(() => _isExporting = true);
                  try {
                    await pdfReportService.generateAndShareChatReport(
                      familyName: familyName,
                      messages: _messages,
                    );
                  } catch (e) {
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Error al generar PDF: $e')),
                      );
                    }
                  } finally {
                    if (mounted) setState(() => _isExporting = false);
                  }
                },
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  void _scrollToBottom() {
    if (_scrollController.hasClients) {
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
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    if (text.length > 20) {
      setState(() => _isSending = true);
      final toneResult = await familyService.checkMessageTone(text);
      setState(() => _isSending = false);

      final risk = toneResult?['risk'] as String? ?? 'low';
      if ((risk == 'medium' || risk == 'high') && mounted) {
        final suggestion = toneResult?['suggestion'] as String?;
        final shouldSend = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: Row(
              children: [
                Icon(
                  risk == 'high' ? Icons.warning_rounded : Icons.info_outline,
                  color: risk == 'high' ? Colors.red.shade600 : Colors.orange.shade700,
                  size: 24,
                ),
                const SizedBox(width: 8),
                const Text('Revisa el tono', style: TextStyle(fontSize: 16)),
              ],
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  risk == 'high'
                      ? 'Este mensaje puede parecer agresivo o hiriente.'
                      : 'Este mensaje podría generar tensión.',
                  style: const TextStyle(fontSize: 14),
                ),
                if (suggestion != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      suggestion,
                      style: TextStyle(fontSize: 14, color: Colors.blue.shade800),
                    ),
                  ),
                ],
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Editar'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(
                  'Enviar de todas formas',
                  style: TextStyle(color: Colors.grey.shade600),
                ),
              ),
            ],
          ),
        );
        if (shouldSend != true) return;
      }
    }

    setState(() => _isSending = true);
    final success = await familyService.sendChatMessage(text);
    if (success) {
      _messageController.clear();
      await _loadMessages();
    }
    setState(() => _isSending = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final myUserId = authService.currentUser?.id;

    if (familyService.familyId == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Chat Familiar')),
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.family_restroom, size: 64, color: Colors.grey.shade300),
              const SizedBox(height: 16),
              const Text('Sin familia registrada', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              Text('Configura tu familia en Ajustes primero.', style: TextStyle(color: Colors.grey.shade500)),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text('Chat Familiar', style: TextStyle(fontWeight: FontWeight.bold)),
        elevation: 1,
        actions: [
          IconButton(
            icon: _isExporting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.picture_as_pdf),
            tooltip: 'Exportar historial legal a PDF',
            onPressed: _isExporting ? null : _exportChatPdf,
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              setState(() => _isLoading = true);
              _loadMessages();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _messages.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.chat_bubble_outline, size: 64, color: Colors.grey.shade300),
                            const SizedBox(height: 16),
                            Text('Aún no hay mensajes', style: TextStyle(color: Colors.grey.shade500, fontSize: 16)),
                          ],
                        ),
                      )
                    : ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.all(16),
                        itemCount: _messages.length,
                        itemBuilder: (context, index) {
                          final msg = _messages[index];
                          final isMe = msg['sender_user_id'] == myUserId;
                          return _buildMessageBubble(
                            msg,
                            isMe,
                            theme,
                          );
                        },
                      ),
          ),
          _buildMessageInput(theme),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(Map<String, dynamic> msg, bool isMe, ThemeData theme) {
    final text = msg['content']?.toString() ?? '';
    final sender = msg['sender_name']?.toString() ?? (isMe ? 'Tú' : 'Usuario');
    final isMother = sender.toLowerCase().contains('maria') || sender.toLowerCase().contains('mam');
    final roleBadge = isMother ? 'Mamá' : 'Papá';
    final roleColor = isMother ? const Color(0xFFFCE8EF) : const Color(0xFFE8F1FC);
    final roleTextColor = isMother ? const Color(0xFFC2185B) : const Color(0xFF1565C0);

    final rawDate = msg['created_at'] ?? msg['createdAt'];
    String timeStr = '';
    if (rawDate != null) {
      try {
        final dt = DateTime.parse(rawDate.toString()).toLocal();
        timeStr = '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
      } catch (_) {}
    }

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        decoration: BoxDecoration(
          color: isMe ? const Color(0xFF0058BE) : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: isMe ? const Radius.circular(16) : const Radius.circular(12),
            bottomRight: isMe ? const Radius.circular(12) : const Radius.circular(16),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.06),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isMe) ...[
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    sender,
                    style: TextStyle(
                      color: theme.colorScheme.primary,
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: roleColor,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      roleBadge,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: roleTextColor,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
            ],
            Text(
              text,
              style: TextStyle(
                color: isMe ? Colors.white : const Color(0xFF1F2937),
                fontSize: 16,
                height: 1.3,
              ),
            ),
            if (timeStr.isNotEmpty) ...[
              const SizedBox(height: 4),
              Align(
                alignment: Alignment.bottomRight,
                child: Text(
                  timeStr,
                  style: TextStyle(
                    fontSize: 12,
                    color: isMe ? Colors.white.withValues(alpha: 0.7) : Colors.grey.shade500,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildMessageInput(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            offset: const Offset(0, -2),
            blurRadius: 8,
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            Container(
              decoration: const BoxDecoration(
                color: Color(0xFFF3E8FF),
                shape: BoxShape.circle,
              ),
              child: IconButton(
                icon: const Icon(Icons.auto_awesome, color: Color(0xFF7C3AED), size: 20),
                tooltip: 'Asistente BIFF de Mediación IA',
                onPressed: () async {
                  final result = await Navigator.of(context).push<String>(
                    MaterialPageRoute(
                      builder: (_) => AiChatScreen(initialDraft: _messageController.text),
                    ),
                  );
                  if (result != null && result.isNotEmpty && mounted) {
                    setState(() {
                      _messageController.text = result;
                    });
                  }
                },
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFF5F7FA),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: theme.colorScheme.outline.withValues(alpha: 0.2)),
                ),
                child: TextField(
                  controller: _messageController,
                  decoration: const InputDecoration(
                    hintText: 'Escribe un mensaje...',
                    border: InputBorder.none,
                    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                  maxLines: null,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _sendMessage(),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Container(
              decoration: BoxDecoration(
                color: theme.colorScheme.primary,
                shape: BoxShape.circle,
              ),
              child: IconButton(
                icon: _isSending
                    ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : const Icon(Icons.send, color: Colors.white),
                onPressed: _isSending ? null : _sendMessage,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
