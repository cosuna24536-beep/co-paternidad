import '../demo/demo_mode.dart';
import '../widgets/app_illustration.dart';
import '../widgets/family_avatar.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:flutter/material.dart';
import '../widgets/coach_mark.dart';
import '../app_features.dart';
import '../models/home_summary.dart';
import '../services/family_service.dart';
import '../theme/app_theme.dart';
import 'main_screen.dart';
import 'p2p_chat_screen.dart';
import '../widgets/app_feedback.dart';
import '../widgets/shimmer_loader.dart';
import '../widgets/app_empty_state.dart';
import 'settings_screen.dart';
import '../widgets/error_retry_card.dart';
import '../widgets/app_motion.dart';

/// Hora legible local para la lista: "18:05" hoy, "Ayer" o "17/11".
String formatMessageListTime(String raw, {DateTime? now}) {
  final parsed = DateTime.tryParse(raw);
  if (parsed == null) return '';
  final d = parsed.toLocal();
  final n = now ?? DateTime.now();
  final diff = DateTime(n.year, n.month, n.day)
      .difference(DateTime(d.year, d.month, d.day))
      .inDays;
  if (diff == 0) {
    return '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }
  if (diff == 1) return 'Ayer';
  return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}';
}

class MessagesScreen extends StatefulWidget {
  const MessagesScreen({super.key});

  @override
  State<MessagesScreen> createState() => _MessagesScreenState();
}

class _MessagesScreenState extends State<MessagesScreen> {
  bool _isLoading = true;
  List<dynamic> _familyMessages = [];
  String? _otherParentName;
  String? _otherParentPhotoUrl;
  String? _otherParentAvatarId;
  String? _otherParentSeed;
  bool _hasCoParent = false;
  int _unreadCount = 0;

  @override
  void initState() {
    super.initState();
    _loadMessages();
  }

