import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/routing/route_paths.dart';

class BreadcrumbItem {
  final String label;
  final String? route;

  const BreadcrumbItem({required this.label, this.route});
}

class RouteBreadcrumbs extends StatelessWidget {
  final Uri currentUri;

  const RouteBreadcrumbs({super.key, required this.currentUri});

  static List<BreadcrumbItem> resolve(Uri uri) {
    final path = uri.path.isEmpty ? RoutePaths.dashboard : uri.path;
    final items = <BreadcrumbItem>[
      const BreadcrumbItem(label: 'Dashboard', route: RoutePaths.dashboard),
    ];

    if (path == RoutePaths.dashboard) {
      return const [BreadcrumbItem(label: 'Dashboard')];
    }

    if (path == RoutePaths.products) {
      final tab = uri.queryParameters['tab'];
      final tabLabel = switch (tab) {
        '1' || 'categories' => 'Categories',
        '2' || 'collections' => 'Collections',
        '3' || 'banners' => 'Banners',
        '4' || 'home-sections' => 'Home Sections',
        _ => null,
      };
      if (tabLabel == null) {
        items.add(const BreadcrumbItem(label: 'Products'));
      } else {
        items.add(const BreadcrumbItem(
            label: 'Products', route: RoutePaths.products));
        items.add(BreadcrumbItem(label: tabLabel));
      }
      return items;
    }

    if (path == RoutePaths.productNew) {
      items.add(
          const BreadcrumbItem(label: 'Products', route: RoutePaths.products));
      items.add(const BreadcrumbItem(label: 'Add Product'));
      return items;
    }

    if (path.startsWith('${RoutePaths.products}/')) {
      final segments = path.split('/').where((s) => s.isNotEmpty).toList();
      items.add(
          const BreadcrumbItem(label: 'Products', route: RoutePaths.products));
      if (segments.length >= 3 && segments.last == 'edit') {
        final productId = segments[1];
        items.add(BreadcrumbItem(
          label: 'Product Details',
          route: '${RoutePaths.products}/$productId',
        ));
        items.add(const BreadcrumbItem(label: 'Edit Product'));
      } else {
        items.add(const BreadcrumbItem(label: 'Product Details'));
      }
      return items;
    }

    if (path == RoutePaths.orders) {
      final status = uri.queryParameters['status'];
      if (status == null || status.isEmpty) {
        items.add(const BreadcrumbItem(label: 'Orders'));
      } else {
        items.add(
            const BreadcrumbItem(label: 'Orders', route: RoutePaths.orders));
        items.add(BreadcrumbItem(label: _formatStatus(status)));
      }
      return items;
    }

    if (path.startsWith('${RoutePaths.orders}/')) {
      items.add(
          const BreadcrumbItem(label: 'Orders', route: RoutePaths.orders));
      items.add(const BreadcrumbItem(label: 'Order Details'));
      return items;
    }

    if (path == RoutePaths.customers) {
      items.add(const BreadcrumbItem(label: 'Customers'));
      return items;
    }

    if (path.startsWith('${RoutePaths.customers}/')) {
      items.add(const BreadcrumbItem(
          label: 'Customers', route: RoutePaths.customers));
      items.add(const BreadcrumbItem(label: 'Customer Profile'));
      return items;
    }

    if (path == RoutePaths.blogs) {
      items.add(const BreadcrumbItem(label: 'Blogs'));
      return items;
    }

    items.add(BreadcrumbItem(label: path));
    return items;
  }

  static String _formatStatus(String raw) {
    final lower = raw.trim().toLowerCase();
    if (lower.isEmpty) return raw;
    return '${lower[0].toUpperCase()}${lower.substring(1)}';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final items = resolve(currentUri);

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (int i = 0; i < items.length; i++) ...[
            if (i > 0)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Icon(
                  Icons.chevron_right_rounded,
                  size: 14,
                  color: scheme.onSurfaceVariant.withValues(alpha: 0.7),
                ),
              ),
            if (items[i].route != null && i < items.length - 1)
              InkWell(
                onTap: () => context.go(items[i].route!),
                borderRadius: BorderRadius.circular(4),
                child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                  child: Text(
                    items[i].label,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              )
            else
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                child: Text(
                  items[i].label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: scheme.primary,
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}
