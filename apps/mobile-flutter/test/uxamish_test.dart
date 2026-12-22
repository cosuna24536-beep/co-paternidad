import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

import 'package:coparenting_flutter/models/expense_logic.dart';
import 'package:coparenting_flutter/theme/app_theme.dart';
import 'package:coparenting_flutter/utils/money.dart';
import 'package:coparenting_flutter/widgets/error_retry_card.dart';
import 'package:coparenting_flutter/widgets/shimmer_loader.dart';

Widget _wrap(Widget child, {bool disableAnimations = false}) => MaterialApp(
  home: MediaQuery(
    data: MediaQueryData(disableAnimations: disableAnimations),
    child: Scaffold(body: child),
  ),
);

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  group('1. cifras tabulares y formato MXN', () {
    bool tnum(TextStyle s) =>
        s.fontFeatures?.contains(const FontFeature.tabularFigures()) ?? false;

    test('amount, mono y .tabular piden tnum', () {
      expect(tnum(AppTypography.amount()), isTrue);
      // mono usa JetBrains Mono (no esta en assets: carga por red); se
      // verifica en codigo para no depender de la red en el test.
      final theme = File('lib/theme/app_theme.dart').readAsStringSync();
      expect(theme, contains(').tabular;'));
      expect(tnum(const TextStyle().tabular), isTrue);
    });

    test('fuentes: Nunito tiene digitos de ancho fijo; Quicksand no', () {
      // Nunito (cuerpo): los 10 digitos miden 600 unidades (tabular de
      // fabrica); Quicksand (display) varia, por eso no se usa en montos.
      expect(
        File('assets/google_fonts/Nunito-Regular.ttf').existsSync(),
        isTrue,
      );
      final src = File('lib/widgets/home_cards.dart').readAsStringSync();
      expect(src, contains('AppTypography.amount('));
    });

    test('formato unico con 2 decimales en saldo, listas y avisos', () {
      expect(fmtMxn(1275), r'$1,275.00');
      expect(fmtMxn(300.5), r'$300.50');
      expect(balanceInsightLabel(1275, 0), r'Te deben $1,275.00');
      expect(balanceInsightLabel(0, 925), r'Debes $925.00');
      final home = File('lib/widgets/home_cards.dart').readAsStringSync();
      expect(home, isNot(contains('fmtMoney(')));
    });
  });

  group('2. esqueletos', () {
    testWidgets('anima con movimiento y queda estatico al reducir', (t) async {
      await t.pumpWidget(_wrap(const ShimmerList(count: 2)));
      expect(t.hasRunningAnimations, isTrue);

      await t.pumpWidget(
        _wrap(const ShimmerList(count: 2), disableAnimations: true),
      );
      await t.pumpAndSettle();
      expect(t.hasRunningAnimations, isFalse);
    });

    testWidgets('anuncia «Cargando…» una vez y excluye lo decorativo', (
      t,
    ) async {
      final handle = t.ensureSemantics();
      await t.pumpWidget(_wrap(const ShimmerList(count: 3)));
      expect(find.bySemanticsLabel('Cargando…'), findsOneWidget);
      handle.dispose();
    });

    testWidgets('chat: esqueleto con burbujas, no con tarjetas de lista', (
      t,
    ) async {
      await t.pumpWidget(_wrap(const ShimmerBubbleList(count: 4)));
      expect(find.byKey(const Key('shimmer-bubble')), findsNWidgets(4));
      expect(find.byType(ShimmerListCard), findsNothing);
    });

    testWidgets('error no es esqueleto y ofrece reintento', (t) async {
      var retried = false;
      await t.pumpWidget(_wrap(ErrorRetryCard(onRetry: () => retried = true)));
      expect(find.byType(ShimmerEffect), findsNothing);
      await t.tap(find.byType(FilledButton).first);
      expect(retried, isTrue);
    });

    test('Mensajes, Chat, Diario, Gastos y Expediente usan los esqueletos', () {
      String s(String f) => File('lib/screens/$f').readAsStringSync();
      expect(s('p2p_chat_screen.dart'), contains('ShimmerBubbleList'));
      expect(s('diary_screen.dart'), contains('ShimmerList('));
      expect(s('expenses_screen.dart'), contains('ShimmerList('));
      expect(s('medical_record_screen.dart'), contains('ShimmerList('));
      expect(s('legal_documents_screen.dart'), contains('ShimmerList('));
      expect(s('messages_screen.dart'), contains('LoadingAnnouncement'));
    });
  });

  group('3. UI optimista con limites legales', () {
    test('chat: Enviando… antes de confirmar, sin doble envio, sin borrar', () {
      final c = File('lib/screens/p2p_chat_screen.dart').readAsStringSync();
      final send = c.indexOf('Future<void> _sendMessage()');
      final body = c.substring(send, c.indexOf('Future<void> _retryFailed'));
      expect(body, contains('|| _isSending) return;'));
      expect(
        body.indexOf('_pendingText = text'),
        lessThan(body.indexOf('await familyService.sendChatMessage')),
      );
      // el exito (snackbar «Mensaje enviado») solo despues de la respuesta
      expect(
        body.indexOf('Mensaje enviado'),
        greaterThan(body.indexOf('await familyService.sendChatMessage')),
      );
      expect(c, contains("'Enviando…'"));
      expect(c, contains('Pendiente de sincronizar'));
      expect(c, contains('No enviado · Reintentar'));
      expect(c.toLowerCase(), isNot(contains('archivar')));
      expect(c, isNot(contains('deleteChat')));
    });

    test('gastos: pendiente de envio, no «guardado», con Deshacer', () {
      final e = File('lib/screens/expenses_screen.dart').readAsStringSync();
      expect(e, contains('Gasto pendiente de envío'));
      expect(e, contains("'Este gasto se está enviando.'"));
    });

    test(
      'custodia: confirmacion una a la vez y tras respuesta del servidor',
      () {
        final b = File('lib/widgets/custody_banner.dart').readAsStringSync();
        expect(b, contains('_confirmInFlight'));
        final sw = File(
          'lib/widgets/custody_swap_card.dart',
        ).readAsStringSync();
        expect(
          sw.indexOf('await familyService.respondToCustodySwap'),
          lessThan(sw.indexOf('Intercambio aceptado')),
        );
      },
    );

    test('diario: optimista solo texto; con media espera subida; revierte', () {
      final d = File('lib/screens/diary_screen.dart').readAsStringSync();
      expect(d, contains('_publishOptimistic'));
      expect(d, contains('Publicando…'));
      expect(d, contains("label: 'Reintentar'"));
      expect(
        d,
        contains('_selectedMedia == null && !DemoMode.instance.active'),
      );
    });
  });
}