  Future<void> _loadMessages() async {
    final results = await Future.wait([
      familyService.fetchChatMessages(),
      familyService.fetchMembers().catchError((_) => <Map<String, dynamic>>[]),
      familyService.fetchChatUnread().catchError((_) => null),
    ]);
    if (!mounted) return;
    final messages = results[0] as List<dynamic>? ?? [];
    final members = results[1] as List<Map<String, dynamic>>? ?? [];
    final unread = results[2] as ({int count, String? senderName})?;
    final myId = familyService.currentUserId;
    final other = otherParentMember(myUserId: myId, members: members);
    setState(() {
      _familyMessages = messages;
      _otherParentName = otherParentFirstName(myUserId: myId, members: members);
      _otherParentPhotoUrl = (other?['photoUrl'] ?? other?['photo_url'])?.toString();
      _otherParentAvatarId = (other?['avatarId'] ?? other?['avatar_id'])?.toString();
      _otherParentSeed = (other?['userId'] ?? other?['user_id'] ?? other?['id'])?.toString();
      _hasCoParent = other != null;
      _unreadCount = unread?.count ?? 0;
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final lastFamilyMessage = _familyMessages.isEmpty
        ? 'Aún no hay mensajes.'
        : (_familyMessages.last['content'] as String? ?? 'Mensaje familiar');
    final lastFamilyTime = _familyMessages.isEmpty
        ? ''
        : formatMessageListTime(
            (_familyMessages.last['createdAt'] ??
                    _familyMessages.last['created_at'] ??
                    '')
                .toString(),
          );

    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Image.asset('assets/images/logo.png', width: 26, height: 26),
            const SizedBox(width: 8),
            Text(
              'Mensajes',
              style: AppTypography.display(
                fontWeight: FontWeight.w700,
                color: theme.brightness == Brightness.dark
                    ? AppTheme.primaryDark
                    : AppTheme.primaryLight,
                fontSize: 20,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: Icon(
              PhosphorIconsRegular.bell,
              color: theme.colorScheme.onSurface,
            ),
            tooltip: 'Notificaciones',
            onPressed: () => openActivityCenter(context),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadMessages,
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            AppSpacing.s16,
            AppSpacing.s16,
            AppSpacing.s16,
            MediaQuery.of(context).padding.bottom + 112,
          ),
          children: staggerAll([
            Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.s16),
              child: Text(
                'Hablemos con calma',
                style: AppTypography.display(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurface,
                ),
              ),
            ),
            _isLoading
                ? const LoadingAnnouncement(child: ShimmerListCard())
                : familyService.failedFetches.contains('chat') && _familyMessages.isEmpty
                ? SizedBox(
                    height: 280,
                    child: ErrorRetryCard(
                      message: 'Algo se cruzó y no pudimos traer tus mensajes. Revisa tu conexión y vuelve a intentarlo.',
                      onRetry: () {
                        setState(() => _isLoading = true);
                        _loadMessages();
                      },
                    ),
                  )
                : CoachMarks.reportEmpty(CoachMarks.messages, _familyMessages.isEmpty)
                ? AppEmptyState(
                    icon: PhosphorIconsRegular.chatCircle,
                    illustration: AppIllustrations.messages,
                    title: 'Aquí empieza su conversación',
                    message: _hasCoParent
                        ? 'Todavía no hay mensajes, y está bien. Envía un primer saludo con calma y el bienestar de tu hijo/a al centro.'
                        : 'Todavía no hay mensajes, y está bien. Invita al otro padre o madre para hablar con calma y con el bienestar de tu hijo/a al centro.',
                    actionLabel: _hasCoParent
                        ? 'Escribir primer mensaje'
                        : 'Invitar al otro padre o madre',
                    onAction: () {
                      if (!_hasCoParent && DemoMode.instance.gate('invite')) {
                        return;
                      }
                      Navigator.of(context)
                          .push(
                            MaterialPageRoute(
                              builder: (_) => _hasCoParent
                                  ? const P2pChatScreen()
                                  : const SettingsScreen(),
                            ),
                          )
                          .then((_) => _loadMessages());
                    },
                  )
                : _buildChatItem(
                    context,
                    name: _otherParentName != null
                        ? 'Chat Familiar · $_otherParentName'
                        : 'Chat Familiar',
                    lastMessage: lastFamilyMessage,
                    time: lastFamilyTime,
                    unread: _unreadCount,
                    isAI: false,
                    onTap: () {
                      Navigator.of(context)
                          .push(
                            MaterialPageRoute(builder: (_) => const P2pChatScreen()),
                          )
                          .then((_) => _loadMessages());
                    },
                  ),
            if (aiFeatureEnabled)
              _buildChatItem(
                compact: true,
                context,
                name: 'Asistente de redacción',
                lastMessage: '¿No sabes cómo decirlo? Te ayudo a encontrar las palabras.',
                time: '',
                unread: 0,
                isAI: true,
                onTap: () {
                  MainScreen.openAi(context);
                },
              ),
          ]),
        ),
      ),
    );
  }

  Widget _buildChatItem(
    BuildContext context, {
    required String name,
    required String lastMessage,
    required String time,
    required int unread,
    required VoidCallback onTap,
    bool isAI = false,
    bool compact = false,
  }) {
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.only(bottom: AppSpacing.s16),
      shape: RoundedRectangleBorder(
        borderRadius: AppRadius.br24,
        side: BorderSide(
          color: theme.brightness == Brightness.dark
              ? AppTheme.outlineDark
              : AppTheme.outlineLight,
        ),
      ),
      child: ListTile(
        dense: compact,
        contentPadding: EdgeInsets.symmetric(
          horizontal: 16,
          vertical: compact ? 2 : 14,
        ),
        leading: Stack(
          children: [
            if (isAI)
              CircleAvatar(
                radius: compact ? 20 : 26,
                backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.1),
                child: Icon(
                  PhosphorIconsRegular.robot,
                  color: theme.colorScheme.primary,
                ),
              )
            else
              FamilyAvatar(
                variant: _otherParentSeed != null
                    ? FamilyAvatarVariant.resolveAdult(
                        avatarId: _otherParentAvatarId,
                        seed: _otherParentSeed!,
                      )
                    : (FamilyAvatarVariant.fromId(_otherParentAvatarId) ??
                        FamilyAvatarVariant.adultNeutral),
                radius: 30,
                photoUrl: _otherParentPhotoUrl,
                avatarId: _otherParentAvatarId,
                displayName: _otherParentName,
              ),
            if (isAI)
              Positioned(
                bottom: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    PhosphorIconsRegular.lightning,
                    size: 12,
                    color: theme.colorScheme.primary,
                  ),
                ),
              ),
          ],
        ),
        title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            lastMessage,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: theme.colorScheme.onSurfaceVariant,
              fontSize: 12,
            ),
          ),
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            if (time.isNotEmpty)
              Text(
                time,
                style: AppTypography.mono(
                  fontSize: AppTypography.caption12,
                  color: theme.brightness == Brightness.dark
                      ? AppTheme.onSurfaceVariantDark
                      : AppTheme.onSurfaceVariantLight,
                ),
              ),
            if (unread > 0)
              Container(
                key: const Key('messages-unread-badge'),
                margin: const EdgeInsets.only(top: 4),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  borderRadius: AppRadius.br12,
                ),
                child: Text(
                  unread.toString(),
                  style: AppTypography.mono(
                    color: AppTheme.onColor(theme.colorScheme.primary),
                    fontSize: AppTypography.caption12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              )
            else
              const Icon(PhosphorIconsRegular.caretRight),
          ],
        ),
        onTap: onTap,
      ),
    );
  }
}
