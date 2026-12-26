import '../demo/demo_mode.dart';
import '../widgets/app_illustration.dart';
import '../widgets/family_avatar.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../models/home_summary.dart';
import '../services/family_service.dart';
import '../services/auth_service.dart';
import '../services/pdf_report_service.dart';
import '../services/notification_service.dart';
import '../theme/app_theme.dart';
import '../widgets/shimmer_loader.dart';
import '../widgets/empty_state_card.dart';
import '../widgets/biff_composer.dart';
import '../widgets/message_filter_bar.dart';
import '../widgets/state_view.dart';
import '../models/message_topics.dart';
import '../widgets/micro_motion.dart';
import '../models/biff_analyzer.dart';
import 'package:open_filex/open_filex.dart';
import 'ai_chat_screen.dart';
import '../widgets/app_notice.dart';
import '../widgets/app_motion.dart';
import '../models/pinned_agreement.dart';
import '../widgets/pinned_agreement_banner.dart';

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

  /// Texto en vuelo: se muestra como «Enviando…» (sin hora) hasta que el
  /// servidor confirme. Nunca se pinta como enviado antes.
  String? _pendingText;
  bool _isExporting = false;
  Timer? _pollTimer;
  final _composerKey = GlobalKey<BiffComposerState>();
  final List<Map<String, dynamic>> _failed = [];
  String? _otherParentName;
  String? _otherParentPhotoUrl;
  String? _otherParentAvatarId;
  String? _otherParentSeed;
  bool _animateNextSent = false;
  MessageTopic? _topic;
  String _query = '';
  final _searchController = TextEditingController();
  Set<String> _enterIds = <String>{};
  PinnedAgreement? _pinned;
  final Map<String, GlobalKey> _bubbleKeys = {};

  Future<void> _loadPinned() async {
    final fid = familyService.familyId;
    if (fid == null) return;
    final local = await PinnedAgreementStore.load(fid);
    if (mounted && local != null) setState(() => _pinned = local);
    final server = await familyService.fetchPinnedMessage();
    if (!server.reachable) return; // sin red/API: se queda la marca local
    var p = server.pinned;
    if (p == null && local != null && !DemoMode.instance.active) {
      // Marca local previa a la sincronizacion: se sube una vez.
      final ok = await familyService.pinChatMessage(local.messageId);
      p = ok ? local.copyWith(synced: true) : local;
    }
    if (p != null && p.synced) await PinnedAgreementStore.save(fid, p);
    if (p == null) await PinnedAgreementStore.clear(fid);
    if (mounted) setState(() => _pinned = p);
  }

  Future<void> _pinMessage(Map<String, dynamic> msg) async {
    final fid = familyService.familyId;
    final id = msg['id']?.toString();
    if (fid == null || id == null) return;
    final user = authService.currentUser;
    final a = PinnedAgreement(
      messageId: id,
      text: (msg['content'] ?? '').toString(),
      messageAt: _msgDate(msg),
      pinnedById: user?.id,
      pinnedByName: user?.displayName ?? '',
      pinnedAt: DateTime.now(),
    );
    final synced = await familyService.pinChatMessage(id);
    final saved = a.copyWith(synced: synced);
    await PinnedAgreementStore.save(fid, saved);
    if (!mounted) return;
    setState(() => _pinned = saved);
    showAppToast(
      context,
      synced
          ? 'Acuerdo fijado para ambos.'
          : 'Acuerdo fijado en este dispositivo (sin conexión con el servidor).',
    );
  }

  Future<void> _unpin() async {
    final fid = familyService.familyId;
    if (fid == null) return;
    final wasSynced = _pinned?.synced ?? false;
    final ok = !wasSynced || await familyService.unpinChatMessage();
    await PinnedAgreementStore.clear(fid);
    if (mounted) setState(() => _pinned = null);
    if (!ok && wasSynced && mounted) {
      showAppToast(
        context,
        'Se quitó aquí; sin conexión, el servidor la conserva hasta reintentar.',
      );
    }
  }

  Future<void> _showMessageActions(Map<String, dynamic> msg) async {
    final id = msg['id']?.toString();
    if (id == null) return;
    final isPinned = _pinned?.messageId == id;
    final pick = await showModalBottomSheet<bool>(sheetAnimationStyle: AppMotion.sheetStyle(context), 
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      builder: (_) => SafeArea(
        child: ListTile(
          key: const Key('message-action-pin'),
          minVerticalPadding: 12,
          leading: const Icon(PhosphorIconsRegular.pushPin),
          title: Text(isPinned ? 'Quitar acuerdo fijado' : 'Fijar como acuerdo'),
          subtitle: const Text('El otro progenitor también lo verá.'),
          onTap: () => Navigator.pop(context, true),
        ),
      ),
    );
    if (pick != true) return;
    if (isPinned) {
      await _unpin();
    } else {
      await _pinMessage(msg);
    }
  }

  void _goToOriginal() {
    final id = _pinned?.messageId;
    if (id == null) return;
    final idx = _messages.indexWhere((m) => m['id']?.toString() == id);
    if (idx < 0) {
      showAppToast(
        context,
        'El mensaje original no está en el historial cargado.',
      );
      return;
    }
    if (_filtering) _clearFilters();
    void reveal() {
      final ctx = _bubbleKeys[id]?.currentContext;
      if (ctx == null || !ctx.mounted) return;
      Scrollable.ensureVisible(
        ctx,
        alignment: 0.3,
        duration: AppMotion.reduced(context)
            ? Duration.zero
            : const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_bubbleKeys[id]?.currentContext != null) return reveal();
      if (_scrollController.hasClients) {
        final max = _scrollController.position.maxScrollExtent;
        _scrollController.jumpTo(
          _messages.length <= 1 ? 0 : max * idx / (_messages.length - 1),
        );
      }
      WidgetsBinding.instance.addPostFrameCallback((_) => reveal());
    });
  }

  @override
  void initState() {
    super.initState();
    _loadPinned();
    _loadMessages();
    _pollTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (mounted) _silentReloadMessages();
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _messageController.dispose();
    _searchController.dispose();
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
    final results = await Future.wait([
      familyService.fetchChatMessages(),
      familyService.fetchMembers().catchError((_) => <Map<String, dynamic>>[]),
    ]);
    if (!mounted) return;
    final messages = results[0] as List<dynamic>? ?? [];
    final members = results[1] as List<Map<String, dynamic>>? ?? [];
    final myId = familyService.currentUserId;
    final other = otherParentMember(myUserId: myId, members: members);
    final oldIds = {for (final m in _messages) m['id']?.toString()};
    setState(() {
      if (_animateNextSent) {
        _enterIds = {
          for (final m in messages)
            if (m['id'] != null && !oldIds.contains(m['id'].toString()))
              m['id'].toString(),
        };
        _animateNextSent = false;
      }
      _messages = messages;
      _otherParentName = otherParentFirstName(myUserId: myId, members: members);
      _otherParentPhotoUrl = (other?['photoUrl'] ?? other?['photo_url'])
          ?.toString();
      _otherParentAvatarId = (other?['avatarId'] ?? other?['avatar_id'])
          ?.toString();
      _otherParentSeed = (other?['userId'] ?? other?['user_id'] ?? other?['id'])
          ?.toString();
      _isLoading = false;
    });
    _scrollToBottom();
  }

  bool get _filtering => _topic != null || _query.trim().isNotEmpty;

  void _clearFilters() {
    _searchController.clear();
    setState(() {
      _topic = null;
      _query = '';
    });
  }

  Future<void> _exportChatPdf() async {
    // Demo: exportar es accion real; pide crear cuenta.
    if (DemoMode.instance.gate('export-chat')) return;
    if (_messages.isEmpty) {
      showAppToast(context, 'Aún no hay mensajes para exportar. Cuando conversen, aquí tendrás tu historial.', duration: const Duration(seconds: 5));
      return;
    }

    final user = authService.currentUser;
    final familyName = user?.displayName != null
        ? 'Familia de ${user!.displayName}'
        : 'Núcleo Familiar';

    showModalBottomSheet(sheetAnimationStyle: AppMotion.sheetStyle(context), 
      context: context,
      backgroundColor: Theme.of(context).brightness == Brightness.dark
          ? AppTheme.surfaceDark
          : AppTheme.surfaceLight,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.r32),
        ),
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
                      color: isSheetDark
                          ? AppTheme.outlineDark
                          : AppTheme.outlineLight,
                      borderRadius: AppRadius.br12,
                    ),
                  ),
                ),
                AppSpacing.v16,
                Row(
                  children: [
                    Icon(
                      PhosphorIconsRegular.fileText,
                      color: sheetTheme.colorScheme.primary,
                      size: 24,
                    ),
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
                    color: isSheetDark
                        ? AppTheme.onSurfaceVariantDark
                        : AppTheme.onSurfaceVariantLight,
                    height: 1.3,
                  ),
                ),
                AppSpacing.v16,
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Container(
                    padding: const EdgeInsets.all(AppSpacing.s8),
                    decoration: BoxDecoration(
                      color: sheetTheme.colorScheme.primary.withValues(
                        alpha: 0.1,
                      ),
                      borderRadius: AppRadius.br12,
                    ),
                    child: Icon(
                      PhosphorIconsRegular.downloadSimple,
                      color: sheetTheme.colorScheme.primary,
                      size: 20,
                    ),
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
                      color: isSheetDark
                          ? AppTheme.onSurfaceVariantDark
                          : AppTheme.onSurfaceVariantLight,
                    ),
                  ),
                  onTap: () async {
                    Navigator.pop(ctx);
                    setState(() => _isExporting = true);
                    try {
                      final path = await pdfReportService
                          .downloadChatReportToDevice(
                            familyName: familyName,
                            messages: _messages,
                          );
                      if (mounted) {
                        showAppToast(context, 'Reporte guardado en Descargas:\n$path', duration: const Duration(seconds: 6), action: SnackBarAction(
                              label: 'ABRIR',
                              textColor: AppTheme.onColor(AppTheme.secondaryDark),
                              onPressed: () {
                                OpenFilex.open(path);
                              },
                            ));
                      }
                    } catch (e) {
                      if (mounted) {
                        showAppToast(context, 'No pudimos descargar el reporte. Inténtalo de nuevo.');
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
                      color: sheetTheme.colorScheme.primary.withValues(
                        alpha: 0.1,
                      ),
                      borderRadius: AppRadius.br12,
                    ),
                    child: Icon(
                      PhosphorIconsRegular.shareNetwork,
                      color: sheetTheme.colorScheme.primary,
                      size: 20,
                    ),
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
                      color: isSheetDark
                          ? AppTheme.onSurfaceVariantDark
                          : AppTheme.onSurfaceVariantLight,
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
                        showAppToast(context, 'No pudimos generar el PDF. Inténtalo de nuevo.');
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

  Future<bool> _confirmHostile() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Revisa el tono'),
        content: const Text(
          'Este mensaje suena hostil. ¿Seguro que quieres enviarlo?',
        ),
        actions: [
          TextButton(
            style: TextButton.styleFrom(minimumSize: const Size(64, 48)),
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('No'),
          ),
          TextButton(
            style: TextButton.styleFrom(minimumSize: const Size(64, 48)),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sí'),
          ),
        ],
      ),
    );
    return ok == true;
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _isSending) return;

    final composer = _composerKey.currentState;
    if (composer != null && composer.reviewOn) {
      final a = analyzeMessage(text, mode: composer.mode);
      if (a.isHostile && !await _confirmHostile()) return;
      if (!mounted) return;
    }

    setState(() {
      _isSending = true;
      _pendingText = text;
    });
    _scrollToBottom();
    final success = await familyService.sendChatMessage(text);
    if (mounted) setState(() => _pendingText = null);
    if (success) {
      HapticFeedback.lightImpact();
      _messageController.clear();
      if (mounted) {
        showSuccessToast(
          context,
          DemoMode.instance.active
              ? 'Mensaje guardado en el demo. No se envía a nadie.'
              : 'Mensaje enviado. Gracias por cuidar el tono.',
        );
      }
      _animateNextSent = true;
      await _loadMessages();
    } else if (mounted && !DemoMode.instance.active) {
      HapticFeedback.heavyImpact();
      _messageController.clear();
      setState(() {
        _failed.add({
          'content': text,
          'created_at': DateTime.now().toIso8601String(),
        });
      });
      _scrollToBottom();
    }
    if (mounted) setState(() => _isSending = false);
  }

  Future<void> _retryFailed(Map<String, dynamic> msg) async {
    if (_isSending) return;
    setState(() {
      _isSending = true;
      _pendingText = msg['content'] as String;
    });
    final ok = await familyService.sendChatMessage(msg['content'] as String);
    if (!mounted) return;
    setState(() => _pendingText = null);
    if (ok) {
      HapticFeedback.lightImpact();
      _failed.remove(msg);
      await _loadMessages();
    } else {
      HapticFeedback.heavyImpact();
      showAppToast(context, 'Todavía no salió. Revisa tu conexión y lo intentamos otra vez.', duration: const Duration(seconds: 5));
    }
    if (mounted) setState(() => _isSending = false);
  }

  static const _meses = [
    'ene',
    'feb',
    'mar',
    'abr',
    'may',
    'jun',
    'jul',
    'ago',
    'sep',
    'oct',
    'nov',
    'dic',
  ];

  DateTime? _msgDate(dynamic msg) {
    final raw = msg['created_at'] ?? msg['createdAt'];
    if (raw == null) return null;
    try {
      return DateTime.parse(raw.toString()).toLocal();
    } catch (_) {
      return null;
    }
  }

  String _dayLabel(DateTime d) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(d.year, d.month, d.day);
    final diff = today.difference(day).inDays;
    if (diff == 0) return 'Hoy';
    if (diff == 1) return 'Ayer';
    return '${d.day} ${_meses[d.month - 1]} ${d.year}';
  }

  Widget _dateSeparator(DateTime d, bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s12),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.s12,
            vertical: AppSpacing.s4,
          ),
          decoration: BoxDecoration(
            color: isDark
                ? AppTheme.surfaceElevatedDark
                : AppTheme.outlineLight,
            borderRadius: AppRadius.br12,
          ),
          child: Text(
            _dayLabel(d),
            style: AppTypography.sans(
              fontSize: AppTypography.caption12,
              fontWeight: FontWeight.w600,
              color: isDark
                  ? AppTheme.onSurfaceVariantDark
                  : AppTheme.onSurfaceVariantLight,
            ),
          ),
        ),
      ),
    );
  }

  Widget _pendingBubble(ThemeData theme, bool isDark) {
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        key: const Key('chat-pending-bubble'),
        margin: const EdgeInsets.only(bottom: AppSpacing.s12),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        padding: const EdgeInsets.all(AppSpacing.s12),
        decoration: BoxDecoration(
          color: isDark ? AppTheme.surfaceElevatedDark : AppTheme.surfaceLight,
          borderRadius: AppRadius.br16,
          border: Border.all(color: theme.colorScheme.outline),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              _pendingText!,
              style: AppTypography.sans(
                fontSize: AppTypography.body16,
                color: theme.colorScheme.onSurfaceVariant,
                height: 1.35,
              ),
            ),
            AppSpacing.v4,
            Semantics(
              liveRegion: true,
              child: Text(
                'Enviando…',
                style: AppTypography.sans(
                  fontSize: AppTypography.caption12,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _failedBubble(Map<String, dynamic> msg, ThemeData theme, bool isDark) {
    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSpacing.s12),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        padding: const EdgeInsets.all(AppSpacing.s12),
        decoration: BoxDecoration(
          color: isDark ? AppTheme.surfaceElevatedDark : AppTheme.surfaceLight,
          borderRadius: AppRadius.br16,
          border: Border.all(color: AppTheme.errorColor),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              msg['content'] as String,
              style: AppTypography.sans(
                fontSize: AppTypography.body16,
                color: theme.colorScheme.onSurface,
                height: 1.35,
              ),
            ),
            AppSpacing.v8,
            TextButton.icon(
              style: TextButton.styleFrom(
                minimumSize: const Size(44, 44),
                foregroundColor: AppTheme.errorColor,
              ),
              onPressed: _isSending ? null : () => _retryFailed(msg),
              icon: const Icon(PhosphorIconsRegular.warningCircle, size: 20),
              label: const Text('No enviado · Reintentar'),
            ),
            Text(
              'Pendiente de sincronizar. No cuenta como enviado hasta que el servidor lo confirme.',
              textAlign: TextAlign.right,
              style: AppTypography.sans(
                fontSize: AppTypography.caption12,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ],
        ),
      ),
    );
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
              icon: PhosphorIconsRegular.usersThree,
              illustration: AppIllustrations.family,
              title: 'Primero, su espacio familiar',
              description:
                  'Cuando configures tu familia en Ajustes, aquí podrán hablar con calma y sin perder nada de vista.',
            ),
          ),
        ),
      );
    }

    final isDark = theme.brightness == Brightness.dark;
    final visible = filterMessages(_messages, topic: _topic, query: _query);

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        titleSpacing: 0,
        title: Row(
          children: [
            FamilyAvatar(
              variant: _otherParentSeed != null
                  ? FamilyAvatarVariant.resolveAdult(
                      avatarId: _otherParentAvatarId,
                      seed: _otherParentSeed!,
                    )
                  : (FamilyAvatarVariant.fromId(_otherParentAvatarId) ??
                        FamilyAvatarVariant.adultNeutral),
              radius: 17,
              photoUrl: _otherParentPhotoUrl,
              avatarId: _otherParentAvatarId,
              displayName: _otherParentName,
            ),
            AppSpacing.h8,
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    _otherParentName != null
                        ? 'Chat con $_otherParentName'
                        : 'Chat Familiar',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.display(
                      fontSize: AppTypography.body16,
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.onSurface,
                    ),
                  ),
                  Text(
                    'Historial verificable · Tono BIFF',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.sans(
                      fontSize: AppTypography.caption12,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        elevation: 0,
        actions: [
          IconButton(
            icon: _isExporting
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(PhosphorIconsRegular.filePdf, size: 20),
            tooltip: 'Exportar historial legal a PDF',
            onPressed: _isExporting ? null : _exportChatPdf,
          ),
          IconButton(tooltip: 'Actualizar mensajes', 
            icon: const Icon(PhosphorIconsRegular.arrowsClockwise, size: 20),
            onPressed: () {
              setState(() => _isLoading = true);
              _loadMessages();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          AnimatedPresence(
            child: _pinned == null
                ? null
                : PinnedAgreementBanner(
                    key: const ValueKey('pinned-banner'),
                    agreement: _pinned!,
                    myUserId: myUserId,
                    onViewOriginal: _goToOriginal,
                    onUnpin: _unpin,
                  ),
          ),
          if (!_isLoading && _messages.isNotEmpty)
            MessageFilterBar(
              topic: _topic,
              onTopic: (t) => setState(() => _topic = t),
              searchController: _searchController,
              onQuery: (q) => setState(() => _query = q),
            ),
          Expanded(
            child: _isLoading
                ? const ShimmerBubbleList(count: 5)
                : (_messages.isEmpty && _failed.isEmpty && _pendingText == null)
                ? Center(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(AppSpacing.s16),
                      child: EmptyStateCard(
                        icon: PhosphorIconsRegular.chatCircle,
                        illustration: AppIllustrations.firstMessage,
                        title: 'Un buen primer mensaje',
                        description:
                            'Nadie ha escrito todavía. Un saludo breve y amable es suficiente para empezar; el análisis de tono te acompaña.',
                        actionLabel: 'Pedir ayuda para redactar',
                        onActionPressed: () async {
                          if (DemoMode.instance.gate('ai')) return;
                          final result = await Navigator.of(context)
                              .push<String>(
                                MaterialPageRoute(
                                  builder: (_) => AiChatScreen(
                                    initialDraft: _messageController.text,
                                  ),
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
                : (_filtering && visible.isEmpty)
                ? AppStateView.noResults(
                    key: const Key('chat-no-results'),
                    message:
                        'Ningún mensaje coincide con la búsqueda o el tema elegido. Tu historial completo sigue intacto.',
                    onAction: _clearFilters,
                  )
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(AppSpacing.s16),
                    itemCount:
                        visible.length +
                        (_filtering ? 0 : _failed.length) +
                        (_filtering || _pendingText == null ? 0 : 1),
                    itemBuilder: (context, index) {
                      if (index >= visible.length) {
                        final fi = index - visible.length;
                        if (fi >= _failed.length) {
                          return _pendingBubble(theme, isDark);
                        }
                        return _failedBubble(_failed[fi], theme, isDark);
                      }
                      final msg = visible[index];
                      final isMe = msg['sender_user_id'] == myUserId;
                      final d = _msgDate(msg);
                      final prev = index > 0
                          ? _msgDate(visible[index - 1])
                          : null;
                      final newDay =
                          d != null &&
                          (prev == null ||
                              prev.year != d.year ||
                              prev.month != d.month ||
                              prev.day != d.day);
                      final msgId = msg['id']?.toString();
                      final built = KeyedSubtree(
                        key: msgId == null
                            ? null
                            : _bubbleKeys.putIfAbsent(msgId, () => GlobalKey()),
                        child: Semantics(
                          onLongPressHint: 'Fijar como acuerdo',
                          child: GestureDetector(
                            onLongPress: msgId == null
                                ? null
                                : () => _showMessageActions(
                                    Map<String, dynamic>.from(msg),
                                  ),
                            child: _buildMessageBubble(
                              msg,
                              isMe,
                              theme,
                              isDark,
                            ),
                          ),
                        ),
                      );
                      final bubble = msgId != null && _enterIds.contains(msgId)
                          ? ScaleInEntry(
                              key: ValueKey('sent_$msgId'),
                              child: built,
                            )
                          : built;
                      if (!newDay) return bubble;
                      return Column(
                        children: [_dateSeparator(d, isDark), bubble],
                      );
                    },
                  ),
          ),
          BiffComposer(
            key: _composerKey,
            controller: _messageController,
            isSending: _isSending,
            onSend: _sendMessage,
          ),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(
    Map<String, dynamic> msg,
    bool isMe,
    ThemeData theme,
    bool isDark,
  ) {
    final palette = AppTheme.of(context);
    final text = msg['content']?.toString() ?? '';
    final sender = msg['sender_name']?.toString() ?? (isMe ? 'Tú' : 'Otro progenitor');
    final roleBadge = 'Otro progenitor';
    final roleColor = palette.primarySoft;
    final roleTextColor = palette.primary;

    final rawDate = msg['created_at'] ?? msg['createdAt'];
    String timeStr = '';
    if (rawDate != null) {
      try {
        final dt = DateTime.parse(rawDate.toString()).toLocal();
        timeStr = messageStamp(dt);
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
              Wrap(
                spacing: AppSpacing.s8,
                runSpacing: AppSpacing.s4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    sender,
                    style: AppTypography.sans(
                      color: theme.colorScheme.primary,
                      fontSize: AppTypography.label14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  // Si el nombre ya es el rol, no se repite (ni se anuncia 2 veces).
                  if (sender != roleBadge)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.s8,
                        vertical: 2,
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
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      timeStr,
                      style: AppTypography.mono(
                        fontSize: AppTypography.caption12,
                        color: isMe
                            ? Colors.white.withValues(alpha: 0.82)
                            : palette.onSurfaceVariant,
                      ),
                    ),
                    if (isMe) ...[
                      const SizedBox(width: 4),
                      Icon(
                        // Demo: una sola palomita (guardado local, no entregado).
                        DemoMode.instance.active
                            ? PhosphorIconsRegular.check
                            : PhosphorIconsRegular.checks,
                        size: 14,
                        color: Colors.white.withValues(alpha: 0.88),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
