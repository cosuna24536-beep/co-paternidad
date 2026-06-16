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

  @override
  void initState() {
    super.initState();
    _loadPosts();
  }

  Future<void> _loadPosts() async {
    setState(() => _isLoading = true);
    final posts = await familyService.fetchDiary();
    setState(() {
      _posts = posts;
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
      barrierColor: Colors.black.withAlpha(128), // 0.5 * 255
      builder: (context) => _CreatePostSheet(onPostCreated: _loadPosts),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Diario de Vida', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadPosts,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _posts.isEmpty
              ? const Center(child: Text('No hay entradas en el diario aún.', style: TextStyle(color: Colors.grey)))
              : ListView.builder(
                  padding: const EdgeInsets.all(16.0),
                  itemCount: _posts.length,
                  itemBuilder: (context, index) {
                    final post = _posts[index];
                    return _DiaryPostCard(post: post);
                  },
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddPostBottomSheet,
        backgroundColor: Colors.purple,
        child: const Icon(Icons.edit, color: Colors.white),
      ),
    );
  }
}

class _DiaryPostCard extends StatefulWidget {
  final dynamic post;

  const _DiaryPostCard({required this.post});

  @override
  State<_DiaryPostCard> createState() => _DiaryPostCardState();
}

class _DiaryPostCardState extends State<_DiaryPostCard> {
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
    if (mediaFileId != null && contentType != null && contentType.startsWith('video/')) {
      final familyId = familyService.familyId;
      final url = '${ApiClient.baseUrl}/families/$familyId/files/$mediaFileId/download?token=$_token';
      _videoController = VideoPlayerController.networkUrl(
        Uri.parse(url),
      )..initialize().then((_) {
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
    final post = widget.post;
    final author = post['authorName'] ?? 'Usuario';
    final date = _formatDate(post['createdAt']);
    final text = post['content'] ?? '';
    final avatarUrl = post['avatarUrl'] ?? 'https://i.pravatar.cc/150';
    final mediaFileId = post['mediaFileId'];
    final contentType = post['contentType'] as String?;
    final familyId = familyService.familyId;
    
    // For legacy fallback
    final fallbackImageUrl = post['imageUrl'];

    Widget mediaWidget = const SizedBox();

    if (mediaFileId != null && contentType != null && familyId != null && _token != null) {
      final url = '${ApiClient.baseUrl}/families/$familyId/files/$mediaFileId/download?token=$_token';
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
                      _videoController!.value.isPlaying ? Icons.pause_circle_filled : Icons.play_circle_filled,
                      color: Colors.white.withAlpha(204), // 0.8 * 255
                      size: 50,
                    ),
                    onPressed: () {
                      setState(() {
                        _videoController!.value.isPlaying ? _videoController!.pause() : _videoController!.play();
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
          width: double.infinity,
          fit: BoxFit.cover,
          errorBuilder: (context, error, stackTrace) => const SizedBox(),
        );
      }
    } else if (mediaFileId != null && _token == null) {
      mediaWidget = const SizedBox(
        height: 200,
        child: Center(child: CircularProgressIndicator()),
      );
    } else if (fallbackImageUrl != null && fallbackImageUrl.isNotEmpty) {
      mediaWidget = Image.network(
        fallbackImageUrl,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => const SizedBox(),
      );
    }

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: theme.colorScheme.outline.withAlpha(51)), // 0.2 * 255
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundImage: NetworkImage(avatarUrl),
                  radius: 20,
                  backgroundColor: theme.colorScheme.primary.withAlpha(25), // 0.1 * 255
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(author, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      Text(date, style: TextStyle(color: theme.colorScheme.onSurfaceVariant, fontSize: 12)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Text Content
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Text(text, style: const TextStyle(fontSize: 15, height: 1.4)),
          ),
          const SizedBox(height: 12),
          // Media
          if (mediaWidget is! SizedBox)
            ClipRRect(
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
              child: mediaWidget,
            )
          else
            const SizedBox(height: 16),
        ],
      ),
    );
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
      });
    }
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
      );
      if (mediaFileId == null) {
        if (mounted) {
          showDialog(
            context: context,
            builder: (ctx) => AlertDialog(
              title: const Text('Aviso'),
              content: const Text('El archivo no pudo guardarse. Es posible que el servidor no esté actualizado.'),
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
    final avatarUrl = 'https://ui-avatars.com/api/?name=${Uri.encodeComponent(authorName)}&background=random';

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
            content: const Text('Error al publicar. Es posible que el servidor no esté actualizado.'),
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
        bottom: MediaQuery.of(context).viewInsets.bottom + MediaQuery.of(context).padding.bottom + 24,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Text('Nuevo Recuerdo', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          TextField(
            controller: _contentController,
            decoration: InputDecoration(
              hintText: '¿Qué quieres recordar hoy?',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            ),
            maxLines: 4,
          ),
          const SizedBox(height: 16),
          if (_selectedMedia != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  const Icon(Icons.attach_file),
                  const SizedBox(width: 8),
                  Expanded(child: Text(_selectedMedia!.name, maxLines: 1, overflow: TextOverflow.ellipsis)),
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
                onPressed: _isSubmitting ? null : () => _pickMedia(ImageSource.camera, isVideo: false),
                tooltip: 'Tomar Foto',
              ),
              IconButton(
                icon: const Icon(Icons.videocam, color: Colors.purple),
                onPressed: _isSubmitting ? null : () => _pickMedia(ImageSource.camera, isVideo: true),
                tooltip: 'Grabar Video',
              ),
              IconButton(
                icon: const Icon(Icons.photo_library, color: Colors.purple),
                onPressed: _isSubmitting ? null : () => _pickMedia(ImageSource.gallery, isVideo: false),
                tooltip: 'Subir Foto de Galería',
              ),
              IconButton(
                icon: const Icon(Icons.video_library, color: Colors.purple),
                onPressed: _isSubmitting ? null : () => _pickMedia(ImageSource.gallery, isVideo: true),
                tooltip: 'Subir Video de Galería',
              ),
            ],
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 16),
              backgroundColor: Colors.purple,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            onPressed: _isSubmitting ? null : _submitPost,
            child: _isSubmitting
                ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : const Text('Publicar', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }
}
