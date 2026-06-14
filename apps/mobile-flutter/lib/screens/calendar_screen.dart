import 'package:flutter/material.dart';
import '../services/family_service.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});

  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  bool _isLoading = true;
  List<dynamic> _events = [];
  DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _loadEvents();
  }

  Future<void> _loadEvents() async {
    setState(() => _isLoading = true);
    final events = await familyService.fetchEvents();
    setState(() {
      _events = events;
      _isLoading = false;
    });
  }

  List<dynamic> get _upcomingEvents {
    final today = DateTime.now();
    return _events.where((e) {
      try {
        final date = DateTime.parse(e['eventDate'] ?? e['date'] ?? '');
        return !date.isBefore(DateTime(today.year, today.month, today.day));
      } catch (_) {
        return true;
      }
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final now = DateTime.now();

    // Días de la semana actual
    final weekDays = List.generate(7, (i) {
      final day = now.subtract(Duration(days: now.weekday - 1 - i));
      return day;
    });

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text('Calendario', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _loadEvents,
          ),
        ],
      ),
      body: Column(
        children: [
          // Navegador de días de la semana
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: weekDays.map((day) {
                final isToday = day.day == now.day && day.month == now.month;
                final isSelected = day.day == _selectedDate.day && day.month == _selectedDate.month;
                final dayNames = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];
                return GestureDetector(
                  onTap: () => setState(() => _selectedDate = day),
                  child: Column(
                    children: [
                      Text(
                        dayNames[day.weekday - 1],
                        style: TextStyle(
                          color: isSelected ? theme.colorScheme.primary : Colors.grey,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: isSelected ? theme.colorScheme.primary : Colors.transparent,
                          shape: BoxShape.circle,
                          border: isToday && !isSelected ? Border.all(color: theme.colorScheme.primary) : null,
                        ),
                        child: Text(
                          '${day.day}',
                          style: TextStyle(
                            color: isSelected ? Colors.white : (isToday ? theme.colorScheme.primary : Colors.black87),
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 8),
          // Lista de eventos
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _upcomingEvents.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.event_available, size: 64, color: Colors.grey.shade300),
                            const SizedBox(height: 16),
                            Text(
                              'No hay eventos próximos',
                              style: TextStyle(color: Colors.grey.shade500, fontSize: 16),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'El Mediador IA puede agendar eventos\ncuando lleguen a un acuerdo en el chat.',
                              style: TextStyle(color: Colors.grey.shade400, fontSize: 13),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _upcomingEvents.length,
                        itemBuilder: (context, index) {
                          final event = _upcomingEvents[index];
                          return _buildEventCard(event, theme);
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildEventCard(Map<String, dynamic> event, ThemeData theme) {
    final title = event['title'] as String? ?? 'Evento';
    final dateStr = event['eventDate'] ?? event['date'] ?? '';
    final time = event['eventTime'] ?? event['time'] ?? '';
    final location = event['location'] as String?;

    String formattedDate = dateStr;
    try {
      final d = DateTime.parse(dateStr);
      formattedDate = '${d.day}/${d.month}/${d.year}';
    } catch (_) {}

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 1,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border(left: BorderSide(color: theme.colorScheme.primary, width: 4)),
        ),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 4),
              Row(children: [
                const Icon(Icons.calendar_today, size: 13, color: Colors.grey),
                const SizedBox(width: 4),
                Text(formattedDate, style: const TextStyle(fontSize: 13)),
                if (time.isNotEmpty) ...[
                  const SizedBox(width: 12),
                  const Icon(Icons.access_time, size: 13, color: Colors.grey),
                  const SizedBox(width: 4),
                  Text(time, style: const TextStyle(fontSize: 13)),
                ],
              ]),
              if (location != null && location.isNotEmpty) ...[
                const SizedBox(height: 2),
                Row(children: [
                  const Icon(Icons.location_on, size: 13, color: Colors.grey),
                  const SizedBox(width: 4),
                  Text(location, style: const TextStyle(fontSize: 13)),
                ]),
              ],
            ],
          ),
          isThreeLine: true,
        ),
      ),
    );
  }
}
