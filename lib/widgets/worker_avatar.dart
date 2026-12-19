import 'dart:io';
import 'package:material_ui/material_ui.dart';
import '../core/constants/app_colors.dart';

class WorkerAvatar extends StatelessWidget {
  final String name;
  final String? photoPath;
  final double radius;
  final Color? backgroundColor;

  const WorkerAvatar({
    super.key,
    required this.name,
    this.photoPath,
    this.radius = 22,
    this.backgroundColor,
  });

  String get _initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  Color get _avatarColor {
    if (backgroundColor != null) return backgroundColor!;
    final palette = [
      AppColors.primaryNavy,
      AppColors.secondaryNavy,
      const Color(0xFF0F766E),
      const Color(0xFFB45309),
      const Color(0xFF4338CA),
      const Color(0xFF9F1239),
      const Color(0xFF1D4ED8),
    ];
    final hash = name.codeUnits.fold<int>(0, (acc, c) => acc + c);
    return palette[hash % palette.length];
  }

  @override
  Widget build(BuildContext context) {
    final hasFile =
        photoPath != null && photoPath!.isNotEmpty && File(photoPath!).existsSync();

    if (hasFile) {
      return CircleAvatar(
        radius: radius,
        backgroundImage: FileImage(File(photoPath!)),
        backgroundColor: _avatarColor,
      );
    }

    return CircleAvatar(
      radius: radius,
      backgroundColor: _avatarColor,
      child: Text(
        _initials,
        style: TextStyle(
          color: AppColors.white,
          fontWeight: FontWeight.w700,
          fontSize: radius * 0.72,
        ),
      ),
    );
  }
}
