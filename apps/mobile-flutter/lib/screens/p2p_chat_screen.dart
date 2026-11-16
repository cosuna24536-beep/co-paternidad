import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../services/family_service.dart';
import '../services/auth_service.dart';
import '../services/pdf_report_service.dart';
import '../services/notification_service.dart';
import '../theme/app_theme.dart';
import '../widgets/shimmer_loader.dart';
import '../widgets/empty_state_card.dart';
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
      backgroundColor: Theme.of(context).brightness == Brightness.dark
          ? AppTheme.surfaceDark
          : AppTheme.surfaceLight,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.r32)),
      ),
      builder: (ctx) {
        final sheetTheme = Theme.of(ctx);
        final isSheetDark = sheetTheme.brightness == Brightness.dark;
        return SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.s16,
            vertical: AppSpacing.s16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: isSheetDark ? AppTheme.outlineDark : AppTheme.outlineLight,
                    borderRadius: AppRadius.br12,
                  ),
                ),
              ),
              AppSpacing.v16,
              Row(
                children: [
                  Icon(Icons.description_outlined, color: sheetTheme.colorScheme.primary, size: 24),
                  AppSpacing.h8,
                  Expanded(
                    child: Text(
                      'Reporte de Comunicaciones',
                      style: AppTypography.sans(
                        fontSize: AppTypography.body16,
                        fontWeight: FontWeight.w700,
                        color: sheetTheme.colorScheme.onSurface,
                      ),
                    ),
                  ),
                ],
              ),
              AppSpacing.v8,
              Text(
                'Documentación informativa de apoyo familiar para claridad en acuerdos. Carece de validez oficial por ley ni sustituye resoluciones judiciales.',
                style: AppTypography.sans(
                  fontSize: AppTypography.caption12,
                  color: isSheetDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight,
                  height: 1.3,
                ),
              ),
              AppSpacing.v16,
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Container(
                  padding: const EdgeInsets.all(AppSpacing.s8),
                  decoration: BoxDecoration(
                    color: sheetTheme.colorScheme.primary.withValues(alpha: 0.1),
                    borderRadius: AppRadius.br12,
                  ),
                  child: Icon(Icons.download_rounded, color: sheetTheme.colorScheme.primary, size: 20),
                ),
                title: Text(
                  'Descargar en el dispositivo',
                  style: AppTypography.sans(
                    fontWeight: FontWeight.w700,
                    fontSize: AppTypography.label14,
                    color: sheetTheme.colorScheme.onSurface,
                  ),
                ),
                subtitle: Text(
                  'Guarda el PDF directamente en tu carpeta de Descargas',
                  style: AppTypography.sans(
                    fontSize: AppTypography.caption12,
                    color: isSheetDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight,
                  ),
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
                  padding: const EdgeInsets.all(AppSpacing.s8),
                  decoration: BoxDecoration(
                    color: sheetTheme.colorScheme.primary.withValues(alpha: 0.1),
                    borderRadius: AppRadius.br12,
                  ),
                  child: Icon(Icons.share_rounded, color: sheetTheme.colorScheme.primary, size: 20),
                ),
                title: Text(
                  'Compartir PDF / Imprimir',
                  style: AppTypography.sans(
                    fontWeight: FontWeight.w700,
                    fontSize: AppTypography.label14,
                    color: sheetTheme.colorScheme.onSurface,
                  ),
                ),
                subtitle: Text(
                  'Enviar a través de correo, Drive u otra aplicación',
                  style: AppTypography.sans(
                    fontSize: AppTypography.caption12,
                    color: isSheetDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight,
                  ),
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
              AppSpacing.v8,
            ],
          ),
        ),
      );
      },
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
      HapticFeedback.lightImpact();
      _messageController.clear();
      await _loadMessages();
    } else if (mounted) {
      HapticFeedback.heavyImpact();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No se envió el mensaje. Tu texto sigue aquí; inténtalo de nuevo.'),
        ),
      );
    }
    if (mounted) setState(() => _isSending = false);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final myUserId = authService.currentUser?.id;

    if (familyService.familyId == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('Chat Familiar'), elevation: 0),
        body: const Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(AppSpacing.s16),
            child: EmptyStateCard(
              icon: Icons.family_restroom_outlined,
              title: 'Sin familia registrada',
              description: 'Configura tu espacio familiar en Ajustes para habilitar la comunicación directa.',
            ),
          ),
        ),
      );
    }

    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('Chat Familiar', style: TextStyle(fontWeight: FontWeight.bold)),
        elevation: 0,
        actions: [
          IconButton(
            icon: _isExporting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.picture_as_pdf_outlined, size: 20),
            tooltip: 'Exportar historial legal a PDF',
            onPressed: _isExporting ? null : _exportChatPdf,
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded, size: 20),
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
                ? ListView.builder(
                    padding: const EdgeInsets.all(AppSpacing.s16),
                    itemCount: 4,
                    itemBuilder: (_, _) => const ShimmerListCard(),
                  )
                : _messages.isEmpty
                    ? Center(
                        child: SingleChildScrollView(
                          padding: const EdgeInsets.all(AppSpacing.s16),
                          child: EmptyStateCard(
                            icon: Icons.chat_bubble_outline_rounded,
                            title: 'Aún no hay mensajes',
                            description: 'Inicia la conversación con respeto y claridad usando el filtro BIFF.',
                            actionLabel: 'Redactar con Asistente IA',
                            onActionPressed: () async {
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
                      )
                    : ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.all(AppSpacing.s16),
                        itemCount: _messages.length,
                        itemBuilder: (context, index) {
                          final msg = _messages[index];
                          final isMe = msg['sender_user_id'] == myUserId;
                          return _buildMessageBubble(
                            msg,
                            isMe,
                            theme,
                            isDark,
                          );
                        },
                      ),
          ),
          _buildMessageInput(theme, isDark),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(Map<String, dynamic> msg, bool isMe, ThemeData theme, bool isDark) {
    final text = msg['content']?.toString() ?? '';
    final sender = msg['sender_name']?.toString() ?? (isMe ? 'Tú' : 'Usuario');
    final isMother = sender.toLowerCase().contains('maria') || sender.toLowerCase().contains('mam');
    final roleBadge = isMother ? 'Mamá' : 'Papá';
    final roleColor = isMother
        ? (isDark ? const Color(0xFF831843).withValues(alpha: 0.45) : const Color(0xFFFCE8EF))
        : (isDark ? const Color(0xFF1E3A8A).withValues(alpha: 0.45) : const Color(0xFFE8F1FC));
    final roleTextColor = isMother
        ? (isDark ? const Color(0xFFF472B6) : const Color(0xFFC2185B))
        : (isDark ? const Color(0xFF93C5FD) : const Color(0xFF1565C0));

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
        margin: const EdgeInsets.only(bottom: AppSpacing.s12),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        decoration: BoxDecoration(
          color: isMe
              ? theme.colorScheme.primary
              : (isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight),
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(AppRadius.r16),
            topRight: const Radius.circular(AppRadius.r16),
            bottomLeft: Radius.circular(isMe ? AppRadius.r16 : AppRadius.r12),
            bottomRight: Radius.circular(isMe ? AppRadius.r12 : AppRadius.r16),
          ),
          border: isMe
              ? null
              : Border.all(
                  color: isDark ? AppTheme.outlineDark : AppTheme.outlineLight,
                  width: 1,
                ),
        ),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.s16,
          vertical: AppSpacing.s12,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!isMe) ...[
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    sender,
                    style: AppTypography.sans(
                      color: theme.colorScheme.primary,
                      fontSize: AppTypography.label14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  AppSpacing.h8,
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.s8,
                      vertical: AppSpacing.s4,
                    ),
                    decoration: BoxDecoration(
                      color: roleColor,
                      borderRadius: AppRadius.br12,
                    ),
                    child: Text(
                      roleBadge,
                      style: AppTypography.sans(
                        fontSize: AppTypography.caption12,
                        fontWeight: FontWeight.w700,
                        color: roleTextColor,
                      ),
                    ),
                  ),
                ],
              ),
              AppSpacing.v8,
            ],
            Text(
              text,
              style: AppTypography.sans(
                color: isMe ? Colors.white : theme.colorScheme.onSurface,
                fontSize: AppTypography.body16,
                height: 1.35,
              ),
            ),
            if (timeStr.isNotEmpty) ...[
              AppSpacing.v4,
              Align(
                alignment: Alignment.bottomRight,
                child: Text(
                  timeStr,
                  style: AppTypography.mono(
                    fontSize: AppTypography.caption12,
                    color: isMe
                        ? Colors.white.withValues(alpha: 0.78)
                        : (isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildMessageInput(ThemeData theme, bool isDark) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.s16,
        vertical: AppSpacing.s12,
      ),
      decoration: BoxDecoration(
        color: isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight,
        border: Border(
          top: BorderSide(
            color: isDark ? AppTheme.outlineDark : AppTheme.outlineLight,
            width: 1,
          ),
        ),
      ),
      child: SafeArea(
        child: Row(
          children: [
            Container(
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: IconButton(
                constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
                icon: Icon(Icons.auto_awesome_outlined, color: theme.colorScheme.primary, size: 20),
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
            AppSpacing.h8,
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  color: isDark ? AppTheme.surfaceElevatedDark : const Color(0xFFF5F7FA),
                  borderRadius: AppRadius.br24,
                  border: Border.all(
                    color: isDark ? AppTheme.outlineDark : AppTheme.outlineLight,
                  ),
                ),
                child: TextField(
                  controller: _messageController,
                  style: AppTypography.sans(
                    fontSize: AppTypography.label14,
                    color: theme.colorScheme.onSurface,
                  ),
                  decoration: InputDecoration(
                    hintText: 'Escribe un mensaje...',
                    hintStyle: AppTypography.sans(
                      fontSize: AppTypography.label14,
                      color: isDark ? AppTheme.onSurfaceVariantDark : AppTheme.onSurfaceVariantLight,
                    ),
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    filled: false,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.s16,
                      vertical: AppSpacing.s12,
                    ),
                  ),
                  maxLines: null,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _sendMessage(),
                ),
              ),
            ),
            AppSpacing.h12,
            Container(
              decoration: BoxDecoration(
                color: theme.colorScheme.primary,
                shape: BoxShape.circle,
              ),
              child: IconButton(
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                icon: _isSending
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                      )
                    : const Icon(Icons.send_rounded, color: Colors.white, size: 20),
                onPressed: _isSending ? null : _sendMessage,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
