import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';
import '../services/family_service.dart';
import '../services/auth_service.dart';
import '../services/api_client.dart';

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

  @override
  void initState() {
    super.initState();
    _loadPosts();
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

  void _showAddPostBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      barrierColor: Colors.black.withAlpha(128),
      builder: (context) => _CreatePostSheet(onPostCreated: _loadPosts),
    );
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
    final diaryLabel = childCount <= 1
        ? 'Diario familiar'
        : 'Recuerdos de la familia';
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

    return Scaffold(
      extendBodyBehindAppBar: true,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFF8FAFC), Color(0xFFEFF6FF), Color(0xFFF1F5F9)],
          ),
        ),
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : CustomScrollView(
                slivers: [
                  SliverAppBar(
                    pinned: true,
                    backgroundColor: Colors.transparent,
                    elevation: 0,
                    flexibleSpace: ClipRect(
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                        child: Container(
                          color: theme.colorScheme.surface.withAlpha(200),
                        ),
                      ),
                    ),
                    title: Row(
                      children: [
                        Image.asset(
                          'assets/images/logo.png',
                          width: 24,
                          height: 24,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          diaryLabel,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: theme.colorScheme.primary,
                          ),
                        ),
                      ],
                    ),
                    actions: [
                      IconButton(
                        icon: Icon(
                          Icons.search,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        onPressed: _showSearchDialog,
                      ),
                      Padding(
                        padding: const EdgeInsets.only(right: 16.0),
                        child: CircleAvatar(
                          radius: 16,
                          backgroundColor: theme.colorScheme.primaryContainer,
                          child: Text(
                            userInitial,
                            style: TextStyle(
                              color: theme.colorScheme.onPrimaryContainer,
                              fontWeight: FontWeight.bold,
                              fontSize: 14,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Hero Section
                          Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  theme.colorScheme.primaryContainer.withAlpha(
                                    50,
                                  ),
                                  theme.colorScheme.secondaryContainer
                                      .withAlpha(50),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(
                                color: Colors.white.withAlpha(128),
                                width: 2,
                              ),
                            ),
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              children: [
                                Container(
                                  width: 64,
                                  height: 64,
                                  decoration: const BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black12,
                                        blurRadius: 8,
                                        offset: Offset(0, 2),
                                      ),
                                    ],
                                  ),
                                  child: Icon(
                                    Icons.face_6,
                                    size: 36,
                                    color: theme.colorScheme.primary,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  heroTitle,
                                  style: TextStyle(
                                    fontSize: 24,
                                    fontWeight: FontWeight.bold,
                                    color: theme.colorScheme.primary,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.secondaryContainer,
                                    borderRadius: BorderRadius.circular(16),
                                  ),
                                  child: Text(
                                    'DIARIO FAMILIAR',
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.bold,
                                      color: theme
                                          .colorScheme
                                          .onSecondaryContainer,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Text(
                                  heroBody,
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 32),
                          // Momentos de Hoy Action Card
                          Container(
                            decoration: BoxDecoration(
                              color: Colors.white.withAlpha(204),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: theme.colorScheme.outlineVariant
                                    .withAlpha(128),
                              ),
                            ),
                            padding: const EdgeInsets.all(24),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Momentos de Hoy',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: theme.colorScheme.onSurface,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'Guarda un nuevo recuerdo para el futuro.',
                                  style: TextStyle(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                ElevatedButton.icon(
                                  onPressed: _showAddPostBottomSheet,
                                  icon: const Icon(
                                    Icons.add_a_photo,
                                    color: Colors.white,
                                  ),
                                  label: const Text(
                                    'Nuevo Recuerdo',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: theme.colorScheme.primary,
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 16,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(30),
                                    ),
                                    elevation: 4,
                                    minimumSize: const Size(
                                      double.infinity,
                                      50,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 32),
                        ],
                      ),
                    ),
                  ),
                  visiblePosts.isEmpty
                      ? SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 48.0),
                            child: Column(
                              children: [
                                Container(
                                  width: 64,
                                  height: 64,
                                  decoration: BoxDecoration(
                                    color: theme.colorScheme.surfaceContainer,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Icon(
                                    Icons.history,
                                    color: theme.colorScheme.outline,
                                    size: 32,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'No hay recuerdos aún.',
                                  style: TextStyle(
                                    color: theme.colorScheme.outline,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        )
                      : SliverList(
                          delegate: SliverChildBuilderDelegate((
                            context,
                            index,
                          ) {
                            final post = visiblePosts[index];
                            return _DiaryTimelineItem(
                              post: post,
                              isFirst: index == 0,
                              isLast: index == visiblePosts.length - 1,
                            );
                          }, childCount: visiblePosts.length),
                        ),
                  const SliverToBoxAdapter(
                    child: SizedBox(height: 80),
                  ), // Bottom padding
                ],
              ),
      ),
    );
  }
}

class _DiaryTimelineItem extends StatelessWidget {
  final dynamic post;
  final bool isFirst;
  final bool isLast;

  const _DiaryTimelineItem({
    required this.post,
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
    final date = _formatDate(post['createdAt']);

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
              padding: const EdgeInsets.only(bottom: 32.0, right: 16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    date,
                    style: TextStyle(
                      color: theme.colorScheme.outline,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white.withAlpha(204),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: theme.colorScheme.outlineVariant.withAlpha(128),
                      ),
                      boxShadow: const [
                        BoxShadow(
                          color: Colors.black12,
                          blurRadius: 4,
                          offset: Offset(0, 2),
                        ),
                      ],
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
                  child: IconButton(
                    icon: Icon(
                      _videoController!.value.isPlaying
                          ? Icons.pause_circle_filled
                          : Icons.play_circle_filled,
                      color: Colors.white.withAlpha(204),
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
              ],
            ),
          );
        } else {
          mediaWidget = const SizedBox(
            height: 200,
            child: Center(child: CircularProgressIndicator()),
          );
        }
      } else {
        // Image
        mediaWidget = Image.network(
          url,
          headers: {'Authorization': 'Bearer $_token'},
          width: double.infinity,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => const SizedBox(),
        );
      }
    }

    final isTextOnly = mediaFileId == null;

    if (isTextOnly) {
      return Stack(
        children: [
          Positioned(
            top: 16,
            right: 16,
            child: Icon(
              Icons.format_quote,
              size: 64,
              color: theme.colorScheme.secondary.withAlpha(30),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(20.0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.secondaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.auto_awesome,
                    color: theme.colorScheme.onSecondaryContainer,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Un momento especial',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: theme.colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        text,
                        style: TextStyle(
                          fontSize: 15,
                          height: 1.5,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Divider(
                        color: theme.colorScheme.outlineVariant.withAlpha(100),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.secondaryContainer
                                  .withAlpha(100),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              'TEXTO',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: theme.colorScheme.secondary,
                              ),
                            ),
                          ),
                          Row(
                            children: [
                              Icon(
                                Icons.favorite_border,
                                size: 20,
                                color: theme.colorScheme.outline,
                              ),
                              const SizedBox(width: 16),
                              Icon(
                                Icons.share,
                                size: 20,
                                color: theme.colorScheme.outline,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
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
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.colorScheme.tertiaryContainer.withAlpha(50),
              border: Border(
                bottom: BorderSide(
                  color: theme.colorScheme.outlineVariant.withAlpha(128),
                ),
              ),
            ),
            child: Row(
              children: [
                const Text('📷', style: TextStyle(fontSize: 24)),
                const SizedBox(width: 12),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Recuerdo Capturado',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: theme.colorScheme.tertiary,
                      ),
                    ),
                    Text(
                      contentType?.startsWith('video/') == true
                          ? 'Video'
                          : 'Fotografía',
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.colorScheme.tertiary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (mediaWidget is! SizedBox)
            ClipRRect(borderRadius: BorderRadius.zero, child: mediaWidget),
          if (text.isNotEmpty)
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text(
                text,
                style: TextStyle(
                  fontSize: 15,
                  color: theme.colorScheme.onSurfaceVariant,
                  fontStyle: FontStyle.italic,
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 12,
                      backgroundColor: theme.colorScheme.primary,
                      child: Text(
                        initial,
                        style: const TextStyle(
                          fontSize: 10,
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      authorName,
                      style: TextStyle(
                        fontSize: 12,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
                Row(
                  children: [
                    Icon(
                      Icons.favorite_border,
                      size: 20,
                      color: theme.colorScheme.outline,
                    ),
                    const SizedBox(width: 16),
                    Icon(
                      Icons.share,
                      size: 20,
                      color: theme.colorScheme.outline,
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

  const _CreatePostSheet({required this.onPostCreated});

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
      file = await _picker.pickImage(source: source);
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
    return Padding(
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
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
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
                color: Colors.grey.withAlpha(25),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.attach_file),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _selectedMedia!.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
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
                icon: const Icon(Icons.camera_alt, color: Colors.purple),
                onPressed: _isSubmitting
                    ? null
                    : () => _pickMedia(ImageSource.camera, isVideo: false),
                tooltip: 'Tomar Foto',
              ),
              IconButton(
                icon: const Icon(Icons.videocam, color: Colors.purple),
                onPressed: _isSubmitting
                    ? null
                    : () => _pickMedia(ImageSource.camera, isVideo: true),
                tooltip: 'Grabar Video',
              ),
              IconButton(
                icon: const Icon(Icons.photo_library, color: Colors.purple),
                onPressed: _isSubmitting
                    ? null
                    : () => _pickMedia(ImageSource.gallery, isVideo: false),
                tooltip: 'Subir Foto de Galería',
              ),
              IconButton(
                icon: const Icon(Icons.video_library, color: Colors.purple),
                onPressed: _isSubmitting
                    ? null
                    : () => _pickMedia(ImageSource.gallery, isVideo: true),
                tooltip: 'Subir Video de Galería',
              ),
            ],
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              backgroundColor: Colors.purple,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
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
    );
  }
}
