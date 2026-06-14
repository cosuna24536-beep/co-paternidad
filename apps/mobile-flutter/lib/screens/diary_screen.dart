import 'package:flutter/material.dart';

class DiaryScreen extends StatelessWidget {
  const DiaryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Diario de Vida', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.add_photo_alternate_outlined),
            onPressed: () {},
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          _buildDiaryPost(
            context,
            author: 'Ana',
            date: 'Hoy, 2:15 PM',
            text: '¡Mateo se sacó un 10 en su examen de matemáticas! 🎉',
            imageUrl: 'https://images.unsplash.com/photo-1503454537195-1dc534b36f41?auto=format&fit=crop&w=600&q=80',
            avatarUrl: 'https://i.pravatar.cc/150?img=5',
          ),
          const SizedBox(height: 16),
          _buildDiaryPost(
            context,
            author: 'Tú',
            date: 'Ayer, 5:30 PM',
            text: 'Tarde de parque con los niños. Estaban muy felices de probar las nuevas bicicletas.',
            imageUrl: 'https://images.unsplash.com/photo-1475510617637-252f9c3eb06f?auto=format&fit=crop&w=600&q=80',
            avatarUrl: 'https://i.pravatar.cc/150?img=11',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {},
        backgroundColor: Colors.purple,
        child: const Icon(Icons.edit, color: Colors.white),
      ),
    );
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
          if (imageUrl != null)
            ClipRRect(
              borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
              child: Image.network(
                imageUrl,
                width: double.infinity,
                height: 200,
                fit: BoxFit.cover,
              ),
            ),
          // Si no hay imagen, un padding inferior extra
          if (imageUrl == null) const SizedBox(height: 16),
        ],
      ),
    );
  }
}
