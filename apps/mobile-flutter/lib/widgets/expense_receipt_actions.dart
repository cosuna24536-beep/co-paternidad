import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import '../utils/money.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import '../models/expense_logic.dart';
import '../services/family_service.dart';
import '../theme/app_theme.dart';
import 'app_custom_icon.dart';

Future<({String name, Uint8List bytes})?> _pickReceipt(String source) async {
  if (source == 'file') {
    final result = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'jpg', 'jpeg', 'png'],
    );
    if (result == null) return null;
    final f = result;
    return (name: f.name, bytes: await f.readAsBytes());
  }
  final picked = await ImagePicker().pickImage(
    source: source == 'camera' ? ImageSource.camera : ImageSource.gallery,
    imageQuality: 85,
    maxWidth: 1920,
    maxHeight: 1920,
  );
  if (picked == null) return null;
  return (name: picked.name, bytes: await picked.readAsBytes());
}

Widget _sheetTile(
  BuildContext context,
  IconData icon,
  String label,
  VoidCallback onTap,
) {
  return ListTile(
    minTileHeight: 56,
    leading: Icon(icon),
    title: Text(label),
    onTap: onTap,
  );
}

/// Elige uno de los gastos propios que aun no tienen comprobante.
Future<Map<String, dynamic>?> pickExpenseWithoutReceipt(
  BuildContext context,
  List<dynamic> expenses,
  String? myUserId,
) async {
  final candidates = expenses
      .whereType<Map>()
      .where(
        (e) =>
            !expenseHasReceipt(e) &&
            (e['paidByUserId'] ?? e['paid_by_user_id']) == myUserId,
      )
      .toList();
  if (candidates.isEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Todos tus gastos ya tienen comprobante. Para uno nuevo usa Agregar gasto.',
        ),
      ),
    );
    return null;
  }
  return showModalBottomSheet<Map<String, dynamic>>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.s16),
            child: Text(
              '¿A qué gasto le subes el comprobante?',
              style: AppTypography.sans(
                fontSize: AppTypography.body16,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          for (final e in candidates)
            ListTile(
              minTileHeight: 56,
              leading: AppCustomIcon(
                AppCustomIconId.comprobante,
                size: 22,
                color: Theme.of(ctx).colorScheme.primary,
              ),
              title: Text((e['description'] ?? 'Gasto').toString()),
              subtitle: Text(fmtMoney(expenseAmount(e), 2)),
              onTap: () => Navigator.pop(ctx, Map<String, dynamic>.from(e)),
            ),
        ],
      ),
    ),
  );
}

/// Sube un archivo y lo adjunta a un gasto ya registrado. true si quedo adjunto.
Future<bool> attachReceiptToExpense(
  BuildContext context,
  Map<dynamic, dynamic> expense,
) async {
  final expenseId = expense['id']?.toString();
  if (expenseId == null) return false;
  final source = await showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    builder: (ctx) => SafeArea(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _sheetTile(
            ctx,
            PhosphorIconsRegular.camera,
            'Cámara',
            () => Navigator.pop(ctx, 'camera'),
          ),
          _sheetTile(
            ctx,
            PhosphorIconsRegular.images,
            'Galería',
            () => Navigator.pop(ctx, 'gallery'),
          ),
          _sheetTile(
            ctx,
            PhosphorIconsRegular.filePdf,
            'Archivo (PDF o imagen)',
            () => Navigator.pop(ctx, 'file'),
          ),
        ],
      ),
    ),
  );
  if (source == null || !context.mounted) return false;
  final messenger = ScaffoldMessenger.of(context);
  final picked = await _pickReceipt(source);
  if (picked == null) return false;
  messenger.showSnackBar(
    const SnackBar(content: Text('Subiendo comprobante...')),
  );
  final fileId = await familyService.uploadFamilyFile(
    'receipts',
    picked.bytes,
    picked.name,
  );
  final ok =
      fileId != null &&
      await familyService.attachExpenseEvidence(expenseId, fileId);
  messenger.clearSnackBars();
  messenger.showSnackBar(
    SnackBar(
      content: Text(
        ok
            ? 'Comprobante adjuntado al gasto.'
            : 'No se pudo adjuntar el comprobante. Intenta de nuevo.',
      ),
    ),
  );
  if (ok) HapticFeedback.mediumImpact();
  return ok;
}

/// Pide al otro padre/madre el comprobante, por el chat familiar.
Future<bool> requestReceiptFromOtherParent(
  BuildContext context,
  Map<dynamic, dynamic> expense,
) async {
  final desc = (expense['description'] ?? 'gasto').toString();
  final amount = expenseAmount(expense).toStringAsFixed(2);
  final messenger = ScaffoldMessenger.of(context);
  final id = expense['id']?.toString();
  if (id != null && await familyService.requestExpenseReceipt(id)) {
    messenger.showSnackBar(
      const SnackBar(content: Text('Solicitud enviada. Le llegó una notificación.')),
    );
    return true;
  }
  final ok = await familyService.sendChatMessage(
    'Hola, ¿puedes subir el comprobante del gasto "$desc" (\$$amount)? Gracias.',
  );
  messenger.showSnackBar(
    SnackBar(
      content: Text(
        ok
            ? 'Solicitud enviada por el chat.'
            : 'No se pudo enviar la solicitud. Intenta de nuevo.',
      ),
    ),
  );
  return ok;
}
