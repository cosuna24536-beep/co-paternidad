import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// En modo oscuro atenua los rellenos claros de unDraw y aclara los muy
/// oscuros para que la escena no deslumbre ni se pierda sobre la superficie.
/// El azul de marca no se toca.
class DarkIllustrationMapper extends ColorMapper {
  const DarkIllustrationMapper();

  static const Map<int, Color> _swap = {
    0xFFFFFFFF: Color(0xFFE5E7EB),
    0xFFF2F2F2: Color(0xFF2F3441),
    0xFFF1F1F1: Color(0xFF2F3441),
    0xFFF0F0F0: Color(0xFF2F3441),
    0xFFE6E6E6: Color(0xFF3B4150),
    0xFFE5E5E5: Color(0xFF3B4150),
    0xFFEFF6FF: Color(0xFF192C4D),
    0xFFDBEAFE: Color(0xFF1E3A5F),
    0xFFD1FAE5: Color(0xFF16382E),
    0xFFFEF3C7: Color(0xFF3A2B12),
    0xFFFFF0EB: Color(0xFF3E1F1A),
    0xFF090814: Color(0xFF64708A),
    0xFF2F2E41: Color(0xFF64708A),
    0xFF3F3D56: Color(0xFF7A859E),
  };

  @override
  Color substitute(
    String? id,
    String elementName,
    String attributeName,
    Color color,
  ) => _swap[color.toARGB32()] ?? color;
}
