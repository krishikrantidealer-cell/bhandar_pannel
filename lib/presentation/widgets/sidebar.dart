import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import '../../core/routing/route_paths.dart';
import '../../logic/theme/theme_bloc.dart';
import '../../logic/theme/theme_event.dart';
import '../../logic/theme/theme_state.dart';
import '../../logic/products/product_bloc.dart';
import '../../logic/products/product_state.dart';

class Sidebar extends StatelessWidget {
  final String currentPath;

  const Sidebar({super.key, required this.currentPath});

  @override
  Widget build(BuildContext context) {
    final appIsDark = Theme.of(context).brightness == Brightness.dark;
    const isDark = true;

    return BlocBuilder<ThemeBloc, ThemeState>(
      builder: (context, themeState) {
        final isCollapsed = themeState.isSidebarCollapsed;
        const primaryColor = Color(0xFFF59E0B);

        return ClipRect(
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeInOutCubic,
            width: isCollapsed ? 72 : 248,
            height: double.infinity,
            decoration: const BoxDecoration(
              color: Color(0xFF0B0F0D),
              border: Border(
                right: BorderSide(
                  color: Color(0xFF222C27),
                  width: 1,
                ),
              ),
            ),
            child: Column(
              children: [
                // â”€â”€ Brand Header â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€â”€
                Container(
                  height: 84,
                  padding: EdgeInsets.symmetric(
                    horizontal: isCollapsed ? 8 : 14,
                    vertical: 10,
                  ),
                  decoration: const BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: Color(0xFF222C27),
                        width: 1,
                      ),
                    ),
                  ),
                  child: Center(
                    child: Container(
                      height: isCollapsed ? 46 : 64,
                      padding: EdgeInsets.symmetric(
                        horizontal: isCollapsed ? 4 : 14,
                        vertical: isCollapsed ? 4 : 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.14),
                            blurRadius: 10,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: SvgPicture.asset(
                        'assets/images/krishi_bhandar_logo.svg',
                        height: isCollapsed ? 38 : 54,
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                ),

                // â”€â”€ Navigation Items (Rounded Green Gradient Card) â”€â”€â”€â”€â”€â”€â”€â”€
                Expanded(
                  child: Container(
                    margin: EdgeInsets.symmetric(
                      horizontal: isCollapsed ? 8 : 10,
                      vertical: 10,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF103A28), Color(0xFF23864D)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.12),
                        width: 1,
                      ),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(17),
                      child: BlocBuilder<ProductBloc, ProductState>(
                        builder: (context, prodState) {
                          final isDashboardSelected =
                              currentPath == RoutePaths.dashboard;
                          final isProductsSelected =
                              currentPath.startsWith(RoutePaths.products);

                          return ListView(
                            padding: const EdgeInsets.symmetric(
                                vertical: 12, horizontal: 8),
                            children: [
                              if (!isCollapsed)
                                _buildSectionHeader(
                                    title: 'OVERVIEW', isDark: isDark),
                              _buildNavItem(
                                context,
                                title: 'Dashboard',
                                icon: Icons.dashboard_outlined,
                                activeIcon: Icons.dashboard_rounded,
                                isSelected: isDashboardSelected,
                                isCollapsed: isCollapsed,
                                primaryColor: primaryColor,
                                onTap: () => context.go(RoutePaths.dashboard),
                              ),
                              const SizedBox(height: 6),
                              if (!isCollapsed)
                                _buildSectionHeader(
                                  title: 'CATALOG & STORE',
                                  isDark: isDark,
                                ),
                              _buildNavItem(
                                context,
                                title: 'Products',
                                icon: Icons.inventory_2_outlined,
                                activeIcon: Icons.inventory_2_rounded,
                                isSelected: isProductsSelected,
                                badgeText: prodState.status ==
                                        ProductStatus.failure
                                    ? '!'
                                    : prodState.isLoading &&
                                            prodState.allProducts.isEmpty
                                        ? 'â€¦'
                                        : '${prodState.total > 0 ? prodState.total : prodState.allProducts.length}',
                                isCollapsed: isCollapsed,
                                primaryColor: primaryColor,
                                onTap: () => context.go(RoutePaths.products),
                              ),
                              _buildNavItem(context,
                                  title: 'Blogs',
                                  icon: Icons.article_outlined,
                                  activeIcon: Icons.article,
                                  isSelected: currentPath == RoutePaths.blogs,
                                  isCollapsed: isCollapsed,
                                  primaryColor: primaryColor,
                                  onTap: () => context.go(RoutePaths.blogs)),
                              const SizedBox(height: 6),
                              if (!isCollapsed)
                                _buildSectionHeader(
                                  title: 'SALES & FULFILLMENT',
                                  isDark: isDark,
                                ),
                              _buildNavItem(
                                context,
                                title: 'Orders',
                                icon: Icons.receipt_long_outlined,
                                activeIcon: Icons.receipt_long_rounded,
                                isSelected:
                                    currentPath.startsWith(RoutePaths.orders),
                                isCollapsed: isCollapsed,
                                primaryColor: primaryColor,
                                onTap: () => context.go(RoutePaths.orders),
                              ),
                              _buildNavItem(
                                context,
                                title: 'Customers',
                                icon: Icons.people_outline,
                                activeIcon: Icons.people,
                                isSelected: currentPath
                                    .startsWith(RoutePaths.customers),
                                isCollapsed: isCollapsed,
                                primaryColor: primaryColor,
                                onTap: () => context.go(RoutePaths.customers),
                              ),
                              _buildNavItem(
                                context,
                                title: 'Coupons and Promotions',
                                icon: Icons.local_offer_outlined,
                                activeIcon: Icons.local_offer,
                                isSelected: currentPath == RoutePaths.coupons,
                                isCollapsed: isCollapsed,
                                primaryColor: primaryColor,
                                onTap: () => context.go(RoutePaths.coupons),
                              ),
                              _buildNavItem(
                                context,
                                title: 'Pricing & Charge Rules',
                                icon: Icons.tune_outlined,
                                activeIcon: Icons.tune,
                                isSelected:
                                    currentPath == RoutePaths.pricingPolicy,
                                isCollapsed: isCollapsed,
                                primaryColor: primaryColor,
                                onTap: () =>
                                    context.go(RoutePaths.pricingPolicy),
                              ),
                              _buildNavItem(
                                context,
                                title: 'Support & Policies',
                                icon: Icons.support_agent_outlined,
                                activeIcon: Icons.support_agent,
                                isSelected:
                                    currentPath == RoutePaths.supportPolicies,
                                isCollapsed: isCollapsed,
                                primaryColor: primaryColor,
                                onTap: () =>
                                    context.go(RoutePaths.supportPolicies),
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                ),

                // â”€â”€ Footer: Quick Actions (Theme Toggle & Collapse) â”€â”€â”€â”€â”€â”€â”€â”€â”€
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
                  decoration: const BoxDecoration(
                    border: Border(
                      top: BorderSide(
                        color: Color(0xFF222C27),
                        width: 1,
                      ),
                    ),
                  ),
                  child: Column(
                    children: [
                      // Sidebar Action Controls (Theme Toggle & Collapse)
                      SizedBox(
                        width: double.infinity,
                        child: Wrap(
                          alignment: isCollapsed
                              ? WrapAlignment.center
                              : WrapAlignment.spaceBetween,
                          runAlignment: WrapAlignment.center,
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            // Theme Mode Toggle
                            Tooltip(
                              message: appIsDark
                                  ? 'Switch to Light Mode'
                                  : 'Switch to Dark Mode',
                              child: InkWell(
                                onTap: () {
                                  context.read<ThemeBloc>().add(
                                        ChangeThemeMode(appIsDark
                                            ? ThemeMode.light
                                            : ThemeMode.dark),
                                      );
                                },
                                borderRadius: BorderRadius.circular(8),
                                child: Container(
                                  padding: const EdgeInsets.all(7),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF141A17),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: const Color(0xFF222C27),
                                    ),
                                  ),
                                  child: Icon(
                                    appIsDark
                                        ? Icons.light_mode_outlined
                                        : Icons.dark_mode_outlined,
                                    size: 16,
                                    color: const Color(0xFFF3F6F4),
                                  ),
                                ),
                              ),
                            ),

                            // Collapse / Expand Toggle
                            Tooltip(
                              message: isCollapsed
                                  ? 'Expand Sidebar'
                                  : 'Collapse Sidebar',
                              child: InkWell(
                                onTap: () => context
                                    .read<ThemeBloc>()
                                    .add(const ToggleSidebar()),
                                borderRadius: BorderRadius.circular(8),
                                child: Container(
                                  padding: const EdgeInsets.all(7),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF141A17),
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: const Color(0xFF222C27),
                                    ),
                                  ),
                                  child: Icon(
                                    isCollapsed
                                        ? Icons
                                            .keyboard_double_arrow_right_rounded
                                        : Icons
                                            .keyboard_double_arrow_left_rounded,
                                    size: 16,
                                    color: const Color(0xFFA7B5AD),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSectionHeader({
    required String title,
    required bool isDark,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 8, 10, 6),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w700,
          letterSpacing: 1.0,
          color: const Color(0xFFD0EBDD).withValues(alpha: 0.78),
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  Widget _buildNavItem(
    BuildContext context, {
    required String title,
    required IconData icon,
    required IconData activeIcon,
    required bool isSelected,
    required bool isCollapsed,
    required Color primaryColor,
    required VoidCallback onTap,
    String? badgeText,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Tooltip(
        message: isCollapsed ? title : '',
        waitDuration: const Duration(milliseconds: 300),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          child: InkWell(
            onTap: () {
              if (Scaffold.maybeOf(context)?.isDrawerOpen ?? false) {
                Navigator.of(context).pop();
              }
              onTap();
            },
            borderRadius: BorderRadius.circular(8),
            hoverColor: Colors.white.withValues(alpha: 0.08),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              padding: EdgeInsets.symmetric(
                horizontal: isCollapsed ? 0 : 10,
                vertical: 8,
              ),
              decoration: BoxDecoration(
                color: isSelected
                    ? const Color(0xFFD97706).withValues(alpha: 0.15)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: isSelected
                      ? const Color(0xFFD97706).withValues(alpha: 0.32)
                      : Colors.transparent,
                  width: 1,
                ),
              ),
              child: isCollapsed
                  ? Center(
                      child: Icon(
                        isSelected ? activeIcon : icon,
                        size: 19,
                        color: isSelected
                            ? const Color(0xFFF59E0B)
                            : const Color(0xFFA7B5AD),
                      ),
                    )
                  : Row(
                      children: [
                        Icon(
                          isSelected ? activeIcon : icon,
                          size: 18,
                          color: isSelected
                              ? const Color(0xFFF59E0B)
                              : const Color(0xFFA7B5AD),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            title,
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                              color: isSelected
                                  ? const Color(0xFFF3F6F4)
                                  : const Color(0xFFA7B5AD),
                              letterSpacing: -0.2,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (badgeText != null) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 7, vertical: 2),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? const Color(0xFFD97706)
                                      .withValues(alpha: 0.18)
                                  : const Color(0xFF141A17),
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: isSelected
                                    ? const Color(0xFFD97706)
                                        .withValues(alpha: 0.35)
                                    : const Color(0xFF222C27),
                                width: 0.8,
                              ),
                            ),
                            child: Text(
                              badgeText,
                              style: TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w700,
                                color: isSelected
                                    ? const Color(0xFFF59E0B)
                                    : const Color(0xFFA7B5AD),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
