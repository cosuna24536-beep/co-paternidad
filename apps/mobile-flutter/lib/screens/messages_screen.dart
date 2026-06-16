import 'package:flutter/material.dart';
import 'ai_chat_screen.dart';
import 'p2p_chat_screen.dart';

class MessagesScreen extends StatelessWidget {
  const MessagesScreen({super.key});

  @override
  Widget build(BuildContext context) {


    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Row(children: [
          Image.asset('assets/images/logo.png', width: 26, height: 26),
          const SizedBox(width: 8),
          const Text('CoParenting', style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF0B1C30), fontSize: 17)),
        ]),
        actions: [
          const IconButton(icon: Icon(Icons.notifications_outlined, color: Color(0xFF424754)), onPressed: null),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          _buildChatItem(
            context,
            name: 'Mediador IA',
            lastMessage: 'Tu asistente de co-parentalidad. Puede agendar eventos cuando lleguen a un acuerdo.',
            time: '',
            unread: 0,
            isAI: true,
            onTap: () {
              Navigator.of(context).push(MaterialPageRoute(builder: (_) => const AiChatScreen()));
            },
          ),
          _buildChatItem(
            context,
            name: 'Chat Familiar',
            lastMessage: 'Conversación directa con el co-padre/madre.',
            time: '',
            unread: 0,
            isAI: false,
            onTap: () {
              Navigator.of(context).push(MaterialPageRoute(builder: (_) => const P2pChatScreen()));
            },
          ),
        ],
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
      margin: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Stack(
          children: [
            CircleAvatar(
              radius: 26,
              backgroundColor: isAI ? theme.colorScheme.primary.withValues(alpha: 0.1) : Colors.green.withValues(alpha: 0.1),
              child: Icon(isAI ? Icons.smart_toy : Icons.family_restroom, color: isAI ? theme.colorScheme.primary : Colors.green),
            ),
            if (isAI)
              Positioned(
                bottom: 0,
                right: 0,
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                  child: Icon(Icons.bolt, size: 12, color: theme.colorScheme.primary),
                ),
              ),
          ],
        ),
        title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4.0),
          child: Text(
            lastMessage,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: theme.colorScheme.onSurfaceVariant, fontSize: 12),
          ),
        ),
        trailing: unread > 0
            ? Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(color: theme.colorScheme.primary, shape: BoxShape.circle),
                child: Text(unread.toString(), style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
              )
            : const Icon(Icons.chevron_right),
        onTap: onTap,
      ),
    );
  }
}
