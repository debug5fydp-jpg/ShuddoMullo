import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Rounded square icon chip shown on crop cards (mockups use a pale green
/// tinted square with a leaf/grain icon). Picks colour + icon from crop name.
class CropIconChip extends StatelessWidget {
  const CropIconChip({super.key, required this.cropName, this.size = 48});

  final String cropName;
  final double size;

  @override
  Widget build(BuildContext context) {
    final (icon, bg, fg) = _styleFor(cropName);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
      ),
      alignment: Alignment.center,
      child: Icon(icon, color: fg, size: size * 0.55),
    );
  }

  // Visual keying per crop — rice/paddy green, potato orange carrot, tomato
  // pink pepper, chilli yellow, leafy greens green leaf.
  static (IconData, Color, Color) _styleFor(String name) {
    final n = name.toLowerCase();
    if (n.contains('ধান') || n.contains('rice') || n.contains('paddy')) {
      return (Icons.grass, AppColors.accentBg, AppColors.accentLight);
    }
    if (n.contains('আলু') || n.contains('potato') ||
        n.contains('carrot') || n.contains('গাজর')) {
      return (Icons.eco, const Color(0xFFFFE3C7), AppColors.statOrange);
    }
    if (n.contains('টমেটো') || n.contains('tomato') ||
        n.contains('মরিচ') || n.contains('pepper')) {
      return (Icons.local_fire_department,
          const Color(0xFFFCDDD7), AppColors.error);
    }
    if (n.contains('কাঁচা') || n.contains('chilli')) {
      return (Icons.local_fire_department,
          const Color(0xFFFFF5D8), AppColors.warning);
    }
    return (Icons.eco, AppColors.accentBg, AppColors.accentLight);
  }
}
