import 'package:flutter/material.dart';

/// Caps body content width on truly enormous monitors so a phone-style
/// layout doesn't stretch into illegible 2560px text columns, and adds
/// horizontal breathing room from the browser-window edges so the
/// website doesn't feel pinned to the left/right walls.
///
/// On phones (<[breakpoint]) this is a no-op — child renders edge-to-
/// edge with whatever padding the screen itself supplies. On desktop
/// the child is wrapped in a centred max-[maxWidth] column with
/// horizontal padding on each side that scales with width.
///
/// Pass a tighter [maxWidth] (e.g. 480 for auth forms) on screens that
/// genuinely should sit in a narrow centred column.
///
/// Apply this around screen bodies (after the Scaffold's AppBar /
/// BottomNavigationBar so those remain full-width).
class ResponsiveBody extends StatelessWidget {
  const ResponsiveBody({
    super.key,
    required this.child,
    this.maxWidth = 1400,
    this.breakpoint = 720,
  });

  final Widget child;
  final double maxWidth;
  final double breakpoint;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width < breakpoint) return child;
    // Generous horizontal padding so content sits well inside the
    // viewport — like a typical SaaS dashboard. Scales up with width
    // so the wider the monitor, the bigger the side gutter.
    final pad = width >= 1600
        ? 240.0
        : width >= 1200
            ? 160.0
            : width >= 900
                ? 120.0
                : 80.0;
    return Padding(
      padding: EdgeInsets.symmetric(horizontal: pad),
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: child,
        ),
      ),
    );
  }
}
