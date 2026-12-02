import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../theme/illustration_colors.dart';

/// Set modular de avatares familiares vectoriales (estilo plano cálido).
enum FamilyAvatarVariant {
  adultA('assets/illustrations/avatars/adulto_a.svg'),
  adultB('assets/illustrations/avatars/adulto_b.svg'),
  childBoy('assets/illustrations/avatars/nino.svg'),
  childGirl('assets/illustrations/avatars/nina.svg');

  final String assetPath;
  const FamilyAvatarVariant(this.assetPath);

  static const Set<String> _girlHints = {
    'sofia',
    'sofía',
    'luna',
    'valentina',
    'camila',
    'valeria',
    'lucia',
    'lucía',
    'elena',
    'maria',
    'maría',
    'paula',
    'renata',
    'regina',
    'emma',
    'victoria',
  };

  /// Elige variante infantil de forma determinística según nombre/índice.
  static FamilyAvatarVariant forChild({
    required String name,
    int index = 0,
  }) {
    final clean = name.trim().toLowerCase().split(RegExp(r'\s+')).first;
    if (clean.isNotEmpty) {
      if (_girlHints.contains(clean) || clean.endsWith('a')) {
        return FamilyAvatarVariant.childGirl;
      }
      if (clean.endsWith('o')) {
        return FamilyAvatarVariant.childBoy;
      }
    }
    return index.isEven
        ? FamilyAvatarVariant.childBoy
        : FamilyAvatarVariant.childGirl;
  }

  /// Elige variante adulta determinística según semilla (id o nombre).
  static FamilyAvatarVariant forAdult({required String seed, int index = 0}) {
    final clean = seed.trim();
    if (clean.isEmpty) {
      return index.isEven
          ? FamilyAvatarVariant.adultA
          : FamilyAvatarVariant.adultB;
    }
    final hash = clean.codeUnits.fold<int>(0, (acc, c) => acc + c);
    return (hash + index).isEven
        ? FamilyAvatarVariant.adultA
        : FamilyAvatarVariant.adultB;
  }
}

/// Avatar circular de miembro familiar con respaldo vectorial modular.
class FamilyAvatar extends StatelessWidget {
  final FamilyAvatarVariant variant;
  final double radius;
  final String? photoUrl;
  final String? semanticLabel;

  const FamilyAvatar({
    super.key,
    required this.variant,
    this.radius = 20,
    this.photoUrl,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final size = radius * 2;
    final svgFallback = SvgPicture(
      SvgAssetLoader(
        variant.assetPath,
        colorMapper: isDark ? const DarkIllustrationMapper() : null,
      ),
      width: size,
      height: size,
      fit: BoxFit.cover,
      excludeFromSemantics: true,
    );

    final url = photoUrl?.trim();
    final content = ClipOval(
      child: SizedBox(
        width: size,
        height: size,
        child: (url != null && url.isNotEmpty)
            ? Image.network(
                url,
                width: size,
                height: size,
                fit: BoxFit.cover,
                excludeFromSemantics: true,
                errorBuilder: (_, _, _) => svgFallback,
              )
            : svgFallback,
      ),
    );

    if (semanticLabel != null && semanticLabel!.isNotEmpty) {
      return Semantics(
        label: semanticLabel,
        image: true,
        excludeSemantics: true,
        child: content,
      );
    }
    return ExcludeSemantics(child: content);
  }
}
