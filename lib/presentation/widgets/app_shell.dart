import 'package:flutter/material.dart';
import '../../core/utils/responsive.dart';
import 'sidebar.dart';
import 'top_bar.dart';

class AppShell extends StatefulWidget {
  final String currentPath;
  final Widget child;

  const AppShell({
    super.key,
    required this.currentPath,
    required this.child,
  });

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  Widget build(BuildContext context) {
    final useDrawer = !ResponsiveLayout.isDesktop(context);

    return Scaffold(
      key: _scaffoldKey,
      drawer: useDrawer
          ? Drawer(child: Sidebar(currentPath: widget.currentPath))
          : null,
      body: SafeArea(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!useDrawer) Sidebar(currentPath: widget.currentPath),
            Expanded(
              child: Column(
                children: [
                  TopBar(
                    currentPath: widget.currentPath,
                    onMobileMenuToggle: useDrawer
                        ? () => _scaffoldKey.currentState?.openDrawer()
                        : null,
                  ),
                  Expanded(child: SelectionArea(child: widget.child)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
