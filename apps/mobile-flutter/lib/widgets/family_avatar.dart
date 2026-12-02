import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../services/api_client.dart';
import '../theme/app_theme.dart';
import '../theme/illustration_colors.dart';

/// Set modular de avatares familiares vectoriales (estilo plano cálido).
enum FamilyAvatarVariant {
  adultA('assets/illustrations/avatars/adulto_a.svg'),
  adultB('assets/illustrations/avatars/adulto_b.svg'),
  adultNeutral('assets/illustrations/avatars/adulto_neutro.svg'),
  childBoy('assets/illustrations/avatars/nino.svg'),
  childGirl('assets/illustrations/avatars/nina.svg');

  final String assetPath;
  const FamilyAvatarVariant(this.assetPath);

  /// Convierte un identificador persistido (`avatar_id`) a su variante vectorial.
  static FamilyAvatarVariant? fromId(String? avatarId) {
    switch (avatarId?.trim()) {
      case 'adult_a':
        return FamilyAvatarVariant.adultA;
      case 'adult_b':
        return FamilyAvatarVariant.adultB;
      case 'adult_neutral':
        return FamilyAvatarVariant.adultNeutral;
      case 'child_boy':
        return FamilyAvatarVariant.childBoy;
      case 'child_girl':
        return FamilyAvatarVariant.childGirl;
      default:
        return null;
    }
  }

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
    'alina',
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

  /// Resuelve la variante adulta respetando `avatarId` explícito cuando existe.
  static FamilyAvatarVariant resolveAdult({
    String? avatarId,
    required String seed,
  }) {
    return fromId(avatarId) ?? forAdult(seed: seed);
  }
}

/// Extrae hasta 2 iniciales en mayúsculas para el modo de avatar `'initials'`.
String initialsFromDisplayName(String? displayName) {
  final parts = (displayName ?? '')
      .trim()
      .split(RegExp(r'\s+'))
      .where((p) => p.isNotEmpty)
      .toList();
  if (parts.isEmpty) return 'U';
  if (parts.length == 1) return parts.first[0].toUpperCase();
  return '${parts.first[0]}${parts[1][0]}'.toUpperCase();
}

/// Avatar circular de miembro familiar con respaldo vectorial modular.
class FamilyAvatar extends StatelessWidget {
  final FamilyAvatarVariant variant;
  final double radius;
  final String? photoUrl;
  final String? avatarId;
  final String? displayName;
  final String? semanticLabel;

  const FamilyAvatar({
    super.key,
    required this.variant,
    this.radius = 20,
    this.photoUrl,
    this.avatarId,
    this.displayName,
    this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final palette = AppTheme.of(context);
    final size = radius * 2;
    final resolvedVariant = FamilyAvatarVariant.fromId(avatarId) ?? variant;

    Widget fallbackWidget;
    if (avatarId == 'initials') {
      final initials = initialsFromDisplayName(displayName);
      fallbackWidget = Container(
        width: size,
        height: size,
        color: palette.primarySoft,
        alignment: Alignment.center,
        child: Text(
          initials,
          style: AppTypography.display(
            fontSize: (radius * 0.85).clamp(12.0, 28.0),
            fontWeight: FontWeight.w700,
            color: palette.primary,
          ),
        ),
      );
    } else {
      fallbackWidget = SvgPicture(
        SvgAssetLoader(
          resolvedVariant.assetPath,
          colorMapper: isDark ? const DarkIllustrationMapper() : null,
        ),
        width: size,
        height: size,
        fit: BoxFit.cover,
        excludeFromSemantics: true,
      );
    }

    final url = ApiClient.resolveUrl(photoUrl);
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
                errorBuilder: (_, _, _) => fallbackWidget,
              )
            : fallbackWidget,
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
