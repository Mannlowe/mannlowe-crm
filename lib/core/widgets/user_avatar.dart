import 'package:flutter/material.dart';

import '../../app/theme/app_colors.dart';
import '../extensions/formatters.dart';

/// Initials on a calm blue-family tint (deterministic per user).
class UserAvatar extends StatelessWidget {
  const UserAvatar({super.key, required this.name, this.seed, this.size = 40, this.ring = false});

  final String name;
  final int? seed;
  final double size;
  final bool ring;

  static const _palette = [
    (Color(0xFF2457D6), Color(0xFFEAF0FE)),
    (Color(0xFF183B98), Color(0xFFE4EAFB)),
    (Color(0xFF159B72), Color(0xFFE3F5EF)),
    (Color(0xFF7A4FD1), Color(0xFFEFE9FB)),
    (Color(0xFFB77A12), Color(0xFFFCF1DE)),
    (Color(0xFFC2415D), Color(0xFFFBE7EA)),
  ];

  @override
  Widget build(BuildContext context) {
    final (fg, bg) = _palette[((seed ?? name.hashCode).abs()) % _palette.length];
    return Semantics(
      label: name,
      child: ExcludeSemantics(
        child: Container(
          width: size,
          height: size,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: bg,
            shape: BoxShape.circle,
            border: ring ? Border.all(color: Colors.white, width: 2) : null,
          ),
          child: Text(
            name.initials,
            style: TextStyle(color: fg, fontWeight: FontWeight.w700, fontSize: size * 0.36, fontFamily: 'Inter'),
          ),
        ),
      ),
    );
  }
}

/// Overlapping avatars ("people on this chat").
class AvatarStack extends StatelessWidget {
  const AvatarStack({super.key, required this.names, this.size = 28, this.max = 4});

  final List<String> names;
  final double size;
  final int max;

  @override
  Widget build(BuildContext context) {
    final shown = names.take(max).toList();
    final extra = names.length - shown.length;
    return SizedBox(
      height: size,
      width: size + (shown.length - 1 + (extra > 0 ? 1 : 0)) * size * 0.7,
      child: Stack(
        children: [
          for (var i = 0; i < shown.length; i++)
            Positioned(left: i * size * 0.7, child: UserAvatar(name: shown[i], size: size, ring: true)),
          if (extra > 0)
            Positioned(
              left: shown.length * size * 0.7,
              child: Container(
                width: size,
                height: size,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: AppColors.neutralSoft, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 2)),
                child: Text('+$extra', style: TextStyle(fontSize: size * 0.34, fontWeight: FontWeight.w700, color: AppColors.textSecondary)),
              ),
            ),
        ],
      ),
    );
  }
}
