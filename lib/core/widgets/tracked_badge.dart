import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

/// Small editorial badge — uppercase + tracked label inside a hairline
/// pill. Sits above section headlines like "▸ AGRICULTURE / FAIR PRICE"
/// to give the page a magazine-feature feel rather than a generic
/// SaaS-dashboard one.
///
/// Pass an optional [icon] (rendered as a small leading glyph) and a
/// [tint] color — the badge mixes the tint with white at low opacity
/// so multiple badges in different colors still feel related.
class TrackedBadge extends StatelessWidget {
  const TrackedBadge({
    super.key,
    required this.label,
    this.icon,
    this.tint = AppColors.accent,
  });

  final String label;
  final IconData? icon;
  final Color tint;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: tint.withValues(alpha: 0.32), width: 1),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: tint),
            const SizedBox(width: 6),
          ],
          Text(
            label.toUpperCase(),
            style: AppType.eyebrow(size: 10.5, color: tint),
          ),
        ],
      ),
    );
  }
}
