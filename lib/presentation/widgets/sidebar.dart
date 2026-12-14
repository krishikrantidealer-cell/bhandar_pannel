import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/routing/route_paths.dart';
import '../../core/theme/app_semantic_colors.dart';
import '../../logic/auth/auth_bloc.dart';
import '../../logic/auth/auth_event.dart';
import '../../logic/auth/auth_state.dart';
import '../../logic/products/product_bloc.dart';
import '../../logic/products/product_state.dart';
import '../../presentation/views/admin_auth_dialogs.dart';

class Sidebar extends StatefulWidget {
  final String currentPath;
  final Uri? currentUri;
  final bool inDrawer;

  const Sidebar({
    super.key,
    required this.currentPath,
    this.currentUri,
    this.inDrawer = false,
  });

  @override
  State<Sidebar> createState() => _SidebarState();
}

class _SidebarState extends State<Sidebar> {
  final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Uri get _effectiveUri => widget.currentUri ?? Uri.parse(widget.currentPath);

  void _confirmLogout(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Confirm Logout'),
        content: const Text(
            'Are you sure you want to sign out of the Bhandar Admin Panel?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppSemanticColors.of(context).danger,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.of(ctx).pop();
              context.read<AuthBloc>().add(const LogoutRequested());
            },
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );
  }

  void _navigate(BuildContext context, String route) {
    if (Scaffold.maybeOf(context)?.isDrawerOpen ?? false) {
      Navigator.of(context).pop();
    }
    context.go(route);
  }

  @override
  Widget build(BuildContext context) {
    final sem = AppSemanticColors.of(context);
    final primary = Theme.of(context).colorScheme.primary;
    final uri = _effectiveUri;
    final path = uri.path.isEmpty ? widget.currentPath : uri.path;

    final isDashboardSelected = path == RoutePaths.dashboard;
    final isProductsSelected = path.startsWith(RoutePaths.products) ||
        path == RoutePaths.categories ||
        path == RoutePaths.collections ||
        path == RoutePaths.banners;
    final isOrdersSelected = path.startsWith(RoutePaths.orders);
    final isBlogsSelected = path == RoutePaths.blogs;
    final isCustomersSelected = path.startsWith(RoutePaths.customers);

    return Container(
      width: widget.inDrawer ? double.infinity : 244,
      height: double.infinity,
      decoration: BoxDecoration(
        color: sem.sidebarBg,
        border: Border(
          right: BorderSide(color: sem.sidebarBorder, width: 1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Brand Header (64px aligned with TopBar, seller_hub style)
          Container(
            height: 64,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: sem.sidebarBg,
              border: Border(
                bottom: BorderSide(color: sem.sidebarBorder, width: 1),
              ),
            ),
            child: InkWell(
              onTap: () => _navigate(context, RoutePaths.dashboard),
              borderRadius: BorderRadius.circular(8),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [primary, Theme.of(context).colorScheme.secondary],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: [
                        BoxShadow(
                          color: primary.withValues(alpha: 0.24),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.eco_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'KRISHI BHANDAR',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.4,
                            color: sem.textPrimary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 1),
                        Text(
                          'ADMIN CONSOLE',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.9,
                            color: primary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Scrollable Navigation
          Expanded(
            child: BlocBuilder<ProductBloc, ProductState>(
              builder: (context, prodState) {
                final productBadge = prodState.status == ProductStatus.failure
                    ? '!'
                    : prodState.isLoading && prodState.allProducts.isEmpty
                        ? '…'
                        : '${prodState.total > 0 ? prodState.total : prodState.allProducts.length}';

                return Scrollbar(
                  controller: _scrollController,
                  child: ListView(
                    controller: _scrollController,
                    padding: const EdgeInsets.symmetric(
                      vertical: 12,
                      horizontal: 10,
                    ),
                    children: [
                      _buildSectionHeader(title: 'OVERVIEW', sem: sem),
                      _buildNavItem(
                        context,
                        sem: sem,
                        title: 'Dashboard',
                        icon: Icons.grid_view_rounded,
                        isSelected: isDashboardSelected,
                        onTap: () => _navigate(context, RoutePaths.dashboard),
                      ),
                      const SizedBox(height: 12),
                      _buildSectionHeader(title: 'CATALOG & CONTENT', sem: sem),
                      _buildNavItem(
                        context,
                        sem: sem,
                        title: 'Products',
                        icon: Icons.inventory_2_rounded,
                        isSelected: isProductsSelected,
                        badgeText: productBadge,
                        onTap: () => _navigate(context, RoutePaths.products),
                      ),
                      _buildNavItem(
                        context,
                        sem: sem,
                        title: 'Blogs',
                        icon: Icons.article_rounded,
                        isSelected: isBlogsSelected,
                        onTap: () => _navigate(context, RoutePaths.blogs),
                      ),
                      const SizedBox(height: 12),
                      _buildSectionHeader(title: 'SALES & CUSTOMERS', sem: sem),
                      _buildNavItem(
                        context,
                        sem: sem,
                        title: 'Orders',
                        icon: Icons.receipt_long_rounded,
                        isSelected: isOrdersSelected,
                        onTap: () => _navigate(context, RoutePaths.orders),
                      ),
                      _buildNavItem(
                        context,
                        sem: sem,
                        title: 'Customers',
                        icon: Icons.people_alt_rounded,
                        isSelected: isCustomersSelected,
                        onTap: () => _navigate(context, RoutePaths.customers),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),

          // Unified Operator Account Card (bottom-left, seller_hub style)
          BlocBuilder<AuthBloc, AuthState>(
            builder: (context, authState) {
              final user = authState.currentUser;
              final name = (user?.name ?? '').trim().isNotEmpty
                  ? user!.name.trim()
                  : 'Admin';
              final subtitle = (user?.email ?? '').trim().isNotEmpty
                  ? (user?.email ?? '').trim()
                  : (user?.phone ?? '').trim().isNotEmpty
                      ? (user?.phone ?? '').trim()
                      : 'Administrator';
              final role = user?.userType.name.toUpperCase() ?? 'ADMIN';

              return Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: sem.sidebarBg,
                  border: Border(
                    top: BorderSide(color: sem.sidebarBorder, width: 1),
                  ),
                ),
                child: PopupMenuButton<String>(
                  tooltip: 'Account options',
                  offset: const Offset(0, -108),
                  color: sem.surfaceElevated,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                    side: BorderSide(color: sem.borderSubtle),
                  ),
                  onSelected: (val) {
                    if (val == 'logout') {
                      _confirmLogout(context);
                    } else if (val == 'change-password') {
                      showChangeAdminPasswordDialog(context);
                    }
                  },
                  itemBuilder: (_) => [
                    const PopupMenuItem(
                      value: 'change-password',
                      child: Row(
                        children: [
                          Icon(Icons.lock_reset_rounded, size: 17),
                          SizedBox(width: 8),
                          Text('Change password'),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'logout',
                      child: Row(
                        children: [
                          Icon(Icons.logout_rounded,
                              size: 17, color: sem.danger),
                          const SizedBox(width: 8),
                          Text(
                            'Sign Out',
                            style: TextStyle(
                              color: sem.danger,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: sem.surfaceSubtle,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: sem.borderSubtle),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: primary.withValues(alpha: 0.14),
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Text(
                              name[0].toUpperCase(),
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                                color: primary,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      name,
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                        color: sem.textPrimary,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 5, vertical: 1),
                                    decoration: BoxDecoration(
                                      color: primary.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(4),
                                    ),
                                    child: Text(
                                      role,
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 9,
                                        fontWeight: FontWeight.w800,
                                        color: primary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 1),
                              Text(
                                subtitle,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  color: sem.sidebarMutedText,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.unfold_more_rounded,
                          size: 16,
                          color: sem.sidebarMutedText,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader({
    required String title,
    required AppSemanticColors sem,
  }) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 4, 10, 6),
      child: Text(
        title,
        style: GoogleFonts.plusJakartaSans(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.9,
          color: sem.sidebarMutedText.withValues(alpha: 0.8),
        ),
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }

  Widget _buildNavItem(
    BuildContext context, {
    required AppSemanticColors sem,
    required String title,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
    String? badgeText,
  }) {
    final primary = Theme.of(context).colorScheme.primary;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(8),
          hoverColor: sem.sidebarHoverBg,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            decoration: BoxDecoration(
              color: isSelected ? sem.sidebarActiveBg : Colors.transparent,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: isSelected
                    ? primary.withValues(alpha: 0.35)
                    : Colors.transparent,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 17,
                  color:
                      isSelected ? sem.sidebarActiveText : sem.sidebarMutedText,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    title,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 13,
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w500,
                      color:
                          isSelected ? sem.sidebarActiveText : sem.sidebarText,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (badgeText != null) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: isSelected ? primary : sem.sidebarBadgeBg,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      badgeText,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                        color: isSelected ? Colors.white : sem.sidebarBadgeText,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
