import 'package:flutter/material.dart';

class MessagesScreen extends StatelessWidget {
  const MessagesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Chat IA', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: const Icon(Icons.search),
            onPressed: () {},
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          _buildChatItem(
            context,
            name: 'María (Ex-pareja)',
            lastMessage: 'Sí, paso por Mateo a las 3 PM.',
            time: '12:30 PM',
            unread: 0,
            avatarUrl: 'https://i.pravatar.cc/150?img=5',
          ),
          _buildChatItem(
            context,
            name: 'Mediador IA',
            lastMessage: 'Sugerencia: "Me parece bien, te espero".',
            time: '12:31 PM',
            unread: 1,
            isAI: true,
            avatarUrl: '',
          ),
          _buildChatItem(
            context,
            name: 'Dra. López (Pediatra)',
            lastMessage: 'Los resultados de los análisis están listos.',
            time: 'Ayer',
            unread: 0,
            avatarUrl: 'https://i.pravatar.cc/150?img=32',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {},
        backgroundColor: theme.colorScheme.primary,
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildChatItem(
    BuildContext context, {
    required String name,
    required String lastMessage,
    required String time,
    required int unread,
    required String avatarUrl,
    bool isAI = false,
  }) {
    final theme = Theme.of(context);

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Stack(
          children: [
            CircleAvatar(
              radius: 26,
              backgroundColor: isAI ? theme.colorScheme.primary.withValues(alpha: 0.1) : Colors.grey.shade200,
              backgroundImage: avatarUrl.isNotEmpty ? NetworkImage(avatarUrl) : null,
              child: isAI ? Icon(Icons.smart_toy, color: theme.colorScheme.primary) : null,
            ),
            if (isAI)
              Positioned(
                bottom: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(Icons.bolt, size: 12, color: theme.colorScheme.primary),
                ),
              )
          ],
        ),
        title: Text(
          name,
          style: TextStyle(fontWeight: unread > 0 ? FontWeight.bold : FontWeight.w600),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4.0),
          child: Text(
            lastMessage,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: unread > 0 ? theme.colorScheme.onSurface : theme.colorScheme.onSurfaceVariant,
              fontWeight: unread > 0 ? FontWeight.w500 : FontWeight.normal,
            ),
          ),
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              time,
              style: TextStyle(
                fontSize: 12,
                color: unread > 0 ? theme.colorScheme.primary : theme.colorScheme.onSurfaceVariant,
                fontWeight: unread > 0 ? FontWeight.bold : FontWeight.normal,
              ),
            ),
            if (unread > 0)
              Container(
                margin: const EdgeInsets.only(top: 4),
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  unread.toString(),
                  style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                ),
              ),
          ],
        ),
        onTap: () {},
      ),
    );
  }
}
