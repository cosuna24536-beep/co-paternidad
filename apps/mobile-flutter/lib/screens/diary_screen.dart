import '../widgets/app_custom_icon.dart';
import '../widgets/app_illustration.dart';
import '../widgets/app_notice.dart';
import '../widgets/family_avatar.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'dart:async';
import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:video_player/video_player.dart';
import '../demo/demo_mode.dart';
import '../models/expediente.dart';
import '../models/diary_timeline.dart';
import '../services/family_service.dart';
import '../widgets/expediente_widgets.dart';
import '../services/auth_service.dart';
import '../services/api_client.dart';
import '../theme/app_theme.dart';
import '../widgets/app_motion.dart';
import '../widgets/app_motion_extras.dart';
import '../widgets/empty_state_card.dart';
import '../widgets/shimmer_loader.dart';
import '../widgets/error_retry_card.dart';
import '../widgets/status_badge.dart';
import '../widgets/touchable_scale.dart';

class DiaryScreen extends StatefulWidget {
  const DiaryScreen({super.key});

  @override
  State<DiaryScreen> createState() => _DiaryScreenState();
}

class _DiaryScreenState extends State<DiaryScreen> {
  bool _isLoading = true;
  List<dynamic> _posts = [];
  List<Map<String, dynamic>> _children = [];
  String _searchQuery = '';
  Timer? _autoRefreshTimer;

  @override
  void initState() {
    super.initState();
    _loadPosts();
    // Auto-refresh en segundo plano cada 10 segundos
    _autoRefreshTimer = Timer.periodic(const Duration(seconds: 10), (_) {
      if (mounted) _silentReloadPosts();
    });
  }

  @override
  void dispose() {
    _autoRefreshTimer?.cancel();
    super.dispose();
  }

  Future<void> _silentReloadPosts() async {
    try {
      final posts = await familyService.fetchDiary();
      if (mounted) {
        setState(() => _posts = posts);
      }
    } catch (_) {}
  }

  Future<void> _loadPosts() async {
    setState(() => _isLoading = true);
    final results = await Future.wait([
      familyService.fetchDiary(),
      familyService.fetchChildren(),
    ]);
    setState(() {
      _posts = results[0];
      _children = results[1] as List<Map<String, dynamic>>;
      _isLoading = false;
    });
  }

  /// Entrada de diario optimista: aparece al instante como «Publicando…» (sin
  /// hora inventada) y se revierte con aviso y «Reintentar» si falla.
  Future<void> _publishOptimistic(
    String content,
    String authorName,
    String avatarUrl,
  ) async {
    final local = <String, dynamic>{
      'id': 'local-${DateTime.now().microsecondsSinceEpoch}',
      'content': content,
      'authorName': authorName,
      'pending': true,
    };
    setState(() => _posts = [local, ..._posts]);
    final ok = await familyService.createDiaryPost(
      content: content,
      authorName: authorName,
      avatarUrl: avatarUrl,
    );
    if (!mounted) return;
    if (ok) {
      await _silentReloadPosts();
      return;
    }
    setState(() => _posts = _posts.where((p) => p != local).toList());
    HapticFeedback.heavyImpact();
    showAppToast(context, 'No se pudo publicar el recuerdo.', action: SnackBarAction(
          label: 'Reintentar',
          onPressed: () => _publishOptimistic(content, authorName, avatarUrl),
        ));
  }

