import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:coparenting_flutter/models/custody_calendar.dart';
import 'package:coparenting_flutter/widgets/activity_pill.dart';

void main() {
  test('eventKind prefiere el tipo guardado sobre el titulo', () {
    expect(eventKind({'title': 'Entrega en la escuela', 'type': 'visita'}), ActivityKind.visita);
    expect(eventKind({'title': 'Zapatos', 'type': null}), ActivityKind.evento);
  });

  test('eventKind deduce el tipo por titulo', () {
    expect(eventKind({'title': 'Entrega en la escuela'}), ActivityKind.entrega);
    expect(eventKind({'title': 'Recoger a Sofía'}), ActivityKind.entrega);
    expect(eventKind({'title': 'Visita con abuelos'}), ActivityKind.visita);
    expect(eventKind({'title': 'Cita con el pediatra'}), ActivityKind.evento);
  });

  testWidgets('encabezado grande y pildoras con texto', (t) async {
    await t.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Column(children: [
          AgendaDateHeader(day: DateTime(2026, 11, 17), isToday: true),
          const ActivityPill(kind: ActivityKind.visita),
          const ActivityCard(kind: ActivityKind.entrega, title: 'Recibes de Ana'),
        ]),
      ),
    ));
    expect(find.text('17'), findsOneWidget);
    expect(find.text('Martes · Hoy'), findsOneWidget);
    expect(find.text('noviembre de 2026'), findsOneWidget);
    expect(find.text('Visita'), findsOneWidget);
    expect(find.text('Entrega'), findsOneWidget);
  });
}
