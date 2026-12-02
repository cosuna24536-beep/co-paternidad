import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// Identificadores de los 7 iconos vectoriales propios de CoParenting MX.
enum AppCustomIconId {
  custodia('assets/icons/custodia.svg'),
  intercambio('assets/icons/intercambio.svg'),
  liquidacion('assets/icons/liquidacion.svg'),
  comprobante('assets/icons/comprobante.svg'),
  hitoMedico('assets/icons/hito_medico.svg'),
  hitoCrecimiento('assets/icons/hito_crecimiento.svg'),
  tonoMensaje('assets/icons/tono_mensaje.svg');

  final String assetPath;
  const AppCustomIconId(this.assetPath);
}

/// Icono SVG propio consistente en trazo y peso con Phosphor Regular.
class AppCustomIcon extends StatelessWidget {
  final AppCustomIconId icon;
  final double size;
  final Color? color;
  final String? semanticLabel;

  const AppCustomIcon(
    this.icon, {
    super.key,
    this.size = 24,
    this.color,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveColor =
        color ?? IconTheme.of(context).color ?? Theme.of(context).colorScheme.onSurface;
    final picture = SvgPicture.asset(
      icon.assetPath,
      width: size,
      height: size,
      colorFilter: ColorFilter.mode(effectiveColor, BlendMode.srcIn),
      excludeFromSemantics: true,
    );
    if (semanticLabel != null && semanticLabel!.isNotEmpty) {
      return Semantics(
        label: semanticLabel,
        image: true,
        excludeSemantics: true,
        child: picture,
      );
    }
    return ExcludeSemantics(child: picture);
  }
}
