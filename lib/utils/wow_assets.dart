import 'package:flutter/material.dart';
import '../theme/wow_colors.dart';

/// Centraliza el acceso a los avatars de personaje WoW.
///
/// Convención de nombres de archivos en `assets/avatars/`:
///   `Clase-Raza-genero.gif`  (genero: `m` o `f`)
///   Ej: `Warrior-Human-m.gif`, `Mage-BloodElf-f.gif`
///
/// Si no existe el archivo se usa `assets/avatars/default.gif`.
class WowAssets {
  WowAssets._();

  static const _basePath = 'assets/avatars';
  static const fallback = '$_basePath/default.gif';

  static const _classNames = {
    1: 'Warrior',
    2: 'Paladin',
    3: 'Hunter',
    4: 'Rogue',
    5: 'Priest',
    6: 'Deathknight',
    7: 'Shaman',
    8: 'Mage',
    9: 'Warlock',
    11: 'Druid',
  };

  static const _raceNames = {
    1: 'human',
    2: 'orc',
    3: 'dwarf',
    4: 'nightelf',
    5: 'undead',
    6: 'tauren',
    7: 'gnome',
    8: 'troll',
    10: 'bloodelf',
    11: 'draenei',
  };

  /// Ruta del avatar. [gender] = 0 masculino, 1 femenino.
  /// Devuelve `null` si la clase o raza no son reconocidas.
  static String? avatar(int classId, int race, int gender) {
    final className = _classNames[classId];
    final raceName = _raceNames[race];
    if (className == null || raceName == null) return null;
    final g = gender == 0 ? 'm' : 'f';
    return '$_basePath/$className-$raceName-$g.gif';
  }
}

/// Widget que muestra el avatar de un personaje con fallback a `default.gif`
/// y, si éste tampoco existe, a un badge con la inicial del nombre.
class CharacterAvatar extends StatelessWidget {
  final int classId;
  final int race;
  final int gender;
  final double size;
  final String? fallbackName;

  const CharacterAvatar({
    super.key,
    required this.classId,
    required this.race,
    required this.gender,
    this.size = 48,
    this.fallbackName,
  });

  @override
  Widget build(BuildContext context) {
    final path = WowAssets.avatar(classId, race, gender);

    return _GifWithFallback(
      primary: path,
      fallback: WowAssets.fallback,
      size: size,
      fallbackName: fallbackName,
      classId: classId,
    );
  }
}

/// Intenta cargar [primary], si falla carga [fallback], si también falla
/// muestra un badge con la inicial del nombre.
class _GifWithFallback extends StatelessWidget {
  final String? primary;
  final String fallback;
  final double size;
  final String? fallbackName;
  final int classId;

  const _GifWithFallback({
    required this.primary,
    required this.fallback,
    required this.size,
    required this.fallbackName,
    required this.classId,
  });

  @override
  Widget build(BuildContext context) {
    final borderRadius = BorderRadius.circular(size * 0.2);

    Widget buildImage(String path, {bool isFinalFallback = false}) {
      return SizedBox(
        width: size,
        height: size,
        child: ClipRRect(
          borderRadius: borderRadius,
          child: Image.asset(
            path,
            width: size,
            height: size,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stack) {
              if (!isFinalFallback) {
                // Intenta con default.gif
                return buildImage(fallback, isFinalFallback: true);
              }
              // Último recurso: badge con inicial
              return _InitialBadge(
                size: size,
                name: fallbackName,
                classId: classId,
                borderRadius: borderRadius,
              );
            },
          ),
        ),
      );
    }

    if (primary == null) {
      return buildImage(fallback, isFinalFallback: false);
    }
    return buildImage(primary!);
  }
}

class _InitialBadge extends StatelessWidget {
  final double size;
  final String? name;
  final int classId;
  final BorderRadius borderRadius;

  const _InitialBadge({
    required this.size,
    required this.name,
    required this.classId,
    required this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    final initial = (name?.isNotEmpty == true) ? name![0].toUpperCase() : '?';
    final color = WowColors.classColor(classId);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: borderRadius,
        border: Border.all(color: color.withValues(alpha: 0.4)),
      ),
      child: Center(
        child: Text(
          initial,
          style: TextStyle(
            color: color,
            fontSize: size * 0.4,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}

// Mantén RaceAvatar como alias de compatibilidad por si se usa en otras partes.
@Deprecated('Usa CharacterAvatar en su lugar')
class RaceAvatar extends StatelessWidget {
  final int race;
  final int gender;
  final double size;
  final String? fallbackName;

  const RaceAvatar({
    super.key,
    required this.race,
    required this.gender,
    this.size = 48,
    this.fallbackName,
  });

  @override
  Widget build(BuildContext context) {
    return CharacterAvatar(
      classId: 1, // sin classId disponible, usa Warrior como default
      race: race,
      gender: gender,
      size: size,
      fallbackName: fallbackName,
    );
  }
}

/// Widget para el icono de clase con fallback a badge de color de clase.
class ClassIcon extends StatelessWidget {
  final int classId;
  final double size;

  const ClassIcon({super.key, required this.classId, this.size = 32});

  @override
  Widget build(BuildContext context) {
    final color = WowColors.classColor(classId);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Icon(Icons.shield, color: color, size: size * 0.6),
    );
  }
}
