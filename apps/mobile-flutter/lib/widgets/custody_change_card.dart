import 'package:flutter/material.dart';

import '../models/custody_change.dart';
import 'app_notice.dart';

/// Tarjeta persistente de cambio de custodia confirmado. UNA accion:
/// "Entendido" (reconocimiento local; ver [CustodyChange]). Persiste hasta
/// que se toca.
class CustodyChangeCard extends StatelessWidget {
  final CustodyChange change;
  final VoidCallback onAcknowledge;

  const CustodyChangeCard({
    super.key,
    required this.change,
    required this.onAcknowledge,
  });

  @override
  Widget build(BuildContext context) {
    return PersistentNotice(
      icon: kCustodyChangeIcon,
      title: change.title,
      message: change.message,
      actionLabel: 'Entendido',
      onAction: onAcknowledge,
    );
  }
}
