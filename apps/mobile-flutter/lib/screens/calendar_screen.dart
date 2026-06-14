import 'package:flutter/material.dart';

class CalendarScreen extends StatelessWidget {
  const CalendarScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text('Calendario', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      body: Column(
        children: [
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildDay('Lun', '10', false),
                _buildDay('Mar', '11', false),
                _buildDay('Mié', '12', true), // Today
                _buildDay('Jue', '13', false),
                _buildDay('Vie', '14', false),
                _buildDay('Sáb', '15', false),
                _buildDay('Dom', '16', false),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0),
            child: Row(
              children: [
                Container(width: 12, height: 12, decoration: const BoxDecoration(color: Color(0xFF4A90E2), shape: BoxShape.circle)),
                const SizedBox(width: 8),
                const Text('Tu turno'),
                const SizedBox(width: 16),
                Container(width: 12, height: 12, decoration: const BoxDecoration(color: Color(0xFFF5A623), shape: BoxShape.circle)),
                const SizedBox(width: 8),
                const Text('Turno de Ana'),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                const Text('Hoy, Miércoles 12', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)),
                const SizedBox(height: 12),
                _buildEventCard('Clase de Natación', '4:00 PM - 5:00 PM', 'Centro Deportivo', const Color(0xFF4A90E2)),
                _buildEventCard('Cita con Dentista', '6:30 PM', 'Consultorio Dr. Pérez', Colors.redAccent),
                const SizedBox(height: 24),
                const Text('Viernes 14', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)),
                const SizedBox(height: 12),
                _buildEventCard('Intercambio de custodia', '6:00 PM', 'Casa de Ana', const Color(0xFFF5A623)),
              ],
            ),
          )
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {},
        backgroundColor: const Color(0xFF4A90E2),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }

  Widget _buildDay(String day, String date, bool isToday) {
    return Column(
      children: [
        Text(day, style: TextStyle(color: isToday ? const Color(0xFF4A90E2) : Colors.grey, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: isToday ? const Color(0xFF4A90E2) : Colors.transparent,
            shape: BoxShape.circle,
          ),
          child: Text(date, style: TextStyle(color: isToday ? Colors.white : Colors.black87, fontWeight: FontWeight.bold)),
        ),
        const SizedBox(height: 4),
        // Indicador de custodia
        Container(width: 6, height: 6, decoration: BoxDecoration(color: int.parse(date) % 2 == 0 ? const Color(0xFF4A90E2) : const Color(0xFFF5A623), shape: BoxShape.circle)),
      ],
    );
  }

  Widget _buildEventCard(String title, String time, String location, Color color) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 1,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          border: Border(left: BorderSide(color: color, width: 6)),
        ),
        child: ListTile(
          title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 4),
              Row(children: [const Icon(Icons.access_time, size: 14, color: Colors.grey), const SizedBox(width: 4), Text(time)]),
              const SizedBox(height: 2),
              Row(children: [const Icon(Icons.location_on, size: 14, color: Colors.grey), const SizedBox(width: 4), Text(location)]),
            ],
          ),
          isThreeLine: true,
        ),
      ),
    );
  }
}
