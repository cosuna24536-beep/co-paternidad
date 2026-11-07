import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:coparenting_flutter/main.dart';

void main() {
  testWidgets('App starts on splash screen', (WidgetTester tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.byType(MaterialApp), findsOneWidget);
    expect(find.byType(Scaffold), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);

    // Drenar timers de navegación de SplashScreen
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpAndSettle();
  });
}
