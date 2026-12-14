import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/network/admin_session_socket.dart';
import '../../core/routing/route_paths.dart';
import '../../core/theme/app_semantic_colors.dart';
import '../../logic/auth/auth_bloc.dart';
import '../../logic/auth/auth_event.dart';
import '../../logic/auth/auth_state.dart';
import '../../logic/theme/theme_bloc.dart';
import '../../logic/theme/theme_event.dart';
import 'route_breadcrumbs.dart';

class TopBar extends StatefulWidget {
  final String currentPath;
  final Uri? currentUri;
  final VoidCallback? onMobileMenuToggle;
  final void Function(Offset origin, bool targetIsDark)? onThemeToggle;

  const TopBar({
    super.key,
    required this.currentPath,
    this.currentUri,
    this.onMobileMenuToggle,
    this.onThemeToggle,
  });

  @override
  State<TopBar> createState() => _TopBarState();
}

class _TopBarState extends State<TopBar> {
  final GlobalKey _themeButtonKey = GlobalKey();

  void _handleThemeToggle(bool isDark) {
    final targetIsDark = !isDark;
    final renderBox =
        _themeButtonKey.currentContext?.findRenderObject() as RenderBox?;
    if (renderBox != null) {
      final size = renderBox.size;
      final globalPos = renderBox.localToGlobal(
        Offset(size.width / 2, size.height / 2),
      );
      widget.onThemeToggle?.call(globalPos, targetIsDark);
    } else {
      widget.onThemeToggle?.call(const Offset(1200, 32), targetIsDark);
    }
    context.read<ThemeBloc>().add(
          ChangeThemeMode(targetIsDark ? ThemeMode.dark : ThemeMode.light),
        );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final sem = AppSemanticColors.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final currentPath = widget.currentPath;
    final effectiveUri = widget.currentUri ?? Uri.parse(currentPath);
    final onMobileMenuToggle = widget.onMobileMenuToggle;

    String sectionTitle = 'Krishi Bhandar Admin';
    if (currentPath == RoutePaths.dashboard) {
      sectionTitle = 'Dashboard';
    } else if (currentPath == RoutePaths.orders) {
      final status = effectiveUri.queryParameters['status'];
      sectionTitle = (status != null && status.isNotEmpty)
          ? 'Orders · ${status[0].toUpperCase()}${status.substring(1).toLowerCase()}'
          : 'Orders';
    } else if (currentPath.startsWith('${RoutePaths.orders}/')) {
      sectionTitle = 'Order Details';
    } else if (currentPath == RoutePaths.blogs) {
      sectionTitle = 'Blogs';
    } else if (currentPath.startsWith(RoutePaths.customers)) {
      sectionTitle = currentPath == RoutePaths.customers
          ? 'Customers'
          : 'Customer Profile';
    } else if (currentPath == RoutePaths.products) {
      final tab = effectiveUri.queryParameters['tab'];
      sectionTitle = switch (tab) {
        '1' || 'categories' => 'Categories',
        '2' || 'collections' => 'Collections',
        '3' || 'banners' => 'Banners',
        '4' || 'home-sections' => 'Homepage Sections',
        _ => 'Products',
      };
    } else if (currentPath == RoutePaths.productNew) {
      sectionTitle = 'Create New Product';
    } else if (currentPath.endsWith('/edit')) {
      sectionTitle = 'Edit Product Catalog';
    } else if (currentPath.startsWith('/products/')) {
      sectionTitle = 'Product Details & Variants';
    }

    return BlocBuilder<AuthBloc, AuthState>(
      builder: (context, authState) {
        return LayoutBuilder(
          builder: (context, constraints) {
            final compact = constraints.maxWidth < 600;
            final socketStatus = authState.socketStatus;
            final isReconnecting =
                socketStatus == AdminSocketStatus.reconnecting;
            final isConnected = socketStatus == AdminSocketStatus.connected;

            return Container(
              height: 64,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(
                color: sem.headerBg,
                border: Border(
                  bottom: BorderSide(color: sem.headerBorder, width: 1),
                ),
              ),
              child: Row(
                children: [
                  if (onMobileMenuToggle != null)
                    IconButton(
                      icon: const Icon(Icons.menu_rounded),
                      onPressed: onMobileMenuToggle,
                      tooltip: 'Toggle Navigation',
                    ),

                  // Section Title & Breadcrumbs
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          sectionTitle,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            letterSpacing: -0.2,
                            color: sem.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (!compact) RouteBreadcrumbs(currentUri: effectiveUri),
                      ],
                    ),
                  ),

                  // Live Cloud Connection Pill (seller_hub style)
                  if (isReconnecting && compact)
                    IconButton(
                      icon: Icon(Icons.sync_problem_rounded, color: sem.warning),
                      tooltip: 'Session sync reconnecting. Tap to retry now.',
                      onPressed: () => context
                          .read<AuthBloc>()
                          .add(const AuthSocketRetryRequested()),
                    )
                  else if (isReconnecting)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ActionChip(
                        avatar: Icon(Icons.sync_problem_rounded,
                            size: 15, color: sem.warning),
                        label: const Text(
                          'Reconnecting…',
                          style: TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                        tooltip: 'Session sync reconnecting. Tap to retry now.',
                        onPressed: () => context
                            .read<AuthBloc>()
                            .add(const AuthSocketRetryRequested()),
                      ),
                    )
                  else if (isConnected && !compact)
                    Container(
                      margin: const EdgeInsets.only(right: 10),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: sem.successContainer.withValues(alpha: 0.7),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: sem.success.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: sem.success,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            'Bhandar Cloud Connected',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: sem.success,
                            ),
                          ),
                        ],
                      ),
                    ),

                  // Theme Toggle (seller_hub style)
                  IconButton(
                    key: _themeButtonKey,
                    icon: Icon(
                      isDark
                          ? Icons.light_mode_rounded
                          : Icons.dark_mode_rounded,
                      size: 20,
                      color:
                          isDark ? const Color(0xFFFBBF24) : sem.textSecondary,
                    ),
                    tooltip: isDark
                        ? 'Switch to Light Theme'
                        : 'Switch to Dark Theme',
                    onPressed: () => _handleThemeToggle(isDark),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }
}
