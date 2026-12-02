import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/api_client.dart';
import '../theme/app_theme.dart';

bool isImageReceipt(String? name) {
  final n = (name ?? '').toLowerCase();
  return n.endsWith('.jpg') ||
      n.endsWith('.jpeg') ||
      n.endsWith('.png') ||
      n.endsWith('.webp');
}

/// La lista de gastos no trae el nombre del archivo (solo el reporte): si no
/// se conoce, se intenta como imagen y errorBuilder oculta lo que no lo sea.
bool mayBeImageReceipt(String? name) {
  final n = (name ?? '').toLowerCase();
  return isImageReceipt(n) || !(n.endsWith('.pdf') || n.endsWith('.mp4'));
}

/// Miniatura inline del comprobante (solo imagenes) con Hero hacia un visor
/// a pantalla completa. Los PDF siguen abriendose con el visor externo.
const kReceiptThumbnailLabel = 'Comprobante del gasto. Toca para ampliar';

class ReceiptHero extends StatelessWidget {
  final String familyId;
  final String fileId;
  final String? tokenOverride;

  const ReceiptHero({
    super.key,
    required this.familyId,
    required this.fileId,
    this.tokenOverride,
  });

  @override
  Widget build(BuildContext context) {
    final url =
        '${ApiClient.baseUrl}/families/$familyId/files/$fileId/download';
    final tag = 'receipt-$fileId';
    return FutureBuilder<String?>(
      future: tokenOverride != null
          ? Future<String?>.value(tokenOverride)
          : ApiClient.getToken(),
      initialData: tokenOverride,
      builder: (context, snap) {
        final token = snap.data;
        if (token == null || token.isEmpty) return const SizedBox.shrink();
        final headers = {'Authorization': 'Bearer $token'};
        return Padding(
          padding: const EdgeInsets.only(bottom: AppSpacing.s8),
          child: Center(
            child: Semantics(
              button: true,
              image: true,
              excludeSemantics: true,
              label: kReceiptThumbnailLabel,
              child: GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                Navigator.of(context).push(
                  PageRouteBuilder<void>(
                    opaque: false,
                    barrierColor: Colors.black87,
                    pageBuilder: (_, _, _) => Scaffold(
                      backgroundColor: Colors.transparent,
                      appBar: AppBar(
                        backgroundColor: Colors.transparent,
                        foregroundColor: Colors.white,
                        systemOverlayStyle: AppTheme.systemOverlayStyle(true),
                      ),
                      body: Center(
                        child: Hero(
                          tag: tag,
                          child: InteractiveViewer(
                            child: Image.network(
                              url,
                              headers: headers,
                              semanticLabel: 'Comprobante del gasto ampliado',
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              },
              child: ClipRRect(
                borderRadius: AppRadius.br12,
                child: Hero(
                  tag: tag,
                  child: Image.network(
                    url,
                    headers: headers,
                    // Ancho fijo: dentro de AlertDialog (IntrinsicWidth) un ancho
                    // infinito rompe el layout y deja el dialogo en blanco.
                    width: 240,
                    height: 160,
                    fit: BoxFit.cover,
                    excludeFromSemantics: true,
                    errorBuilder: (_, _, _) => const SizedBox.shrink(),
                  ),
                ),
              ),
            ),
            ),
          ),
        );
      },
    );
  }
}
