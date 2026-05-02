import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import 'app_drawer.dart';
import 'responsive_body.dart';

/// Simple scaffold preset: dark-green AppBar with back arrow, cream
/// background, body in ListView padded. Used by most non-tab screens.
///
/// Comes with the shared [AppDrawer] by default — pass `drawer: null` on
/// screens where a drawer would be wrong (e.g. modal flows).
class AppScaffold extends StatelessWidget {
  const AppScaffold({
    super.key,
    required this.title,
    required this.child,
    this.actions,
    this.bottom,
    this.leading,
    this.padding = const EdgeInsets.fromLTRB(16, 16, 16, 24),
    this.scrollable = true,
    this.drawer = const AppDrawer(),
  });

  final String title;
  final Widget child;
  final List<Widget>? actions;
  final Widget? bottom;
  final Widget? leading;
  final EdgeInsetsGeometry padding;
  final bool scrollable;
  final Widget? drawer;

  @override
  Widget build(BuildContext context) {
    final body = Padding(padding: padding, child: child);
    final scrollableBody =
        scrollable ? SingleChildScrollView(child: body) : body;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(title),
        leading: leading,
        actions: actions,
      ),
      drawer: drawer,
      // Wrap in ResponsiveBody so the form/list content sits in a
      // centred 720-px column on desktop browsers instead of
      // stretching across the full window. AppBar / drawer / bottom
      // nav stay full-width.
      body: ResponsiveBody(child: scrollableBody),
      bottomNavigationBar: bottom,
    );
  }
}
