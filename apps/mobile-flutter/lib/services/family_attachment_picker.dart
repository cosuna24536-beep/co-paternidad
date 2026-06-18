import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';

class FamilyAttachment {
  final Uint8List bytes;
  final String filename;
  final String contentType;

  const FamilyAttachment({
    required this.bytes,
    required this.filename,
    required this.contentType,
  });
}

Future<FamilyAttachment?> pickFamilyAttachment() async {
  final result = await FilePicker.pickFiles(
    type: FileType.custom,
    allowMultiple: false,
    withData: true,
    allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png', 'webp'],
  );

  if (result == null) return null;
  final file = result.files.single;

  Uint8List? bytes = file.bytes;
  if (bytes == null && file.path != null) {
    bytes = await XFile(file.path!).readAsBytes();
  }
  if (bytes == null) return null;

  return FamilyAttachment(
    bytes: bytes,
    filename: file.name,
    contentType: _resolveContentType(file.name),
  );
}

String _resolveContentType(String filename) {
  final name = filename.toLowerCase();
  if (name.endsWith('.pdf')) return 'application/pdf';
  if (name.endsWith('.png')) return 'image/png';
  if (name.endsWith('.webp')) return 'image/webp';
  return 'image/jpeg';
}
