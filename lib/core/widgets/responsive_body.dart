import 'package:flutter/material.dart';

/// Caps body content width on tablet/desktop so a phone-style layout
/// doesn't stretch awkwardly across a 1920px browser window.
///
/// On screens narrower than [maxWidth] this is a no-op — child renders
/// edge-to-edge. On wider screens the child is wrapped in a
/// width-constrained, centred column with whitespace on either side,
/// matching how most mobile-first web apps degrade gracefully on
/// desktop.
///
/// Apply this around screen bodies (after the Scaffold's AppBar /
/// BottomNavigationBar so those remain full-width).
class ResponsiveBody extends StatelessWidget {
  const ResponsiveBody({
    super.key,
    required this.child,
    this.maxWidth = 720,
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
