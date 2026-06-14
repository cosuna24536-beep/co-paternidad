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
  DateTime _focusedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime? _selectedDay;

  static const _weekDayNames = ['Lun', 'Mar', 'Mié', 'Jue', 'Vie', 'Sáb', 'Dom'];
  static const _monthNames = [
    'Enero', 'Febrero', 'Marzo', 'Abril', 'Mayo', 'Junio',
    'Julio', 'Agosto', 'Septiembre', 'Octubre', 'Noviembre', 'Diciembre',
  ];

  @override
  void initState() {
    super.initState();
    _selectedDay = DateTime.now();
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

  List<dynamic> _eventsForDay(DateTime day) {
    return _events.where((e) {
      try {
        final dateStr = e['eventDate'] as String? ?? e['date'] as String? ?? '';
        final d = DateTime.parse(dateStr);
        return d.year == day.year && d.month == day.month && d.day == day.day;
      } catch (_) {
        return false;
      }
    }).toList();
  }

  List<DateTime?> _buildMonthDays(DateTime month) {
    final firstDay = DateTime(month.year, month.month, 1);
    // Monday = 1, so offset = weekday - 1 (Mon = 0 offset, Sun = 6 offset)
    final startOffset = (firstDay.weekday - 1) % 7;
    final daysInMonth = DateUtils.getDaysInMonth(month.year, month.month);

    final cells = <DateTime?>[];
    // Leading nulls
    for (int i = 0; i < startOffset; i++) {
      cells.add(null);
    }
    // Actual days
    for (int d = 1; d <= daysInMonth; d++) {
      cells.add(DateTime(month.year, month.month, d));
    }
    // Trailing nulls to complete the last week
    while (cells.length % 7 != 0) {
      cells.add(null);
    }
    return cells;
  }

  void _prevMonth() {
    setState(() {
      _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month - 1);
    });
  }

  void _nextMonth() {
    setState(() {
      _focusedMonth = DateTime(_focusedMonth.year, _focusedMonth.month + 1);
    });
  }

  void _goToToday() {
    setState(() {
      _focusedMonth = DateTime(DateTime.now().year, DateTime.now().month);
      _selectedDay = DateTime.now();
    });
  }

  Future<void> _showMonthYearPicker() async {
    int tempYear = _focusedMonth.year;
    int tempMonth = _focusedMonth.month;

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Ir a mes/año', style: TextStyle(fontWeight: FontWeight.bold)),
          contentPadding: const EdgeInsets.fromLTRB(24, 12, 24, 0),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ── Selector de año ──
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    icon: const Icon(Icons.chevron_left),
                    onPressed: () => setDialogState(() => tempYear--),
                  ),
                  Text(
                    '$tempYear',
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    icon: const Icon(Icons.chevron_right),
                    onPressed: () => setDialogState(() => tempYear++),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              // ── Grid de 12 meses ──
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: List.generate(12, (i) {
                  final month = i + 1;
                  final isSelected = month == tempMonth;
                  final isCurrentMonth = month == DateTime.now().month && tempYear == DateTime.now().year;
                  return GestureDetector(
                    onTap: () => setDialogState(() => tempMonth = month),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      width: 60,
                      height: 38,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? Theme.of(context).colorScheme.primary
                            : isCurrentMonth
                                ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.12)
                                : Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(8),
                        border: isCurrentMonth && !isSelected
                            ? Border.all(color: Theme.of(context).colorScheme.primary, width: 1)
                            : null,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        _monthNames[i].substring(0, 3),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          color: isSelected ? Colors.white : Colors.black87,
                        ),
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 8),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar'),
            ),
            ElevatedButton(
              onPressed: () {
                setState(() {
                  _focusedMonth = DateTime(tempYear, tempMonth);
                  // Si el mes/año coincide con el día seleccionado, mantenerlo; si no, deseleccionar
                  if (_selectedDay != null &&
                      (_selectedDay!.year != tempYear || _selectedDay!.month != tempMonth)) {
                    _selectedDay = null;
                  }
                });
                Navigator.pop(ctx);
              },
              child: const Text('Ir'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final today = DateTime.now();
    final cells = _buildMonthDays(_focusedMonth);
    final selectedEvents = _selectedDay != null ? _eventsForDay(_selectedDay!) : [];

    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text('Calendario', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.today),
            tooltip: 'Hoy',
            onPressed: _goToToday,
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Actualizar',
            onPressed: _loadEvents,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // ── Cabecera mes/año con flechas ──
                Container(
                  color: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                  child: Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.chevron_left),
                        onPressed: _prevMonth,
                      ),
                      Expanded(
                        child: GestureDetector(
                          onTap: _showMonthYearPicker,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '${_monthNames[_focusedMonth.month - 1]} ${_focusedMonth.year}',
                                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                              ),
                              const SizedBox(width: 4),
                              Icon(Icons.arrow_drop_down, color: Colors.grey.shade600),
                            ],
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.chevron_right),
                        onPressed: _nextMonth,
                      ),
                    ],
                  ),
                ),

                // ── Nombres de días ──
                Container(
                  color: Colors.white,
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    children: _weekDayNames.map((name) {
                      final isSun = name == 'Dom';
                      return Expanded(
                        child: Text(
                          name,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: isSun ? Colors.red.shade400 : Colors.grey.shade600,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),

                // ── Grid del mes ──
                Container(
                  color: Colors.white,
                  padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                  child: GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: cells.length,
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 7,
                      childAspectRatio: 1.0,
                    ),
                    itemBuilder: (context, index) {
                      final day = cells[index];
                      if (day == null) return const SizedBox.shrink();

                      final isToday = day.year == today.year && day.month == today.month && day.day == today.day;
                      final isSelected = _selectedDay != null &&
                          day.year == _selectedDay!.year &&
                          day.month == _selectedDay!.month &&
                          day.day == _selectedDay!.day;
                      final dayEvents = _eventsForDay(day);
                      final hasEvents = dayEvents.isNotEmpty;
                      final isSunday = day.weekday == DateTime.sunday;
                      final isPast = day.isBefore(DateTime(today.year, today.month, today.day));

                      return GestureDetector(
                        onTap: () => setState(() => _selectedDay = day),
                        child: Container(
                          margin: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            color: isSelected
                                ? theme.colorScheme.primary
                                : isToday
                                    ? theme.colorScheme.primary.withValues(alpha: 0.12)
                                    : Colors.transparent,
                            shape: BoxShape.circle,
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                '${day.day}',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: isToday || isSelected ? FontWeight.bold : FontWeight.normal,
                                  color: isSelected
                                      ? Colors.white
                                      : isSunday
                                          ? Colors.red.shade400
                                          : isPast
                                              ? Colors.grey.shade400
                                              : Colors.black87,
                                ),
                              ),
                              if (hasEvents)
                                Container(
                                  width: 5,
                                  height: 5,
                                  margin: const EdgeInsets.only(top: 2),
                                  decoration: BoxDecoration(
                                    color: isSelected ? Colors.white : theme.colorScheme.secondary,
                                    shape: BoxShape.circle,
                                  ),
                                )
                              else
                                const SizedBox(height: 7),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),

                const Divider(height: 1),

                // ── Eventos del día seleccionado ──
                Expanded(
                  child: _selectedDay == null
                      ? const SizedBox.shrink()
                      : selectedEvents.isEmpty
                          ? Center(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.event_available, size: 48, color: Colors.grey.shade300),
                                  const SizedBox(height: 12),
                                  Text(
                                    'Sin eventos el ${_selectedDay!.day} de ${_monthNames[_selectedDay!.month - 1]}',
                                    style: TextStyle(color: Colors.grey.shade500),
                                    textAlign: TextAlign.center,
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'El Mediador IA puede agendar eventos\ncuando lleguen a un acuerdo.',
                                    style: TextStyle(color: Colors.grey.shade400, fontSize: 12),
                                    textAlign: TextAlign.center,
                                  ),
                                ],
                              ),
                            )
                          : ListView.builder(
                              padding: const EdgeInsets.all(16),
                              itemCount: selectedEvents.length,
                              itemBuilder: (context, index) {
                                return _buildEventCard(selectedEvents[index], theme);
                              },
                            ),
                ),
              ],
            ),
    );
  }

  Widget _buildEventCard(Map<String, dynamic> event, ThemeData theme) {
    final title = event['title'] as String? ?? 'Evento';
    final time = event['eventTime'] ?? event['time'] ?? '';
    final location = event['location'] as String?;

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
          leading: CircleAvatar(
            backgroundColor: theme.colorScheme.primary.withValues(alpha: 0.1),
            child: Icon(Icons.event, color: theme.colorScheme.primary, size: 20),
          ),
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (time.isNotEmpty) ...[
                const SizedBox(height: 4),
                Row(children: [
                  Icon(Icons.access_time, size: 13, color: Colors.grey.shade600),
                  const SizedBox(width: 4),
                  Text(time, style: TextStyle(fontSize: 13, color: Colors.grey.shade600)),
                ]),
              ],
              if (location != null && location.isNotEmpty) ...[
                const SizedBox(height: 2),
                Row(children: [
                  Icon(Icons.location_on, size: 13, color: Colors.grey.shade600),
                  const SizedBox(width: 4),
                  Text(location, style: TextStyle(fontSize: 13, color: Colors.grey.shade600)),
                ]),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
