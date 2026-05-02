import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../theme/app_colors.dart';
import '../theme/app_typography.dart';
import 'app_drawer.dart';
import 'responsive_body.dart';
import 'web_header.dart';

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
    final webHeader = isWebHeaderActive(context);

    // On web wide screens the global WebHeader already provides the
    // top chrome — drop the dark-green AppBar and insert a slim
    // breadcrumb-style page heading inside the body so users still
    // see the page title + a back link.
    //
    // When `scrollable: false`, the caller's child (often a ListView /
    // CustomScrollView) needs an Expanded slot inside the Column,
    // otherwise the unbounded sliver fails to lay out and the page
    // renders zero-size — which is what was happening on the
    // notification inbox after the web header was introduced.
    Widget scrollableBody;
    if (webHeader) {
      final header = _WebPageHeader(title: title, actions: actions);
      if (scrollable) {
        scrollableBody = SingleChildScrollView(
          child: Padding(
            padding: padding,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                header,
                const SizedBox(height: 8),
                child,
              ],
            ),
          ),
        );
      } else {
        scrollableBody = Padding(
          padding: padding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              header,
              const SizedBox(height: 8),
              Expanded(child: child),
            ],
          ),
        );
      }
    } else {
      final body = Padding(padding: padding, child: child);
      scrollableBody =
          scrollable ? SingleChildScrollView(child: body) : body;
    }
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: webHeader
          ? null
          : AppBar(
              title: Text(title),
              leading: leading,
              actions: actions,
            ),
      // Drawer is also redundant on web — WebHeader carries the role
      // tabs + sign-out menu — so suppress it there too.
      drawer: webHeader ? null : drawer,
      body: ResponsiveBody(child: scrollableBody),
      bottomNavigationBar: bottom,
    );
  }
}

/// In-body page heading used on desktop web in place of the AppBar.
/// Renders a back-link arrow + page title at body-content scale, on the
/// cream background, so the whole screen reads as one continuous
/// surface under the global WebHeader.
class _WebPageHeader extends StatelessWidget {
  const _WebPageHeader({required this.title, this.actions});
  final String title;
  final List<Widget>? actions;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          if (Navigator.of(context).canPop())
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: IconButton(
                icon: const Icon(Icons.arrow_back,
                    color: AppColors.textPrimary),
                onPressed: () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    Navigator.of(context).maybePop();
                  }
                },
                tooltip: 'Back',
              ),
            ),
          Expanded(
            child: Text(
              title,
              style: AppType.display(
                size: 28,
                color: AppColors.textPrimary,
                weight: FontWeight.w800,
              ),
            ),
          ),
          if (actions != null) ...actions!,
        ],
      ),
    );
  }
}
