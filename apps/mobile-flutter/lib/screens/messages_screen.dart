import '../widgets/app_illustration.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:flutter/material.dart';
import '../app_features.dart';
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

  @override
  void initState() {
    super.initState();
    _loadMessages();
  }

  Future<void> _loadMessages() async {
    final messages = await familyService.fetchChatMessages();
    if (!mounted) return;
    setState(() {
      _familyMessages = messages;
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
              child: Builder(
                builder: (context) {
                  final isDark = theme.brightness == Brightness.dark;
                  final bigText =
                      MediaQuery.textScalerOf(context).scale(1.0) > 1.15;
                  final copy = Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Hablemos con calma',
                        style: AppTypography.display(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Cada mensaje cuenta. Aquí es fácil decir lo importante con respeto.',
                        style: TextStyle(
                          fontSize: 14,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  );
                  const art = AppIllustration(
                    AppIllustrations.customCalmChat,
                    height: 88,
                    width: 132,
                  );
                  return Container(
                    padding: const EdgeInsets.all(AppSpacing.s16),
                    decoration: BoxDecoration(
                      color: isDark ? AppTheme.surfaceDark : AppTheme.surfaceLight,
                      borderRadius: AppRadius.br24,
                      border: Border.all(
                        color: isDark ? AppTheme.outlineDark : AppTheme.outlineLight,
                      ),
                    ),
                    child: bigText
                        ? Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Center(child: art),
                              AppSpacing.v12,
                              copy,
                            ],
                          )
                        : Row(
                            children: [
                              Expanded(child: copy),
                              AppSpacing.h12,
                              art,
                            ],
                          ),
                  );
                },
              ),
            ),
            if (aiFeatureEnabled)
              _buildChatItem(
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
            _isLoading
                ? const ShimmerListCard()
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
                : _familyMessages.isEmpty
                ? AppEmptyState(
                    icon: PhosphorIconsRegular.chatCircle,
                    illustration: AppIllustrations.messages,
                    title: 'Aquí empieza su conversación',
                    message: 'Todavía no hay mensajes, y está bien. Invita al otro padre o madre para hablar con calma y con el bienestar de tu hijo/a al centro.',
                    actionLabel: 'Invitar al otro padre o madre',
                    onAction: () {
                      Navigator.of(context)
                          .push(MaterialPageRoute(builder: (_) => const SettingsScreen()))
                          .then((_) => _loadMessages());
                    },
                  )
                : _buildChatItem(
                    context,
                    name: 'Chat Familiar',
                    lastMessage: lastFamilyMessage,
                    time: lastFamilyTime,
                    unread: 0,
                    isAI: false,
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const P2pChatScreen()),
                      );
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
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Stack(
          children: [
            CircleAvatar(
              radius: 26,
              backgroundColor: isAI
                  ? theme.colorScheme.primary.withValues(alpha: 0.1)
                  : theme.colorScheme.secondary.withValues(alpha: 0.1),
              child: Icon(
                isAI ? PhosphorIconsRegular.robot : PhosphorIconsRegular.usersThree,
                color: isAI ? theme.colorScheme.primary : theme.colorScheme.secondary,
              ),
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
        trailing: unread > 0
            ? Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  unread.toString(),
                  style: AppTypography.mono(
                    color: Colors.white,
                    fontSize: AppTypography.caption12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              )
            : Column(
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
                  const Icon(PhosphorIconsRegular.caretRight),
                ],
              ),
        onTap: onTap,
      ),
    );
  }
}