  void _showAddPostBottomSheet() {
    showModalBottomSheet(sheetAnimationStyle: AppMotion.sheetStyle(context), 
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.r32),
        ),
      ),
      barrierColor: Colors.black.withAlpha(128),
      builder: (context) => _CreatePostSheet(
        onPostCreated: _loadPosts,
        onOptimisticPost: _publishOptimistic,
      ),
    );
  }

  Future<void> _logDaily(DailyCategory c) async {
    final ok = await showDailyLogSheet(
      context,
      category: c,
      children: _children,
    );
    if (ok && mounted) await _loadPosts();
  }

  Future<void> _logMilestone() async {
    final ok = await showMilestoneSheet(context, children: _children);
    if (ok && mounted) await _loadPosts();
  }

  void _showSearchDialog() {
    final controller = TextEditingController(text: _searchQuery);
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Buscar recuerdos'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Texto a buscar',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              setState(() => _searchQuery = '');
              Navigator.pop(context);
            },
            child: const Text('Limpiar'),
          ),
          ElevatedButton(
            onPressed: () {
              setState(() => _searchQuery = controller.text.trim());
              Navigator.pop(context);
            },
            child: const Text('Buscar'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final childCount = _children.length;
    final heroTitle = childCount <= 1
        ? 'Recuerdos compartidos'
        : 'Memorias de toda la familia';
    final heroBody = childCount <= 1
        ? 'Guarda aquí recuerdos importantes y momentos especiales.'
        : 'Guarda aquí recuerdos compartidos sin atribuirlos a un solo hijo.';
    final currentUserName = authService.currentUser?.displayName ?? 'U';
    final userInitial = currentUserName.isNotEmpty
        ? currentUserName[0].toUpperCase()
        : 'U';
    final visiblePosts = _searchQuery.isEmpty
        ? _posts
        : _posts.where((post) {
            final item = post as Map<String, dynamic>;
            final text = [
              item['content'],
              item['authorName'],
              item['author_name'],
            ].whereType<String>().join(' ').toLowerCase();
            return text.contains(_searchQuery.toLowerCase());
          }).toList();

    final isDark = theme.brightness == Brightness.dark;
    final bottomInset = MediaQuery.of(context).padding.bottom;

    final fabAccent = isDark ? AppTheme.accentDark : AppTheme.accentLight;
    return Scaffold(
      extendBodyBehindAppBar: true,
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
      floatingActionButton: _isLoading
          ? null
          : FloatingActionButton.extended(
              key: const Key('diary-new-post-cta'),
              onPressed: _showAddPostBottomSheet,
              backgroundColor: fabAccent,
              foregroundColor: AppTheme.onColor(fabAccent),
              icon: const Icon(PhosphorIconsRegular.camera),
              label: Text(
                'Nuevo Recuerdo',
                style: AppTypography.sans(
                  fontSize: AppTypography.label14,
                  fontWeight: FontWeight.w700,
                  color: AppTheme.onColor(fabAccent),
                ),
              ),
            ),
      body: Container(
        decoration: BoxDecoration(color: theme.scaffoldBackgroundColor),
        child: _isLoading
            ? SafeArea(child: const ShimmerList(count: 4))
            : (familyService.failedFetches.contains('diary') && _posts.isEmpty)
            ? SafeArea(child: ErrorRetryCard(onRetry: _loadPosts))
            : RefreshIndicator(
                onRefresh: _loadPosts,
                child: CustomScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  slivers: [
                    SliverAppBar(
                      pinned: true,
                      backgroundColor: Colors.transparent,
                      elevation: 0,
                      flexibleSpace: ClipRect(
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                          child: Container(
                            color: theme.colorScheme.surface.withAlpha(
                              isDark ? 230 : 200,
                            ),
                          ),
                        ),
                      ),
                      title: Row(
                        children: [
                          ModuleHeroIcon(
                            tag: 'modulo-diario',
                            icon: PhosphorIconsRegular.bookOpen,
                            size: 26,
                            iconSize: 14,
                          ),
                          const SizedBox(width: 8),
                          Flexible(
                            child: Text(
                              'Diario',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: theme.colorScheme.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      actions: [
                        IconButton(
                          icon: Icon(
                            PhosphorIconsRegular.arrowsClockwise,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          tooltip: 'Actualizar',
                          onPressed: _loadPosts,
                        ),
                        IconButton(tooltip: 'Buscar recuerdos', 
                          icon: Icon(
                            PhosphorIconsRegular.magnifyingGlass,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          onPressed: _showSearchDialog,
                        ),
                        Padding(
                          padding: const EdgeInsets.only(right: 16),
                          child: FamilyAvatar(
                            variant: FamilyAvatarVariant.resolveAdult(
                              avatarId: authService.currentUser?.avatarId,
                              seed: authService.currentUser?.id ?? userInitial,
                            ),
                            radius: 16,
                            photoUrl: authService.currentUser?.photoUrl,
                            avatarId: authService.currentUser?.avatarId,
                            displayName: authService.currentUser?.displayName,
                          ),
                        ),
                      ],
                    ),
                    SliverToBoxAdapter(
                      child: Padding(
                        padding: const EdgeInsets.all(AppSpacing.s16),
                        child: Container(
                          decoration: BoxDecoration(
                            color: isDark
                                ? AppTheme.surfaceDark
                                : AppTheme.surfaceLight,
                            borderRadius: AppRadius.br24,
                            border: Border.all(
                              color: isDark
                                  ? AppTheme.outlineDark
                                  : AppTheme.outlineLight,
                              width: 1.0,
                            ),
                          ),
                          padding: const EdgeInsets.all(AppSpacing.s24),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (visiblePosts.isEmpty)
                                const Padding(
                                  padding: EdgeInsets.only(
                                    bottom: AppSpacing.s12,
                                  ),
                                  child: AppIllustration(
                                    AppIllustrations.customGrowthLog,
                                    height: 108,
                                  ),
                                ),
                              Row(
                                children: [
                                  Container(
                                    width: 48,
                                    height: 48,
                                    decoration: BoxDecoration(
                                      color: theme.colorScheme.primary
                                          .withValues(alpha: 0.12),
                                      shape: BoxShape.circle,
                                    ),
                                    alignment: Alignment.center,
                                    child: AppCustomIcon(
                                      AppCustomIconId.hitoCrecimiento,
                                      size: 22,
                                      color: theme.colorScheme.primary,
                                    ),
                                  ),
                                  AppSpacing.h12,
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'DIARIO FAMILIAR',
                                          style: AppTypography.sans(
                                            fontSize: AppTypography.caption12,
                                            fontWeight: FontWeight.w400,
                                            letterSpacing: 1.0,
                                            color: isDark
                                                ? AppTheme.onSurfaceVariantDark
                                                : AppTheme
                                                      .onSurfaceVariantLight,
                                          ),
                                        ),
                                        AppSpacing.v4,
                                        Text(
                                          heroTitle,
                                          style: AppTypography.sans(
                                            fontSize: AppTypography.title22,
                                            fontWeight: FontWeight.w700,
                                            color: theme.colorScheme.onSurface,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              if (visiblePosts.isEmpty) ...[
                                AppSpacing.v12,
                                Text(
                                  heroBody,
                                  style: AppTypography.sans(
                                    fontSize: AppTypography.label14,
                                    color: isDark
                                        ? AppTheme.onSurfaceVariantDark
                                        : AppTheme.onSurfaceVariantLight,
                                    height: 1.4,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ),
                    if (_children.isNotEmpty)
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(
                            AppSpacing.s16,
                            0,
                            AppSpacing.s16,
                            AppSpacing.s16,
                          ),
                          child: DailySummaryCard(
                            summary: dailySummary(
                              _posts,
                              DateTime.now(),
                              childName: _children.length == 1
                                  ? _children.first['displayName'] as String?
                                  : null,
                            ),
                            childName: _children.length == 1
                                ? _children.first['displayName'] as String?
                                : null,
                            onCategory: _logDaily,
                            onMilestone: _logMilestone,
                          ),
                        ),
                      ),
                    visiblePosts.isEmpty
                        ? SliverToBoxAdapter(
                            child: EmptyStateCard(
                              icon: PhosphorIconsRegular.image,
                              illustration: _searchQuery.isEmpty
                                  ? AppIllustrations.diary
                                  : AppIllustrations.search,
                              title: _searchQuery.isEmpty
                                  ? 'No hay recuerdos aún'
                                  : 'Sin coincidencias',
                              description: _searchQuery.isEmpty
                                  ? 'Guarda fotos, videos o momentos importantes para compartir con tu familia.'
                                  : 'Intenta buscar con otra palabra o limpia el filtro.',
                              actionLabel: _searchQuery.isEmpty
                                  ? 'Crear primer recuerdo'
                                  : 'Limpiar búsqueda',
                              onActionPressed: _searchQuery.isEmpty
                                  ? _showAddPostBottomSheet
                                  : () => setState(() => _searchQuery = ''),
                            ),
                          )
                        : Builder(
                            builder: (_) {
                              final rows = diaryRowsByMonth(visiblePosts);
                              return SliverList(
                                delegate: SliverChildBuilderDelegate((
                                  context,
                                  index,
                                ) {
                                  final row = rows[index];
                                  if (row.heading != null) {
                                    return Padding(
                                      padding: const EdgeInsets.fromLTRB(
                                        AppSpacing.s16,
                                        AppSpacing.s8,
                                        AppSpacing.s16,
                                        AppSpacing.s8,
                                      ),
                                      child: Semantics(
                                        header: true,
                                        child: Text(
                                          row.heading!,
                                          key: Key('diary-month-${row.heading}'),
                                          style: AppTypography.display(
                                            fontSize: AppTypography.body16,
                                            fontWeight: FontWeight.w700,
                                            color: theme.colorScheme.onSurface,
                                          ),
                                        ),
                                      ),
                                    );
                                  }
                                  final post = row.post!;
                                  final item = _DiaryTimelineItem(
                                    post: post,
                                    ageLabel: diaryAgeLabel(post, _children),
                                    isFirst: index == 1,
                                    isLast: index == rows.length - 1,
                                  );
                                  // Entrada escalonada solo en los primeros recuerdos
                                  // (la lista es perezosa: no se anima al hacer scroll).
                                  return index < 7
                                      ? StaggeredEntry(index: index, child: item)
                                      : item;
                                }, childCount: rows.length),
                              );
                            },
                          ),
                    SliverToBoxAdapter(
                      child: SizedBox(
                        height: bottomInset > 0 ? bottomInset + 100 : 100,
                      ),
                    ), // Bottom padding
                  ],
                ),
              ),
      ),
    );
  }
}

class _DiaryTimelineItem extends StatelessWidget {
  final dynamic post;
  final String? ageLabel;
  final bool isFirst;
  final bool isLast;

  const _DiaryTimelineItem({
    required this.post,
    this.ageLabel,
    this.isFirst = false,
    this.isLast = false,
  });

  String _formatDate(dynamic dateString) {
    if (dateString == null) return 'Reciente';
    try {
      final date = DateTime.parse(dateString.toString()).toLocal();
      return '${date.day}/${date.month}/${date.year} ${date.hour}:${date.minute.toString().padLeft(2, '0')}';
    } catch (_) {
      return 'Reciente';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final date = post['pending'] == true
        ? 'Publicando…'
        : _formatDate(post['createdAt']);

    // Colors mapping based on the post type
    final contentType = post['contentType'] as String?;
    final isVideo = contentType?.startsWith('video/') ?? false;
    final hasMedia = post['mediaFileId'] != null;

    Color dotColor = theme.colorScheme.primary;
    if (!hasMedia) {
      dotColor = theme.colorScheme.secondary;
    } else if (isVideo) {
      dotColor = theme.colorScheme.tertiary;
    }

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Timeline indicator
          SizedBox(
            width: 40,
            child: Stack(
              alignment: Alignment.topCenter,
              children: [
                // The vertical line
                Positioned(
                  top: isFirst ? 8 : 0,
                  bottom: isLast ? null : 0,
                  height: isLast ? 8 : null,
                  width: 2,
                  child: Container(
                    color: theme.colorScheme.outlineVariant.withAlpha(128),
                  ),
                ),
                // The dot
                Positioned(
                  top: 8,
                  child: Container(
                    width: 16,
                    height: 16,
                    decoration: BoxDecoration(
                      color: dotColor,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: theme.colorScheme.surface,
                        width: 3,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          // Content Card
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 32, right: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    ageLabel == null ? date : '$date · $ageLabel',
                    key: const Key('diary-item-date'),
                    style: AppTypography.mono(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontSize: AppTypography.caption12,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                  AppSpacing.v8,
                  Container(
                    decoration: BoxDecoration(
                      color: theme.cardTheme.color ?? theme.colorScheme.surface,
                      borderRadius: AppRadius.br24,
                      border: Border.all(
                        color: theme.brightness == Brightness.dark
                            ? AppTheme.outlineDark
                            : AppTheme.outlineLight,
                        width: 1.0,
                      ),
                    ),
                    child: _DiaryPostCardContent(post: post),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DiaryPostCardContent extends StatefulWidget {
  final dynamic post;

  const _DiaryPostCardContent({required this.post});

  @override
  State<_DiaryPostCardContent> createState() => _DiaryPostCardContentState();
}

class _DiaryPostCardContentState extends State<_DiaryPostCardContent> {
  VideoPlayerController? _videoController;
  bool _isVideoInitialized = false;
  bool _isLiked = false;
  String? _token;

  @override
  void initState() {
    super.initState();
    _initTokenAndVideo();
  }

  Future<void> _initTokenAndVideo() async {
    _token = await ApiClient.getToken();
    if (mounted) setState(() {});

    final mediaFileId = widget.post['mediaFileId'];
    final contentType = widget.post['contentType'] as String?;
    if (mediaFileId != null &&
        contentType != null &&
        contentType.startsWith('video/')) {
      final familyId = familyService.familyId;
      final url =
          '${ApiClient.baseUrl}/families/$familyId/files/$mediaFileId/download';
      _videoController =
          VideoPlayerController.networkUrl(
              Uri.parse(url),
              httpHeaders: {'Authorization': 'Bearer $_token'},
            )
            ..initialize().then((_) {
              if (mounted) {
                setState(() {
                  _isVideoInitialized = true;
                });
              }
            });
    }
  }

  Future<void> _sharePost({
    required String text,
    required String authorName,
    required String? mediaFileId,
    required String? contentType,
  }) async {
    // Demo: compartir un recuerdo fuera de la app es accion real; pide crear cuenta.
    if (DemoMode.instance.gate('share-diary')) return;
    HapticFeedback.lightImpact();
    final familyId = familyService.familyId;
    final shareText = 'Recuerdo en CoParenting MX:\n"$text"\nPor: $authorName';

    if (mediaFileId != null && familyId != null && _token != null) {
      try {
        final url =
            '${ApiClient.baseUrl}/families/$familyId/files/$mediaFileId/download';
        final response = await http.get(
          Uri.parse(url),
          headers: {'Authorization': 'Bearer $_token'},
        );
        if (response.statusCode == 200) {
          final tempDir = await getTemporaryDirectory();
          final ext =
              contentType?.contains('jpeg') == true ||
                  contentType?.contains('jpg') == true
              ? 'jpg'
              : (contentType?.contains('png') == true ? 'png' : 'bin');
          final filePath = '${tempDir.path}/recuerdo_$mediaFileId.$ext';
          final file = File(filePath);
          await file.writeAsBytes(response.bodyBytes);
          // ignore: deprecated_member_use
          await Share.shareXFiles([XFile(filePath)], text: shareText);
          return;
        }
      } catch (_) {}
    }
    // ignore: deprecated_member_use
    await Share.share(shareText, subject: 'Recuerdo familiar CoParenting');
  }

  @override
  void dispose() {
    _videoController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final post = widget.post;
    final text = post['content'] ?? '';
    final mediaFileId = post['mediaFileId'];
    final contentType = post['contentType'] as String?;
    final familyId = familyService.familyId;

    final authorName = post['authorName'] ?? 'Usuario';
    final initial = authorName.isNotEmpty ? authorName[0].toUpperCase() : 'U';

    Widget mediaWidget = const SizedBox();

    if (mediaFileId != null &&
        contentType != null &&
        familyId != null &&
        _token != null) {
      final url =
          '${ApiClient.baseUrl}/families/$familyId/files/$mediaFileId/download';
      final isVideo = contentType.startsWith('video/');

      if (isVideo) {
        if (_isVideoInitialized && _videoController != null) {
          mediaWidget = AspectRatio(
            aspectRatio: _videoController!.value.aspectRatio,
            child: Stack(
              alignment: Alignment.bottomCenter,
              children: [
                VideoPlayer(_videoController!),
                VideoProgressIndicator(_videoController!, allowScrubbing: true),
                Center(
                  // Velo oscuro tras el icono: legible sobre videos claros.
                  child: DecoratedBox(
                    decoration: const BoxDecoration(
                      color: Color(0x66000000),
                      shape: BoxShape.circle,
                    ),
                    child: IconButton(
                      key: const Key('diary-video-toggle'),
                      tooltip: _videoController!.value.isPlaying
                          ? 'Pausar video'
                          : 'Reproducir video',
                      icon: Icon(
                        _videoController!.value.isPlaying
                            ? PhosphorIconsFill.pauseCircle
                            : PhosphorIconsFill.playCircle,
                        color: Colors.white,
                        size: 50,
                      ),
                      onPressed: () {
                        setState(() {
                          _videoController!.value.isPlaying
                              ? _videoController!.pause()
                              : _videoController!.play();
                        });
                      },
                    ),
                  ),
                ),
              ],
            ),
          );
        } else {
          mediaWidget = const SizedBox(
            height: 200,
            child: ShimmerEffect(
              child: ShimmerBox(
                width: double.infinity,
                height: 200,
                borderRadius: 16,
              ),
            ),
          );
        }
      } else {
        // Image
        final heroTag = 'diary-media-$mediaFileId';
        final headers = {'Authorization': 'Bearer $_token'};
        mediaWidget = GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            Navigator.of(context).push(
              PageRouteBuilder<void>(
                opaque: false,
                barrierColor: Colors.black87,
                // La foto crece a pantalla completa como elemento compartido
                // (Hero); con reducir movimiento solo hay un fundido corto.
                transitionDuration: AppMotion.reduced(context)
                    ? AppMotion.reducedFade
                    : AppMotion.shared,
                reverseTransitionDuration: AppMotion.reduced(context)
                    ? AppMotion.reducedFade
                    : AppMotion.shared,
                transitionsBuilder: (_, animation, _, child) => FadeTransition(
                  opacity: CurvedAnimation(
                    parent: animation,
                    curve: Curves.easeOut,
                  ),
                  child: child,
                ),
                pageBuilder: (_, _, _) => Scaffold(
                  backgroundColor: Colors.transparent,
                  appBar: AppBar(
                    backgroundColor: Colors.transparent,
                    foregroundColor: Colors.white,
                    systemOverlayStyle: AppTheme.systemOverlayStyle(true),
                  ),
                  body: Center(
                    child: Hero(
                      tag: heroTag,
                      child: InteractiveViewer(
                        child: Image.network(url, headers: headers),
                      ),
                    ),
                  ),
                ),
              ),
            );
          },
          child: Hero(
            tag: heroTag,
            child: Image.network(
              url,
              headers: headers,
              width: double.infinity,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => const SizedBox(),
            ),
          ),
        );
      }
    }

    final currentUserName = authService.currentUser?.displayName;
    final isMine = currentUserName != null && authorName == currentUserName;
    final authorRole = isMine ? 'Tú' : authorName;
    final isTextOnly = mediaFileId == null;

    if (isTextOnly) {
      return Stack(
        children: [
          Positioned(
            top: 12,
            right: 12,
            child: Icon(
              PhosphorIconsRegular.quotes,
              size: 48,
              color: theme.colorScheme.secondary.withAlpha(25),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Cabecera de Autor ──
                Row(
                  children: [
                    CircleAvatar(
                      radius: 17,
                      backgroundColor: isMine
                          ? AppTheme.of(context).primarySoft
                          : AppTheme.of(context).surfaceMuted,
                      child: Text(
                        initial,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: isMine
                              ? AppTheme.of(context).primary
                              : AppTheme.of(context).secondary,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            authorName,
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                              color: theme.colorScheme.onSurface,
                            ),
                          ),
                          Text(
                            'Compartió un recuerdo especial',
                            style: TextStyle(
                              fontSize: 12,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppTheme.of(context).primarySoft,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        authorRole,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: theme.colorScheme.primary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // ── Contenido del Recuerdo ──
                if (parseDiaryTag(text) != null) ...[
                  Wrap(
                    spacing: AppSpacing.s8,
                    runSpacing: AppSpacing.s4,
                    children: [
                      StatusBadge(
                        label: parseDiaryTag(text)!.tag,
                        tone: parseDiaryTag(text)!.tag == milestoneTag
                            ? BadgeTone.success
                            : BadgeTone.info,
                      ),
                      if (parseDiaryTag(text)!.child != null)
                        StatusBadge(
                          label: parseDiaryTag(text)!.child!,
                          tone: BadgeTone.neutral,
                        ),
                    ],
                  ),
                  AppSpacing.v8,
                ],
                Text(
                  parseDiaryTag(text)?.text ?? text,
                  style: TextStyle(
                    fontSize: 16,
                    height: 1.45,
                    color: theme.colorScheme.onSurface,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 12),
                Divider(
                  color: theme.colorScheme.outlineVariant.withAlpha(80),
                  height: 1,
                ),
                const SizedBox(height: 8),
                // ── Pie con Acciones ──
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.secondaryContainer.withAlpha(
                          100,
                        ),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        'RECUERDO',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: theme.brightness == Brightness.dark
                              ? theme.colorScheme.secondary
                              : AppTheme.alertCoralTextLight,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        TouchableScale(
                          onTap: () {
                            HapticFeedback.lightImpact();
                            setState(() => _isLiked = !_isLiked);
                          },
                          scaleDown: 0.88,
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              minWidth: 48,
                              minHeight: 48,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                AnimatedScale(
                                  scale: _isLiked ? 1.25 : 1.0,
                                  duration: const Duration(milliseconds: 200),
                                  curve: Curves.easeOutBack,
                                  child: Icon(
                                    _isLiked
                                        ? PhosphorIconsFill.heart
                                        : PhosphorIconsRegular.heart,
                                    size: 20,
                                    color: _isLiked
                                        ? AppTheme.errorColor
                                        : theme.colorScheme.outline,
                                  ),
                                ),
                                if (_isLiked) ...[
                                  const SizedBox(width: 4),
                                  const Text(
                                    '1',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: AppTheme.errorColor,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        InkWell(
                          onTap: () => _sharePost(
                            text: text,
                            authorName: authorName,
                            mediaFileId: mediaFileId,
                            contentType: contentType,
                          ),
                          borderRadius: BorderRadius.circular(16),
                          child: SizedBox(
                            width: 48,
                            height: 48,
                            child: Icon(
                              PhosphorIconsRegular.shareNetwork,
                              size: 20,
                              color: theme.colorScheme.outline,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      );
    } else {
      // Photo or Video Card
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // ── Cabecera de Autor con Badge ──
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 17,
                  backgroundColor: isMine
                      ? AppTheme.errorColor.withValues(alpha: 0.12)
                      : AppTheme.primaryLight.withValues(alpha: 0.12),
                  child: Text(
                    initial,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        authorName,
                        style: AppTypography.sans(
                          fontWeight: FontWeight.w700,
                          fontSize: AppTypography.label14,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      Text(
                        contentType?.startsWith('video/') == true
                            ? 'Compartió un video'
                            : 'Compartió una fotografía',
                        style: AppTypography.sans(
                          fontSize: AppTypography.caption12,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.of(context).primarySoft,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    authorRole,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (mediaWidget is! SizedBox)
            ClipRRect(borderRadius: BorderRadius.zero, child: mediaWidget),
          if (text.isNotEmpty)
            Padding(
              padding: const EdgeInsets.all(AppSpacing.s16),
              child: Text(
                text,
                style: AppTypography.sans(
                  fontSize: AppTypography.body16,
                  height: 1.45,
                  color: theme.colorScheme.onSurface,
                  fontWeight: FontWeight.w400,
                ),
              ),
            ),
          // ── Pie con Acciones ──
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.tertiaryContainer.withAlpha(120),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    contentType?.startsWith('video/') == true
                        ? 'VIDEO'
                        : 'FOTO',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.tertiary,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                Row(
                  children: [
                    InkWell(
                      onTap: () {
                        HapticFeedback.lightImpact();
                        setState(() => _isLiked = !_isLiked);
                      },
                      borderRadius: BorderRadius.circular(16),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(
                          minWidth: 48,
                          minHeight: 48,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              _isLiked
                                  ? PhosphorIconsFill.heart
                                  : PhosphorIconsRegular.heart,
                              size: 20,
                              color: _isLiked
                                  ? AppTheme.errorColor
                                  : theme.colorScheme.outline,
                            ),
                            if (_isLiked) ...[
                              const SizedBox(width: 4),
                              const Text(
                                '1',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: AppTheme.errorColor,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: () => _sharePost(
                        text: text,
                        authorName: authorName,
                        mediaFileId: mediaFileId,
                        contentType: contentType,
                      ),
                      borderRadius: BorderRadius.circular(16),
                      child: SizedBox(
                        width: 48,
                        height: 48,
                        child: Icon(
                          PhosphorIconsRegular.shareNetwork,
                          size: 20,
                          color: theme.colorScheme.outline,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      );
    }
  }
}

class _CreatePostSheet extends StatefulWidget {
  final VoidCallback onPostCreated;
  final Future<void> Function(
    String content,
    String authorName,
    String avatarUrl,
  )
  onOptimisticPost;

  const _CreatePostSheet({
    required this.onPostCreated,
    required this.onOptimisticPost,
  });

  @override
  State<_CreatePostSheet> createState() => _CreatePostSheetState();
}

class _CreatePostSheetState extends State<_CreatePostSheet> {
  final _contentController = TextEditingController();
  bool _isSubmitting = false;
  XFile? _selectedMedia;
  bool _selectedIsVideo = false;
  final ImagePicker _picker = ImagePicker();

  Future<void> _pickMedia(ImageSource source, {bool isVideo = false}) async {
    XFile? file;
    if (isVideo) {
      file = await _picker.pickVideo(source: source);
    } else {
      file = await _picker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1920,
        maxHeight: 1920,
      );
    }
    if (file != null) {
      setState(() {
        _selectedMedia = file;
        _selectedIsVideo = isVideo;
      });
    }
  }

  /// Resuelve el content-type del archivo elegido.
  /// En Android `XFile.mimeType` suele ser null y el nombre es un UUID sin
  /// extensión, lo que hace que el upload caiga a application/octet-stream y
  /// el backend lo rechace. Usamos un fallback según el tipo de selección.
  String _resolveContentType(XFile file) {
    final mime = file.mimeType;
    if (mime != null && mime.isNotEmpty) return mime;
    final name = file.name.toLowerCase();
    if (name.endsWith('.png')) return 'image/png';
    if (name.endsWith('.gif')) return 'image/gif';
    if (name.endsWith('.webp')) return 'image/webp';
    if (name.endsWith('.heic')) return 'image/heic';
    if (name.endsWith('.jpg') || name.endsWith('.jpeg')) return 'image/jpeg';
    if (name.endsWith('.mp4')) return 'video/mp4';
    if (name.endsWith('.mov')) return 'video/quicktime';
    return _selectedIsVideo ? 'video/mp4' : 'image/jpeg';
  }

  void _submitPost() async {
    final content = _contentController.text.trim();
    if (content.isEmpty && _selectedMedia == null) return;

    // Solo texto: optimista (se cierra al instante, se revierte si falla).
    // Con foto/video se espera la subida: no hay forma segura de adelantarla.
    if (_selectedMedia == null && !DemoMode.instance.active) {
      final author = authService.currentUser?.displayName ?? 'Usuario';
      final avatar =
          'https://ui-avatars.com/api/?name=${Uri.encodeComponent(author)}&background=random';
      HapticFeedback.mediumImpact();
      Navigator.pop(context);
      unawaited(widget.onOptimisticPost(content, author, avatar));
      return;
    }

    setState(() => _isSubmitting = true);

    String? mediaFileId;
    if (_selectedMedia != null) {
      final bytes = await _selectedMedia!.readAsBytes();
      mediaFileId = await familyService.uploadFamilyFile(
        'diary',
        bytes,
        _selectedMedia!.name,
        contentType: _resolveContentType(_selectedMedia!),
      );
      if (mediaFileId == null) {
        if (mounted) {
          showDialog(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text('Aviso'),
              content: const Text(
                'El archivo no pudo guardarse. Es posible que el servidor no esté actualizado.',
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Entendido'),
                ),
              ],
            ),
          );
        }
        setState(() => _isSubmitting = false);
        return;
      }
    }

    final user = authService.currentUser;
    final authorName = user?.displayName ?? 'Usuario';
    final avatarUrl =
        'https://ui-avatars.com/api/?name=${Uri.encodeComponent(authorName)}&background=random';

    final success = await familyService.createDiaryPost(
      content: content.isNotEmpty ? content : 'Un nuevo recuerdo',
      authorName: authorName,
      avatarUrl: avatarUrl,
      mediaFileId: mediaFileId,
    );

    setState(() => _isSubmitting = false);

    if (success) {
      HapticFeedback.mediumImpact();
      if (mounted) Navigator.pop(context);
      widget.onPostCreated();
    } else {
      if (mounted) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Aviso'),
            content: const Text(
              'Error al publicar. Es posible que el servidor no esté actualizado.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Entendido'),
              ),
            ],
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final hasContent =
        _contentController.text.trim().isNotEmpty || _selectedMedia != null;
    return PopScope(
      canPop: !hasContent,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final discard = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('¿Descartar recuerdo?'),
            content: const Text(
              'Tienes contenido sin publicar. Si sales ahora, se perderá lo que escribiste.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Seguir editando'),
              ),
              ElevatedButton(
                onPressed: () => Navigator.pop(ctx, true),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.errorColor,
                  foregroundColor: Colors.white,
                ),
                child: const Text('Descartar'),
              ),
            ],
          ),
        );
        if (discard == true && context.mounted) {
          Navigator.of(context).pop();
        }
      },
      child: Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 24,
          bottom:
              MediaQuery.of(context).viewInsets.bottom +
              MediaQuery.of(context).padding.bottom +
              24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Nuevo Recuerdo',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _contentController,
              decoration: InputDecoration(
                hintText: '¿Qué quieres recordar hoy?',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              maxLines: 4,
              keyboardType: TextInputType.multiline,
              enableSuggestions: true,
            ),
            const SizedBox(height: 16),
            if (_selectedMedia != null) ...[
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.outlineLight.withAlpha(120),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    const Icon(PhosphorIconsRegular.paperclip),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _selectedMedia!.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    IconButton(tooltip: 'Quitar archivo adjunto', 
                      icon: const Icon(PhosphorIconsRegular.x),
                      onPressed: () => setState(() => _selectedMedia = null),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
            ],
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                IconButton(
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  icon: Icon(
                    PhosphorIconsRegular.camera,
                    size: 20,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  onPressed: _isSubmitting
                      ? null
                      : () => _pickMedia(ImageSource.camera, isVideo: false),
                  tooltip: 'Tomar Foto',
                ),
                IconButton(
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  icon: Icon(
                    PhosphorIconsRegular.videoCamera,
                    size: 20,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  onPressed: _isSubmitting
                      ? null
                      : () => _pickMedia(ImageSource.camera, isVideo: true),
                  tooltip: 'Grabar Video',
                ),
                IconButton(
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  icon: Icon(
                    PhosphorIconsRegular.image,
                    size: 20,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  onPressed: _isSubmitting
                      ? null
                      : () => _pickMedia(ImageSource.gallery, isVideo: false),
                  tooltip: 'Subir Foto de Galería',
                ),
                IconButton(
                  constraints: const BoxConstraints(
                    minWidth: 48,
                    minHeight: 48,
                  ),
                  icon: Icon(
                    PhosphorIconsRegular.filmSlate,
                    size: 20,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  onPressed: _isSubmitting
                      ? null
                      : () => _pickMedia(ImageSource.gallery, isVideo: true),
                  tooltip: 'Subir Video de Galería',
                ),
              ],
            ),
            AppSpacing.v24,
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.s16),
                backgroundColor: Theme.of(context).colorScheme.primary,
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 48),
                shape: RoundedRectangleBorder(borderRadius: AppRadius.br16),
              ),
              onPressed: _isSubmitting ? null : _submitPost,
              child: _isSubmitting
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : const Text(
                      'Publicar',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
