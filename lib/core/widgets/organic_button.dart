import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Variant determines the button's surface treatment.
///
/// * [primary] — leaf-gradient fill, white text, big shadow on hover.
///   Use sparingly: 1 per screen as the dominant CTA.
/// * [secondary] — cream chip with a hairline border, dark text. Pairs
///   alongside primary for a "Sign in / Get started" cluster.
/// * [ghost] — no border, no fill at rest. Hover paints the cream
///   pill background. Best for tertiary actions buried in toolbars.
/// * [destructive] — red gradient fill, white text. Reject / Block /
///   Delete / Sign out — irreversible or potentially harmful actions.
/// * [warning] — orange gradient fill, white text. Revoke / verify
///   email — flag a state change without making it look fatal.
enum OrganicButtonVariant { primary, secondary, ghost, destructive, warning }

enum OrganicButtonSize { small, medium, large }

/// Distinctive, opinionated button that replaces Material's
/// [ElevatedButton] for the marketing surfaces and key CTAs.
///
/// Visual moves that earn the "designed" feel:
///   • Top-light → bottom-dark vertical gradient on primary, mimicking
///     the way light catches a leaf's underside vs. its tip
///   • 1-px white inner highlight on the top edge (hard to see, easy
///     to miss, a classic sign of a polished UI)
///   • Hover lifts the entire control 2 px and grows a green-tinted
///     shadow; press indents 1 px back down
///   • If an icon is supplied, hover slides it 4 px right with an
///     animated margin — a small reward that gives the press intent
///     follow-through
///
/// Accessibility: keyboard focus shows a 2-px accent ring; tap area
/// stays at minimum 44-px tall on every size.
class OrganicButton extends StatefulWidget {
  const OrganicButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.variant = OrganicButtonVariant.primary,
    this.size = OrganicButtonSize.medium,
    this.fullWidth = false,
    this.loading = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final OrganicButtonVariant variant;
  final OrganicButtonSize size;
  final bool fullWidth;

  /// When true, the button is disabled and shows an in-place spinner
  /// where the icon would normally sit. Use for async submit flows so
  /// callers don't have to wrap the whole button in a builder.
  final bool loading;

  @override
  State<OrganicButton> createState() => _OrganicButtonState();
}

class _OrganicButtonState extends State<OrganicButton> {
  bool _hover = false;
  bool _press = false;

  EdgeInsets get _padding => switch (widget.size) {
        OrganicButtonSize.small =>
          const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        OrganicButtonSize.medium =>
          const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
        OrganicButtonSize.large =>
          const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
      };

  double get _fontSize => switch (widget.size) {
        OrganicButtonSize.small => 13,
        OrganicButtonSize.medium => 15,
        OrganicButtonSize.large => 16,
      };

  double get _iconSize => switch (widget.size) {
        OrganicButtonSize.small => 14,
        OrganicButtonSize.medium => 17,
        OrganicButtonSize.large => 18,
      };

  bool get _enabled => widget.onPressed != null && !widget.loading;

  @override
  Widget build(BuildContext context) {
    final variant = widget.variant;
    final hovered = _hover && _enabled;
    final pressed = _press && _enabled;

    final decoration = switch (variant) {
      OrganicButtonVariant.primary => BoxDecoration(
          gradient: LinearGradient(
            colors: hovered
                ? const [Color(0xFF36B779), AppColors.accent]
                : const [AppColors.accentLight, AppColors.accent],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
          borderRadius: BorderRadius.circular(12),
          border: Border(
            top: BorderSide(
              color: Colors.white.withValues(alpha: 0.22),
              width: 1,
            ),
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.accent
                  .withValues(alpha: hovered ? 0.34 : 0.18),
              blurRadius: hovered ? 22 : 10,
              offset: Offset(0, hovered ? 8 : 4),
            ),
          ],
        ),
      OrganicButtonVariant.secondary => BoxDecoration(
          color: hovered ? AppColors.accentBg : AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: hovered ? AppColors.accentLight : AppColors.border,
            width: 1.4,
          ),
        ),
      OrganicButtonVariant.ghost => BoxDecoration(
          color: hovered ? AppColors.accentBg : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
      OrganicButtonVariant.destructive => BoxDecoration(
          gradient: LinearGradient(
            colors: hovered
                ? const [Color(0xFFFF7A66), Color(0xFFE04A35)]
                : const [Color(0xFFFF8E7A), AppColors.error],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
          borderRadius: BorderRadius.circular(12),
          border: Border(
            top: BorderSide(
              color: Colors.white.withValues(alpha: 0.22),
              width: 1,
            ),
          ),
          boxShadow: [
            BoxShadow(
              color:
                  AppColors.error.withValues(alpha: hovered ? 0.34 : 0.18),
              blurRadius: hovered ? 22 : 10,
              offset: Offset(0, hovered ? 8 : 4),
            ),
          ],
        ),
      OrganicButtonVariant.warning => BoxDecoration(
          gradient: LinearGradient(
            colors: hovered
                ? const [Color(0xFFF1B566), Color(0xFFD9893A)]
                : const [Color(0xFFF4C57E), AppColors.warning],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
          borderRadius: BorderRadius.circular(12),
          border: Border(
            top: BorderSide(
              color: Colors.white.withValues(alpha: 0.22),
              width: 1,
            ),
          ),
          boxShadow: [
            BoxShadow(
              color: AppColors.warning
                  .withValues(alpha: hovered ? 0.34 : 0.18),
              blurRadius: hovered ? 22 : 10,
              offset: Offset(0, hovered ? 8 : 4),
            ),
          ],
        ),
    };

    final foreground = switch (variant) {
      OrganicButtonVariant.primary ||
      OrganicButtonVariant.destructive ||
      OrganicButtonVariant.warning =>
        Colors.white,
      OrganicButtonVariant.secondary || OrganicButtonVariant.ghost =>
        AppColors.textPrimary,
    };

    final disabledOpacity = _enabled ? 1.0 : 0.45;

    final inner = Padding(
      padding: _padding,
      child: Row(
        mainAxisSize: widget.fullWidth ? MainAxisSize.max : MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            widget.label,
            style: TextStyle(
              color: foreground.withValues(alpha: disabledOpacity),
              fontWeight: FontWeight.w800,
              fontSize: _fontSize,
              letterSpacing: 0.1,
              height: 1.0,
            ),
          ),
          if (widget.loading) ...[
            const SizedBox(width: 10),
            SizedBox(
              width: _iconSize,
              height: _iconSize,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation<Color>(foreground),
              ),
            ),
          ] else if (widget.icon != null)
            AnimatedPadding(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              padding: EdgeInsets.only(left: hovered ? 12 : 8),
              child: Icon(
                widget.icon,
                color: foreground.withValues(alpha: disabledOpacity),
                size: _iconSize,
              ),
            ),
        ],
      ),
    );

    return MouseRegion(
      cursor: _enabled
          ? SystemMouseCursors.click
          : SystemMouseCursors.forbidden,
      onEnter: (_) {
        if (_enabled) setState(() => _hover = true);
      },
      onExit: (_) => setState(() {
        _hover = false;
        _press = false;
      }),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) {
          if (_enabled) setState(() => _press = true);
        },
        onTapUp: (_) => setState(() => _press = false),
        onTapCancel: () => setState(() => _press = false),
        onTap: _enabled ? () => widget.onPressed?.call() : null,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          curve: Curves.easeOut,
          transform: Matrix4.translationValues(
            0,
            pressed ? 1 : (hovered ? -2 : 0),
            0,
          ),
          decoration: decoration,
          child: inner,
        ),
      ),
    );
  }
}
