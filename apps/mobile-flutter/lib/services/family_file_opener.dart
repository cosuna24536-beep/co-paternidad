import 'family_file_opener_stub.dart'
    if (dart.library.io) 'family_file_opener_io.dart';

class FamilyFileOpenResult {
  final bool success;
  final String? errorMessage;

  const FamilyFileOpenResult({required this.success, this.errorMessage});
}

Future<FamilyFileOpenResult> openFamilyFileSecurely({
  required String familyId,
  required String fileId,
  required String filename,
}) {
  return openFamilyFileSecurelyImpl(
    familyId: familyId,
    fileId: fileId,
    filename: filename,
  );
}
