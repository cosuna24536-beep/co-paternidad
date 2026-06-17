import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../services/auth_service.dart';
import '../services/family_service.dart';
import 'ai_chat_screen.dart';
import 'calendar_screen.dart';
import 'expenses_screen.dart';
import 'login_screen.dart';
import 'messages_screen.dart';
import 'settings_screen.dart';
import 'vault_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  List<dynamic> _nextEvents = [];
  List<Map<String, dynamic>> _children = [];
  Map<String, dynamic>? _balance;
  bool _hasFamily = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final familyId = authService.activeFamilyId;
    setState(() {
      _hasFamily = familyId != null;
      _isLoading = true;
    });

    if (familyId == null) {
      setState(() {
        _nextEvents = [];
        _children = [];
        _balance = null;
        _isLoading = false;
      });
      return;
    }

    final results = await Future.wait([
      familyService.fetchEvents(),
      familyService.fetchChildren(),
      familyService.fetchExpensesBalance(),
    ]);

    if (!mounted) return;
    setState(() {
      _nextEvents = results[0] as List<dynamic>? ?? [];
      _children = results[1] as List<Map<String, dynamic>>? ?? [];
      _balance = results[2] as Map<String, dynamic>?;
      _isLoading = false;
    });
  }

  void _showProfileDialog(BuildContext context) {
    final user = authService.currentUser;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: const Text('Perfil'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 40,
              backgroundColor: Theme.of(
                context,
              ).colorScheme.primary.withValues(alpha: 0.1),
              child: Text(
                user?.displayName.isNotEmpty == true
                    ? user!.displayName[0].toUpperCase()
                    : 'U',
                style: TextStyle(
                  fontSize: 32,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(
              user?.displayName ?? 'Usuario',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            const SizedBox(height: 4),
            Text(user?.email ?? '', style: const TextStyle(color: Colors.grey)),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              icon: const Icon(Icons.settings),
              label: const Text('Ajustes de Familia'),
              onPressed: () {
                Navigator.pop(context);
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SettingsScreen()),
                );
              },
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cerrar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade50,
              foregroundColor: Colors.red,
            ),
            onPressed: () async {
              await authService.signOut();
              if (context.mounted) {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (context) => const LoginScreen()),
                  (route) => false,
                );
              }
            },
            child: const Text('Cerrar sesión'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = authService.currentUser;
    final firstName = user?.displayName.split(' ').first ?? 'Usuario';
    final initial = firstName.isNotEmpty ? firstName[0].toUpperCase() : 'U';
    final theyOwe = (_balance?['theyOwe'] as num?)?.toDouble() ?? 0;
    final iOwe = (_balance?['iOwe'] as num?)?.toDouble() ?? 0;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FB),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadData,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildTopBar(context, initial),
                      const SizedBox(height: 24),
                      Text(
                        'Hola, $firstName',
                        style: GoogleFonts.inter(
                          fontSize: 30,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF0D1B2A),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _hasFamily
                            ? 'Tu panorama familiar de hoy, en un solo lugar.'
                            : 'Configura tu familia para empezar a coordinar todo.',
                        style: GoogleFonts.inter(
                          fontSize: 14,
                          height: 1.45,
                          color: const Color(0xFF6D7A8C),
                        ),
                      ),
                      const SizedBox(height: 20),
                      _buildHeroCard(context, theyOwe, iOwe),
                      const SizedBox(height: 18),
                      _buildChildrenRow(),
                      const SizedBox(height: 28),
                      _buildSectionHeader(
                        'Herramientas clave',
                        'Todo lo importante, rápido',
                      ),
                      const SizedBox(height: 14),
                      _buildActionGrid(context),
                      const SizedBox(height: 28),
                      _buildSectionHeader(
                        'Próximo evento',
                        'Lo que sigue para tu familia',
                      ),
                      const SizedBox(height: 14),
                      if (_isLoading)
                        const Center(child: CircularProgressIndicator())
                      else if (!_hasFamily)
                        _buildNoFamilyCard()
                      else if (_nextEvents.isEmpty)
                        _buildEmptyEventCard()
                      else
                        _buildNextEventCard(_nextEvents.first),
                      const SizedBox(height: 28),
                      _buildSectionHeader(
                        'Estado del hogar',
                        'Señales rápidas para operar sin fricción',
                      ),
                      const SizedBox(height: 14),
                      _buildInsightRow(theyOwe, iOwe),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(BuildContext context, String initial) {
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0B1C30).withValues(alpha: 0.06),
                blurRadius: 18,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Image.asset('assets/images/brand_mark.png'),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'CoParenting MX',
                style: GoogleFonts.inter(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF0D1B2A),
                ),
              ),
              Text(
                'Centro familiar',
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: const Color(0xFF7B8797),
                ),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: _loadData,
          icon: const Icon(Icons.refresh_rounded, color: Color(0xFF5A6678)),
        ),
        GestureDetector(
          onTap: () => _showProfileDialog(context),
          child: CircleAvatar(
            radius: 20,
            backgroundColor: const Color(0xFF0E5CC9),
            child: Text(
              initial,
              style: GoogleFonts.inter(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHeroCard(BuildContext context, double theyOwe, double iOwe) {
    final accent = _hasFamily
        ? const Color(0xFF0E5CC9)
        : const Color(0xFF68758A);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(28),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF12325F), Color(0xFF0F5CCB)],
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0E5CC9).withValues(alpha: 0.22),
            blurRadius: 30,
            offset: const Offset(0, 18),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Image.asset('assets/images/brand_mark.png'),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _hasFamily
                          ? 'Familia conectada'
                          : 'Configuración pendiente',
                      style: GoogleFonts.inter(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _hasFamily
                          ? '${_children.length} perfiles de hijos disponibles'
                          : 'Aún falta crear o unirse a una familia',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        color: Colors.white.withValues(alpha: 0.78),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: _buildHeroMetric(
                  'Te deben',
                  '\$${theyOwe.toStringAsFixed(0)}',
                  const Color(0xFF75F0C4),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildHeroMetric(
                  'Debes',
                  '\$${iOwe.toStringAsFixed(0)}',
                  const Color(0xFFFFC097),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildHeroMetric(
                  'Estado',
                  _hasFamily ? 'Activo' : 'Sin familia',
                  accent,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHeroMetric(String label, String value, Color accent) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Colors.white.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: accent == const Color(0xFF0E5CC9) ? Colors.white : accent,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildChildrenRow() {
    if (!_hasFamily) {
      return const SizedBox.shrink();
    }

    return SizedBox(
      height: 78,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: _children.isEmpty ? 1 : _children.length.clamp(0, 6),
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          if (_children.isEmpty) {
            return _buildChildPill(
              label: 'Sin perfiles',
              subtitle: 'Añade hijos',
              accent: const Color(0xFFE7EDF7),
            );
          }

          final child = _children[index];
          final name = child['displayName'] as String? ?? 'Hijo/a';
          final subtitle = child['birthDate'] != null
              ? 'Perfil activo'
              : 'Sin fecha';
          final accentColors = [
            const Color(0xFFE7F0FF),
            const Color(0xFFFFEEF0),
            const Color(0xFFEAF7F0),
            const Color(0xFFFFF6E6),
          ];

          return _buildChildPill(
            label: name,
            subtitle: subtitle,
            accent: accentColors[index % accentColors.length],
          );
        },
      ),
    );
  }

  Widget _buildChildPill({
    required String label,
    required String subtitle,
    required Color accent,
  }) {
    final initial = label.isNotEmpty ? label[0].toUpperCase() : 'N';
    return Container(
      width: 122,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE3E9F3)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
            alignment: Alignment.center,
            child: Text(
              initial,
              style: GoogleFonts.inter(
                fontWeight: FontWeight.w700,
                color: const Color(0xFF0D1B2A),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF0D1B2A),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.inter(
                    fontSize: 11,
                    color: const Color(0xFF7A8798),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: GoogleFonts.inter(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: const Color(0xFF0D1B2A),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          subtitle,
          style: GoogleFonts.inter(
            fontSize: 13,
            color: const Color(0xFF7A8798),
          ),
        ),
      ],
    );
  }

  Widget _buildActionGrid(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      childAspectRatio: 1.18,
      shrinkWrap: true,
      crossAxisSpacing: 12,
      mainAxisSpacing: 12,
      physics: const NeverScrollableScrollPhysics(),
      children: [
        _buildActionCard(
          icon: Icons.receipt_long_rounded,
          title: 'Gastos',
          subtitle: 'Registra comprobantes y balance.',
          accent: const Color(0xFFFFF0E7),
          iconColor: const Color(0xFFF27A32),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const ExpensesScreen()),
            );
          },
        ),
        _buildActionCard(
          icon: Icons.calendar_month_rounded,
          title: 'Calendario',
          subtitle: 'Coordina traslados, citas y actividades.',
          accent: const Color(0xFFEAF0FF),
          iconColor: const Color(0xFF315FD6),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const CalendarScreen()),
            );
          },
        ),
        _buildActionCard(
          icon: Icons.chat_bubble_outline_rounded,
          title: 'Mensajes',
          subtitle: 'Revisa acuerdos y conversaciones recientes.',
          accent: const Color(0xFFEAF8F5),
          iconColor: const Color(0xFF1B9B7B),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const MessagesScreen()),
            );
          },
        ),
        _buildActionCard(
          icon: Icons.smart_toy_outlined,
          title: 'Mediador IA',
          subtitle: 'Aterriza acuerdos sin fricción.',
          accent: const Color(0xFFF3EEFF),
          iconColor: const Color(0xFF7653D6),
          onTap: () {
            if (!_hasFamily) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text(
                    'Crea o únete a una familia antes de usar el Mediador IA.',
                  ),
                ),
              );
              return;
            }
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AiChatScreen()),
            );
          },
        ),
        _buildActionCard(
          icon: Icons.folder_open_rounded,
          title: 'Baúl familiar',
          subtitle: 'Documentos, archivos y respaldo compartido.',
          accent: const Color(0xFFEEF1FE),
          iconColor: const Color(0xFF4A5FD4),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const VaultScreen()),
            );
          },
        ),
        _buildActionCard(
          icon: Icons.settings_suggest_rounded,
          title: 'Familia',
          subtitle: 'Invitaciones, roles y configuración.',
          accent: const Color(0xFFF6F7FA),
          iconColor: const Color(0xFF5D6B7C),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SettingsScreen()),
            );
          },
        ),
      ],
    );
  }

  Widget _buildActionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color accent,
    required Color iconColor,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Ink(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0xFFE3E9F3)),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF0B1C30).withValues(alpha: 0.04),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: accent,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: iconColor, size: 22),
              ),
              const Spacer(),
              Text(
                title,
                style: GoogleFonts.inter(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF0D1B2A),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.inter(
                  fontSize: 12.5,
                  height: 1.35,
                  color: const Color(0xFF7A8798),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNoFamilyCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE3E9F3)),
      ),
      child: Row(
        children: [
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: const Color(0xFFFFF2E8),
              borderRadius: BorderRadius.circular(16),
            ),
            child: const Icon(
              Icons.info_outline_rounded,
              color: Color(0xFFEF7B2D),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Aún no tienes una familia',
                  style: GoogleFonts.inter(
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF0D1B2A),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Ve a Familia para crear una o unirte con un código.',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    color: const Color(0xFF7A8798),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyEventCard() {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE3E9F3)),
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: const Color(0xFFEAF0FF),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(
              Icons.event_available_rounded,
              color: Color(0xFF315FD6),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Sin eventos próximos',
                  style: GoogleFonts.inter(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF0D1B2A),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Tu agenda está despejada. Puedes crear un evento nuevo o acordarlo desde Mediador IA.',
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    height: 1.4,
                    color: const Color(0xFF7A8798),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNextEventCard(Map<String, dynamic> event) {
    final title = event['title'] as String? ?? 'Evento';
    final dateStr = event['eventDate'] ?? event['date'] ?? '';
    final time = event['eventTime'] ?? event['time'] ?? '';
    final location = event['location'] as String? ?? '';

    String formattedDate = dateStr;
    try {
      final d = DateTime.parse(dateStr);
      final now = DateTime.now();
      final isToday =
          d.year == now.year && d.month == now.month && d.day == now.day;
      final isTomorrow =
          d.difference(DateTime(now.year, now.month, now.day)).inDays == 1;
      formattedDate = isToday
          ? 'Hoy'
          : isTomorrow
          ? 'Mañana'
          : '${d.day}/${d.month}/${d.year}';
    } catch (_) {}

    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFE3E9F3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF0FF),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(
                  Icons.event_rounded,
                  color: Color(0xFF315FD6),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: GoogleFonts.inter(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF0D1B2A),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$formattedDate${time.toString().isNotEmpty ? ' • $time' : ''}',
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        color: const Color(0xFF6D7A8C),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (location.isNotEmpty) ...[
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFF7F9FC),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.place_outlined,
                    size: 18,
                    color: Color(0xFF6D7A8C),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      location,
                      style: GoogleFonts.inter(
                        fontSize: 13,
                        color: const Color(0xFF6D7A8C),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInsightRow(double theyOwe, double iOwe) {
    return Row(
      children: [
        Expanded(
          child: _buildInsightCard(
            title: 'Balance',
            value: theyOwe >= iOwe ? 'A favor' : 'Pendiente',
            subtitle: 'Resumen de gastos compartidos',
            accent: const Color(0xFFEAF7F0),
            icon: Icons.account_balance_wallet_outlined,
            iconColor: const Color(0xFF1B9B7B),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildInsightCard(
            title: 'Hijos',
            value: _children.isEmpty
                ? 'Sin perfiles'
                : '${_children.length} activos',
            subtitle: 'Perfiles disponibles en familia',
            accent: const Color(0xFFFFF4EA),
            icon: Icons.favorite_border_rounded,
            iconColor: const Color(0xFFEF7B2D),
          ),
        ),
      ],
    );
  }

  Widget _buildInsightCard({
    required String title,
    required String value,
    required String subtitle,
    required Color accent,
    required IconData icon,
    required Color iconColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: const Color(0xFFE3E9F3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: accent,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(height: 16),
          Text(
            title,
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF7A8798),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: GoogleFonts.inter(
              fontSize: 17,
              fontWeight: FontWeight.w700,
              color: const Color(0xFF0D1B2A),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            subtitle,
            style: GoogleFonts.inter(
              fontSize: 12,
              height: 1.35,
              color: const Color(0xFF7A8798),
            ),
          ),
        ],
      ),
    );
  }
}
