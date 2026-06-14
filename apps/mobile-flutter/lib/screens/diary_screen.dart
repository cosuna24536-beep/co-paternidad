import 'package:flutter/material.dart';
import '../services/family_service.dart';
import '../services/auth_service.dart';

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

  void _showAddPostDialog() {
    final contentController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        bool isSubmitting = false;
        return StatefulBuilder(
          builder: (context, setStateDialog) {
            return AlertDialog(
              title: const Text('Escribir en el Diario'),
              content: TextField(
                controller: contentController,
                decoration: const InputDecoration(hintText: '¿Qué quieres recordar hoy?'),
                maxLines: 4,
              ),
              actions: [
                TextButton(
                  onPressed: isSubmitting ? null : () => Navigator.pop(context),
                  child: const Text('Cancelar'),
                ),
                ElevatedButton(
                  onPressed: isSubmitting
                      ? null
                      : () async {
                          final content = contentController.text.trim();
                          if (content.isEmpty) return;

                          setStateDialog(() => isSubmitting = true);
                          final user = authService.currentUser;
                          final authorName = user?.displayName ?? 'Usuario';
                          
                          // Default avatar if none
                          final avatarUrl = 'https://ui-avatars.com/api/?name=${Uri.encodeComponent(authorName)}&background=random';

                          final success = await familyService.createDiaryPost(
                            content: content,
                            authorName: authorName,
                            avatarUrl: avatarUrl,
                          );
                          setStateDialog(() => isSubmitting = false);

                          if (success) {
                            if (context.mounted) Navigator.pop(context);
                            _loadPosts();
                          } else {
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Error al crear la entrada')),
                              );
                            }
                          }
                        },
                  child: isSubmitting
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Text('Guardar'),
                ),
              ],
            );
          },
        );
      },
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
                    return _buildDiaryPost(
                      context,
                      author: post['authorName'] ?? 'Usuario',
                      date: _formatDate(post['createdAt']),
                      text: post['content'] ?? '',
                      imageUrl: post['imageUrl'],
                      avatarUrl: post['avatarUrl'] ?? 'https://i.pravatar.cc/150',
                    );
                  },
                ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddPostDialog,
        backgroundColor: Colors.purple,
        child: const Icon(Icons.edit, color: Colors.white),
      ),
    );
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

  Widget _buildDiaryPost(
    BuildContext context, {
    required String author,
    required String date,
    required String text,
    String? imageUrl,
    required String avatarUrl,
  }) {
    final theme = Theme.of(context);

    return Card(
      elevation: 0,
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: theme.colorScheme.outline.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Cabecera del Post
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                CircleAvatar(
                  backgroundImage: NetworkImage(avatarUrl),
                  radius: 20,
                  backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.1),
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
                IconButton(
                  icon: const Icon(Icons.more_vert),
                  onPressed: () {},
                ),
              ],
            ),
          ),
          // Texto
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Text(text, style: const TextStyle(fontSize: 15, height: 1.4)),
          ),
          const SizedBox(height: 12),
          // Imagen (Si hay)
          if (imageUrl != null && imageUrl.isNotEmpty)
            ClipRRect(
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
              child: Image.network(
                imageUrl,
                width: double.infinity,
                height: 200,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stackTrace) => const SizedBox(),
              ),
            ),
          // Si no hay imagen, un padding inferior extra
          if (imageUrl == null || imageUrl.isEmpty) const SizedBox(height: 16),
        ],
      ),
    );
  }
}
