import 'package:coparenting_flutter/models/expediente.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:coparenting_flutter/widgets/expediente_widgets.dart';

void main() {
  final now = DateTime(2026, 11, 16, 10);

  test('clasifica registros medicos por titulo y tipo', () {
    expect(
      healthKindOf({'record_type': 'otro', 'title': buildSymptomTitle(['Fiebre', 'Tos'])}),
      HealthKind.symptom,
    );
    expect(
      healthKindOf({'record_type': 'receta', 'title': buildMedicationTitle('Paracetamol')}),
      HealthKind.medication,
    );
    expect(healthKindOf({'record_type': 'receta', 'title': 'Receta del pediatra'}), HealthKind.prescription);
    expect(healthKindOf({'record_type': 'cita', 'title': 'Revision'}), HealthKind.appointment);
    expect(cleanHealthTitle('Síntoma: Fiebre, Tos'), 'Fiebre, Tos');
  });

  test('proxima cita ignora pasadas y elige la mas cercana', () {
    final recs = [
      {'record_type': 'cita', 'title': 'Vieja', 'record_date': '2026-11-01'},
      {'record_type': 'cita', 'title': 'Lejana', 'record_date': '2026-12-20'},
      {'record_type': 'cita', 'title': 'Cerca', 'record_date': '2026-11-18'},
      {'record_type': 'otro', 'title': 'Otro', 'record_date': '2026-11-17'},
    ];
    expect(nextAppointment(recs, now)!['title'], 'Cerca');
    expect(nextAppointment([], now), isNull);
  });

  test('historial agrupado por fecha, reciente primero', () {
    final days = groupByDate([
      {'record_date': '2026-11-10', 'title': 'a'},
      {'record_date': '2026-11-16', 'title': 'b'},
      {'record_date': '2026-11-16', 'title': 'c'},
    ]);
    expect(days.map((d) => d.date), ['2026-11-16', '2026-11-10']);
    expect(days.first.items.length, 2);
    expect(dayLabel('2026-11-16', now), 'Hoy');
    expect(dayLabel('2026-11-15', now), 'Ayer');
    expect(dayLabel('2026-11-10', now), '10/11/2026');
  });

  test('etiqueta del diario: construir y leer', () {
    final c = buildDiaryContent('Sueño', '20 min · siesta', childName: 'Ana');
    expect(c, '[Sueño|Ana] 20 min · siesta');
    final t = parseDiaryTag(c)!;
    expect((t.tag, t.child, t.text), ('Sueño', 'Ana', '20 min · siesta'));
    expect(parseDiaryTag('[Otra cosa] hola'), isNull);
    expect(parseDiaryTag('Texto libre'), isNull);
  });

  test('resumen de hoy cuenta categorias distintas y hitos', () {
    final today = DateTime(2026, 11, 16, 8).toIso8601String();
    final old = DateTime(2026, 11, 10, 8).toIso8601String();
    final posts = [
      {'content': '[Comida|Ana] 10 min', 'createdAt': today},
      {'content': '[Comida|Ana] otra', 'createdAt': today},
      {'content': '[Sueño|Ana] 30 min', 'createdAt': today},
      {'content': '[Hito|Ana] Primeros pasos', 'createdAt': today},
      {'content': '[Juego|Ana] ayer', 'createdAt': old},
      {'content': '[Escuela|Beto] x', 'createdAt': today},
      {'content': 'recuerdo libre', 'createdAt': today},
    ];
    final s = dailySummary(posts, DateTime(2026, 11, 16, 20), childName: 'Ana');
    expect(s.done, {'Comida', 'Sueño'});
    expect(s.milestonesToday, 1);
    expect(s.progress, closeTo(0.4, 1e-9));
  });

  test('linea de tiempo mezcla medidas e hitos del hijo/a', () {
    final ev = growthTimeline(
      growth: [
        {'measurement_date': '2026-10-01', 'height_cm': 98.5, 'weight_kg': 15.0},
      ],
      posts: [
        {'content': '[Hito|Ana] Primeros pasos', 'createdAt': DateTime(2026, 11, 2).toIso8601String()},
        {'content': '[Hito|Beto] Aprendió a leer', 'createdAt': DateTime(2026, 11, 3).toIso8601String()},
      ],
      childName: 'Ana',
    );
    expect(ev.length, 2);
    expect(ev.first.title, 'Primeros pasos');
    expect(ev.last.detail, '98.5 cm · 15 kg');
  });

  test('temporizador formatea', () {
    expect(formatDuration(const Duration(seconds: 75)), '01:15');
    expect(durationText(const Duration(minutes: 90)), '1 h 30 min');
  });

  testWidgets('tarjeta de salud y anillo se muestran sin gradientes', (t) async {
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListView(
            children: [
              ChildHealthCard(
                childName: 'Ana',
                allergies: const [
                  {'severity': 'grave'},
                ],
                vaccines: const [],
                records: const [],
              ),
              const ProgressRing(progress: 0.4, label: '2/5'),
            ],
          ),
        ),
      ),
    );
    expect(find.text('Tarjeta de salud'), findsOneWidget);
    expect(find.text('1 alergia grave'), findsOneWidget);
    expect(find.text('Sin citas próximas'), findsOneWidget);
    expect(find.text('2/5'), findsOneWidget);
  });
}
