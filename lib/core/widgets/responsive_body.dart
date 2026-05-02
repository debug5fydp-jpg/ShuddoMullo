import 'package:flutter/material.dart';

/// Caps body content width on truly enormous monitors so a phone-style
/// layout doesn't stretch into illegible 2560px text columns. The
/// default cap is set to 1400 — comfortably wider than any normal
/// laptop, so the website feels full-width on most desktops.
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
  });

  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    if (width <= maxWidth) return child;
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: child,
      ),
    );
  }
}
