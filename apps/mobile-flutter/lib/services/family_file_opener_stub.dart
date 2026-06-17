import 'family_file_opener.dart';

Future<FamilyFileOpenResult> openFamilyFileSecurelyImpl({
  required String familyId,
  required String fileId,
  required String filename,
}) async {
  return const FamilyFileOpenResult(
    success: false,
    errorMessage:
        'La descarga segura de comprobantes no está disponible en esta plataforma.',
  );
}
