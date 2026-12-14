import 'package:flutter/material.dart';
import '../../core/theme/app_semantic_colors.dart';
import '../../core/utils/responsive.dart';
import 'sidebar.dart';
import 'theme_ripple_painter.dart';
import 'top_bar.dart';

class AppShell extends StatefulWidget {
  final String currentPath;
  final Uri? currentUri;
  final Widget child;

  const AppShell({
    super.key,
    required this.currentPath,
    this.currentUri,
    required this.child,
  });

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell>
    with SingleTickerProviderStateMixin {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

  late final AnimationController _rippleController;
  late final Animation<double> _rippleAnimation;
  Offset _rippleOrigin = const Offset(1200, 32);
  bool? _rippleTargetIsDark;

  @override
  void initState() {
    super.initState();
    _rippleController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 480),
    );
    _rippleAnimation = CurvedAnimation(
      parent: _rippleController,
      curve: Curves.easeInOutCubic,
    );
  }

  @override
  void dispose() {
    _rippleController.dispose();
    super.dispose();
  }

  void _triggerThemeRipple(Offset origin, bool targetIsDark) {
    setState(() {
      _rippleOrigin = origin;
      _rippleTargetIsDark = targetIsDark;
    });
    _rippleController.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    final useDrawer = !ResponsiveLayout.isDesktop(context);
    final effectiveUri = widget.currentUri ?? Uri.parse(widget.currentPath);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final sem = AppSemanticColors.of(context);

    return Stack(
      children: [
        Scaffold(
          key: _scaffoldKey,
          drawer: useDrawer
              ? Drawer(
                  width: 264,
                  child: Sidebar(
                    currentPath: widget.currentPath,
                    currentUri: effectiveUri,
                    inDrawer: true,
                  ),
                )
              : null,
          body: SafeArea(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!useDrawer)
                  Sidebar(
                    currentPath: widget.currentPath,
                    currentUri: effectiveUri,
                  ),
                Expanded(
                  child: Column(
                    children: [
                      TopBar(
                        currentPath: widget.currentPath,
                        currentUri: effectiveUri,
                        onMobileMenuToggle: useDrawer
                            ? () => _scaffoldKey.currentState?.openDrawer()
                            : null,
                        onThemeToggle: _triggerThemeRipple,
                      ),
                      Expanded(child: SelectionArea(child: widget.child)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: RepaintBoundary(
              child: AnimatedBuilder(
                animation: _rippleAnimation,
                builder: (context, _) {
                  if (_rippleAnimation.value <= 0.0 ||
                      _rippleAnimation.value >= 1.0) {
                    return const SizedBox.shrink();
                  }
                  final targetIsDark = _rippleTargetIsDark ?? isDark;
                  return CustomPaint(
                    painter: ThemeRipplePainter(
                      progress: _rippleAnimation.value,
                      origin: _rippleOrigin,
                      targetColor: sem.surfaceBase,
                      isDark: targetIsDark,
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ],
    );
  }
}
