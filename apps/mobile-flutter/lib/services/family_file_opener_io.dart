import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';

import 'api_client.dart';
import 'family_file_opener.dart';

Future<FamilyFileOpenResult> openFamilyFileSecurelyImpl({
  required String familyId,
  required String fileId,
  required String filename,
}) async {
  try {
    final token = await ApiClient.getToken();
    if (token == null || token.isEmpty) {
      return const FamilyFileOpenResult(
        success: false,
        errorMessage: 'Tu sesión ya no es válida. Inicia sesión otra vez.',
      );
    }

    final uri = Uri.parse(
      '${ApiClient.baseUrl}/families/$familyId/files/$fileId/download',
    );
    final response = await http.get(
      uri,
      headers: {'Authorization': 'Bearer $token'},
    );

    if (response.statusCode < 200 || response.statusCode >= 300) {
      return FamilyFileOpenResult(
        success: false,
        errorMessage:
            'No se pudo descargar el comprobante (${response.statusCode}).',
      );
    }

    final tempDir = await getTemporaryDirectory();
    final safeName = filename.trim().isEmpty ? '$fileId.bin' : filename;
    final file = File('${tempDir.path}${Platform.pathSeparator}$safeName');
    await file.writeAsBytes(response.bodyBytes, flush: true);

    final result = await OpenFilex.open(file.path);
    if (result.type != ResultType.done) {
      return FamilyFileOpenResult(
        success: false,
        errorMessage: result.message.isEmpty
            ? 'No se pudo abrir el comprobante descargado.'
            : result.message,
      );
    }

    return const FamilyFileOpenResult(success: true);
  } catch (_) {
    return const FamilyFileOpenResult(
      success: false,
      errorMessage: 'No se pudo descargar o abrir el comprobante.',
    );
  }
}
