import 'home_sections_view.dart';
import 'dart:async';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/routing/route_paths.dart';
import '../../core/theme/app_semantic_colors.dart';
import '../../core/utils/formatters.dart';
import '../../data/repositories/bhandar_repository.dart';
import '../widgets/featured_layout_dialog.dart';
import '../../logic/products/product_bloc.dart';
import '../../logic/products/product_event.dart';
import '../../logic/products/product_state.dart';
import '../../logic/categories/category_bloc.dart';
import '../../logic/categories/category_state.dart';
import '../../models/product_model.dart';
import '../widgets/custom_table.dart';
import '../widgets/pagination_footer.dart';
import '../widgets/status_badge.dart';
import '../widgets/image_preview.dart';
import 'categories_view.dart';
import 'collections_view.dart';
import 'banners_view.dart';

class ProductsView extends StatelessWidget {
  final int initialTabIndex;
  const ProductsView({super.key, this.initialTabIndex = 0});

  @override
  Widget build(BuildContext context) {
    final activeIndex = initialTabIndex.clamp(0, 4);
    final sem = AppSemanticColors.of(context);
    final primary = Theme.of(context).colorScheme.primary;

    final tabs = [
      (0, Icons.inventory_2_outlined, 'All Products'),
      (1, Icons.category_outlined, 'Categories'),
      (2, Icons.collections_bookmark_outlined, 'Collections'),
      (3, Icons.view_carousel_outlined, 'Banners'),
      (4, Icons.view_agenda_outlined, 'Home Sections'),
    ];

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          BlocSelector<ProductBloc, ProductState, ProductStatus>(
            selector: (state) => state.status,
            builder: (context, status) {
              if (status != ProductStatus.failure) {
                return const SizedBox.shrink();
              }
              return MaterialBanner(
                content: const Text(
                    'Products could not be loaded. Check the backend connection and try again.'),
                leading: const Icon(Icons.cloud_off_outlined),
                actions: [
                  TextButton(
                    onPressed: () =>
                        context.read<ProductBloc>().add(const LoadProducts()),
                    child: const Text('Retry'),
                  ),
                ],
              );
            },
          ),
          // Clean Catalog Sub-Navigation Bar (seller_hub style)
          Container(
            height: 48,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              color: sem.headerBg,
              border: Border(
                bottom: BorderSide(color: sem.headerBorder, width: 1),
              ),
            ),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final (idx, icon, label) in tabs) ...[
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: InkWell(
                        onTap: () => context.go(RoutePaths.productsTab(idx)),
                        borderRadius: BorderRadius.circular(8),
                        hoverColor: sem.sidebarHoverBg,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 7),
                          decoration: BoxDecoration(
                            color: activeIndex == idx
                                ? sem.sidebarActiveBg
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: activeIndex == idx
                                  ? primary.withValues(alpha: 0.35)
                                  : Colors.transparent,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                icon,
                                size: 15,
                                color: activeIndex == idx
                                    ? sem.sidebarActiveText
                                    : sem.textMuted,
                              ),
                              const SizedBox(width: 7),
                              Text(
                                label,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 13,
                                  fontWeight: activeIndex == idx
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: activeIndex == idx
                                      ? sem.sidebarActiveText
                                      : sem.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          Expanded(
            child: switch (activeIndex) {
              1 => const CategoriesView(isEmbedded: true),
              2 => const CollectionsView(isEmbedded: true),
              3 => const BannersView(isEmbedded: true),
              4 => const HomeSectionsView(),
              _ => const _ProductCatalogTab(),
            },
          ),
        ],
      ),
    );
  }
}

class _ProductCatalogTab extends StatefulWidget {
  const _ProductCatalogTab();

  @override
  State<_ProductCatalogTab> createState() => _ProductCatalogTabState();
}

class _ProductCatalogTabState extends State<_ProductCatalogTab>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  final TextEditingController _searchController = TextEditingController();
  final ScrollController _categoryStripController = ScrollController();
  Timer? _searchDebounce;
  String _subcategory = '';

  @override
  void initState() {
    super.initState();
    _searchController.text = context.read<ProductBloc>().state.searchQuery;
  }

  @override
  void dispose() {
    _searchDebounce?.cancel();
    _searchController.dispose();
    _categoryStripController.dispose();
    super.dispose();
  }

  void _showProductDetailsModal(ProductModel product) {
    context.push('/products/${product.id}', extra: product);
  }

  void _showAddEditProductModal({ProductModel? existingProduct}) {
    if (existingProduct == null) {
      context.push('/products/new');
    } else {
      context.push('/products/${existingProduct.id}/edit',
          extra: existingProduct);
    }
  }

  void _confirmDeleteProduct(ProductModel product) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Product?'),
        content: Text(
            'Are you sure you want to delete "${product.title}"? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFEF4444)),
            onPressed: () {
              context.read<ProductBloc>().add(DeleteProductEvent(product.id));
              Navigator.of(ctx).pop();
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final sem = AppSemanticColors.of(context);
    final scheme = theme.colorScheme;
    final primary = scheme.primary;

    return BlocBuilder<CategoryBloc, CategoryState>(
      builder: (context, categoryState) {
        return BlocBuilder<ProductBloc, ProductState>(
          builder: (context, productState) {
            final pagedProducts = productState.allProducts;
            final totalItems = productState.total > 0
                ? productState.total
                : pagedProducts.length;
            final pageSize = productState.limit;
            final totalPages = productState.pages.clamp(1, 999999);
            final safeCurrentPage = productState.page.clamp(1, totalPages);
            final startIndex = (safeCurrentPage - 1) * pageSize;
            final endIndex =
                (startIndex + pagedProducts.length).clamp(0, totalItems);

            final List<String> distinctCategoryNames = [];
            for (final c in categoryState.categories) {
              final n = c.name.trim();
              if (n.isNotEmpty && !distinctCategoryNames.contains(n)) {
                distinctCategoryNames.add(n);
              }
            }

            return LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                final isMobile = width < 700;
                final isCompactTable = width < 760;

                return SingleChildScrollView(
                  padding: EdgeInsets.all(isMobile ? 12 : 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // 0. Master Catalog Header
                      _buildCatalogHeader(
                        context: context,
                        sem: sem,
                        isMobile: isMobile,
                        isDark: isDark,
                        primary: primary,
                        totalProducts: totalItems,
                        isLoading: productState.isLoading,
                      ),
                      const SizedBox(height: 14),

                      // 1. Unified Responsive Filter Toolbar
                      _buildFilterToolbar(
                        context: context,
                        sem: sem,
                        isMobile: isMobile,
                        isDark: isDark,
                        scheme: scheme,
                        distinctCategoryNames: distinctCategoryNames,
                        productState: productState,
                        categoryState: categoryState,
                      ),
                      const SizedBox(height: 10),

                      // 1b. Refined Category Filter Strip (seller_hub style)
                      if (distinctCategoryNames.isNotEmpty) ...[
                        _buildCategoryFilterStrip(
                          context: context,
                          sem: sem,
                          primary: primary,
                          distinctCategoryNames: distinctCategoryNames,
                          productState: productState,
                          categoryState: categoryState,
                        ),
                        const SizedBox(height: 10),
                      ],

                      // 1c. Active Filter Banner (seller_hub style)
                      if (_hasActiveFilters(productState)) ...[
                        _buildActiveFilterBanner(
                          context: context,
                          sem: sem,
                          productState: productState,
                          totalItems: totalItems,
                        ),
                        const SizedBox(height: 12),
                      ],

                      // 2. Products Catalog (Cards on Mobile, Table on Desktop)
                      Container(
                        decoration: BoxDecoration(
                          color: sem.surfaceElevated,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: sem.borderSubtle),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (isCompactTable)
                              Padding(
                                padding: EdgeInsets.all(isMobile ? 10 : 14),
                                child: _buildMobileProductList(
                                  pagedProducts: pagedProducts,
                                  isLoading: productState.isLoading,
                                  isDark: isDark,
                                  primary: primary,
                                  categories: categoryState.categories,
                                ),
                              )
                            else
                              CustomTable(
                                minWidth: 1040,
                                flush: true,
                                isLoading: productState.isLoading,
                                loadingRowCount: 8,
                                columns: const [
                                  TableColumnDef(label: 'Product', flex: 4),
                                  TableColumnDef(label: 'Category', flex: 2),
                                  TableColumnDef(label: 'Price', width: 120),
                                  TableColumnDef(label: 'Variants', width: 155),
                                  TableColumnDef(label: 'Brand', width: 160),
                                  TableColumnDef(
                                      label: 'Availability', width: 145),
                                  TableColumnDef(label: 'Status', width: 96),
                                  TableColumnDef(
                                    label: 'Actions',
                                    width: 110,
                                    alignment: Alignment.centerRight,
                                  ),
                                ],
                                rows: pagedProducts.map((prod) {
                                  final categoryName =
                                      prod.resolveCategoryName(
                                    categoryState.categories,
                                  );

                                  return [
                                    // Product (Thumbnail + Title + SKU)
                                    InkWell(
                                      onTap: () =>
                                          _showProductDetailsModal(prod),
                                      borderRadius: BorderRadius.circular(6),
                                      child: Row(
                                        children: [
                                          Container(
                                            width: 40,
                                            height: 40,
                                            decoration: BoxDecoration(
                                              color: sem.surfaceSubtle,
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                              border: Border.all(
                                                  color: sem.borderSubtle),
                                            ),
                                            clipBehavior: Clip.antiAlias,
                                            child: ImagePreview(
                                              url: prod.images.isNotEmpty
                                                  ? prod.images.first
                                                  : null,
                                              width: 40,
                                              height: 40,
                                              borderRadius: 8,
                                              enableEnlarge: true,
                                              title: prod.title,
                                              subtitle: categoryName.isNotEmpty
                                                  ? categoryName
                                                  : null,
                                              images: prod.images,
                                            ),
                                          ),
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Row(
                                                  mainAxisSize:
                                                      MainAxisSize.min,
                                                  children: [
                                                    Flexible(
                                                      child: Text(
                                                        prod.title,
                                                        style: GoogleFonts
                                                            .plusJakartaSans(
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          fontSize: 13,
                                                          height: 1.3,
                                                          color:
                                                              sem.textPrimary,
                                                        ),
                                                        maxLines: 2,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                      ),
                                                    ),
                                                    if (prod.buy1get1) ...[
                                                      const SizedBox(width: 6),
                                                      Container(
                                                        padding:
                                                            const EdgeInsets
                                                                .symmetric(
                                                                horizontal: 5,
                                                                vertical: 1.5),
                                                        decoration:
                                                            BoxDecoration(
                                                          color: sem.danger
                                                              .withValues(
                                                                  alpha: 0.12),
                                                          borderRadius:
                                                              BorderRadius
                                                                  .circular(4),
                                                          border: Border.all(
                                                            color: sem.danger
                                                                .withValues(
                                                                    alpha:
                                                                        0.35),
                                                            width: 0.8,
                                                          ),
                                                        ),
                                                        child: Text(
                                                          '1+1 Free',
                                                          style: GoogleFonts
                                                              .plusJakartaSans(
                                                            fontSize: 9.5,
                                                            fontWeight:
                                                                FontWeight.w700,
                                                            color: sem.danger,
                                                          ),
                                                        ),
                                                      ),
                                                    ],
                                                  ],
                                                ),
                                                if (prod.sku != null &&
                                                    prod.sku!.isNotEmpty)
                                                  Padding(
                                                    padding:
                                                        const EdgeInsets.only(
                                                            top: 2),
                                                    child: Text(
                                                      'SKU: ${prod.sku!}',
                                                      maxLines: 1,
                                                      overflow:
                                                          TextOverflow.ellipsis,
                                                      style: GoogleFonts
                                                          .plusJakartaSans(
                                                        fontSize: 11,
                                                        fontWeight:
                                                            FontWeight.w500,
                                                        color: sem.textMuted,
                                                      ),
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),

                                    // Category (clean neutral tag)
                                    Align(
                                      alignment: Alignment.centerLeft,
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8, vertical: 3.5),
                                        decoration: BoxDecoration(
                                          color: sem.surfaceSubtle,
                                          borderRadius:
                                              BorderRadius.circular(6),
                                          border:
                                              Border.all(color: sem.borderSubtle),
                                        ),
                                        child: Text(
                                          categoryName.isEmpty
                                              ? 'Uncategorized'
                                              : categoryName,
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w600,
                                            color: sem.textSecondary,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ),

                                    // Price & MRP
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Text(
                                          '₹${prod.price.toStringAsFixed(0)}',
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                            color: sem.textPrimary,
                                            fontFeatures: const [
                                              FontFeature.tabularFigures()
                                            ],
                                          ),
                                        ),
                                        if (prod.mrp > prod.price)
                                          Text(
                                            '₹${prod.mrp.toStringAsFixed(0)}',
                                            style: GoogleFonts.plusJakartaSans(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w500,
                                              decoration:
                                                  TextDecoration.lineThrough,
                                              color: sem.textMuted,
                                              fontFeatures: const [
                                                FontFeature.tabularFigures()
                                              ],
                                            ),
                                          ),
                                      ],
                                    ),

                                    // Variants Count & Hover Dropdown
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        _VariantsHoverBadge(
                                          variants: prod.variants,
                                          onTap: () =>
                                              _showProductDetailsModal(prod),
                                        ),
                                        if (prod.variants.isNotEmpty &&
                                            prod.variants.first.title !=
                                                'Default') ...[
                                          const SizedBox(height: 3),
                                          Text(
                                            prod.variants
                                                    .map((v) => v.title)
                                                    .take(2)
                                                    .join(', ') +
                                                (prod.variants.length > 2
                                                    ? '…'
                                                    : ''),
                                            style: GoogleFonts.plusJakartaSans(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w500,
                                              color: sem.textMuted,
                                            ),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                          ),
                                        ],
                                      ],
                                    ),

                                    // Brand
                                    Text(
                                      prod.brand.isEmpty ? '—' : prod.brand,
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w500,
                                        color: prod.brand.isEmpty
                                            ? sem.textMuted
                                            : sem.textSecondary,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),

                                    // Availability
                                    _buildAvailabilityBadge(prod),

                                    // Status
                                    prod.isDeleted
                                        ? StatusBadge.danger('Deleted')
                                        : prod.status == 'active'
                                            ? StatusBadge.success('Active')
                                            : prod.status == 'draft'
                                                ? StatusBadge.warning('Draft')
                                                : StatusBadge.neutral(
                                                    'Archived'),

                                    // Actions
                                    Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        TableActionButton.view(
                                          tooltip: 'View Details',
                                          onTap: () =>
                                              _showProductDetailsModal(prod),
                                        ),
                                        const SizedBox(width: 5),
                                        if (prod.isDeleted)
                                          IconButton(
                                            tooltip: 'Restore Product',
                                            icon: Icon(
                                              Icons.restore_from_trash_rounded,
                                              size: 18,
                                              color: sem.success,
                                            ),
                                            onPressed: () => context
                                                .read<ProductBloc>()
                                                .add(RestoreProductEvent(
                                                    prod.id)),
                                          )
                                        else ...[
                                          TableActionButton.edit(
                                            tooltip: 'Edit Product',
                                            color: primary,
                                            onTap: () =>
                                                _showAddEditProductModal(
                                                    existingProduct: prod),
                                          ),
                                          const SizedBox(width: 5),
                                          TableActionButton.delete(
                                            tooltip: 'Delete Product',
                                            onTap: () =>
                                                _confirmDeleteProduct(prod),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ];
                                }).toList(),
                              ),

                            // Enterprise Pagination Footer (seller_hub style)
                            PaginationFooter(
                              totalItems: totalItems,
                              totalPages: totalPages,
                              currentPage: safeCurrentPage,
                              rowsPerPage: pageSize,
                              rowsPerPageOptions: const [10, 25, 50, 100],
                              startIndex: startIndex,
                              endIndex: endIndex,
                              isWide: !isMobile,
                              isLoading: productState.isLoading,
                              itemLabel: 'products',
                              onPageChanged: (newPage) => context
                                  .read<ProductBloc>()
                                  .add(LoadProductsPage(page: newPage)),
                              onRowsPerPageChanged: (newRows) => context
                                  .read<ProductBloc>()
                                  .add(LoadProductsPage(
                                      page: 1, limit: newRows)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildCatalogHeader({
    required BuildContext context,
    required AppSemanticColors sem,
    required bool isMobile,
    required bool isDark,
    required Color primary,
    required int totalProducts,
    required bool isLoading,
  }) {
    final titleBlock = Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: primary.withValues(alpha: isDark ? 0.18 : 0.1),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: primary.withValues(alpha: 0.25)),
          ),
          child: Icon(Icons.inventory_2_rounded, size: 20, color: primary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      'Products Catalog',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: isMobile ? 16 : 18,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.3,
                        color: sem.textPrimary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: primary.withValues(alpha: 0.22)),
                    ),
                    child: Text(
                      '${AppFormatters.formatNumber(totalProducts)} items',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: primary,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                'Manage pricing, variants, stock & featured storefront order',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12.5,
                  color: sem.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );

    final actions = Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        OutlinedButton.icon(
          icon: isLoading
              ? SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: sem.textSecondary,
                  ),
                )
              : const Icon(Icons.refresh_rounded, size: 16),
          label: const Text('Refresh'),
          style: OutlinedButton.styleFrom(
            foregroundColor: sem.textSecondary,
            side: BorderSide(color: sem.borderSubtle),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            textStyle: GoogleFonts.plusJakartaSans(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          onPressed: isLoading
              ? null
              : () => context
                  .read<ProductBloc>()
                  .add(const LoadProductsPage(page: 1)),
        ),
        OutlinedButton.icon(
          icon: const Icon(Icons.star_outline_rounded, size: 16),
          label: const Text('Arrange Featured'),
          style: OutlinedButton.styleFrom(
            foregroundColor: sem.textPrimary,
            side: BorderSide(color: sem.borderSubtle),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            textStyle: GoogleFonts.plusJakartaSans(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
            ),
          ),
          onPressed: () async {
            final repository = context.read<BhandarRepository>();
            final saved = await showDialog<bool>(
              context: context,
              barrierDismissible: false,
              builder: (_) => FeaturedLayoutDialog(repository: repository),
            );
            if (context.mounted && saved == true) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Featured order saved.')),
              );
            }
          },
        ),
        FilledButton.icon(
          onPressed: () => _showAddEditProductModal(),
          style: FilledButton.styleFrom(
            backgroundColor: primary,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            textStyle: GoogleFonts.plusJakartaSans(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
          icon: const Icon(Icons.add_rounded, size: 17),
          label: const Text('Add Product'),
        ),
      ],
    );

    return Container(
      padding: EdgeInsets.all(isMobile ? 14 : 16),
      decoration: BoxDecoration(
        color: sem.surfaceElevated,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: sem.borderSubtle),
      ),
      child: isMobile
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                titleBlock,
                const SizedBox(height: 12),
                actions,
              ],
            )
          : Row(
              children: [
                Expanded(child: titleBlock),
                const SizedBox(width: 14),
                actions,
              ],
            ),
    );
  }

  Widget _buildFilterToolbar({
    required BuildContext context,
    required AppSemanticColors sem,
    required bool isMobile,
    required bool isDark,
    required ColorScheme scheme,
    required List<String> distinctCategoryNames,
    required ProductState productState,
    required CategoryState categoryState,
  }) {
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide(color: sem.borderSubtle),
    );
    final focusedBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(8),
      borderSide: BorderSide(color: scheme.primary, width: 1.4),
    );
    InputDecoration inputDec({
      required String hint,
      required IconData icon,
      Widget? suffix,
    }) =>
        InputDecoration(
          hintText: hint,
          hintStyle: GoogleFonts.plusJakartaSans(
            fontSize: 12.5,
            color: sem.textMuted,
          ),
          isDense: true,
          filled: true,
          fillColor: sem.surfaceSubtle,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          prefixIcon: Icon(icon, size: 16, color: sem.textMuted),
          prefixIconConstraints:
              const BoxConstraints(minWidth: 36, minHeight: 36),
          suffixIcon: suffix,
          border: border,
          enabledBorder: border,
          focusedBorder: focusedBorder,
        );

    final searchField = TextField(
      controller: _searchController,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: scheme.onSurface,
      ),
      onChanged: (val) {
        setState(() {});
        _searchDebounce?.cancel();
        _searchDebounce = Timer(const Duration(milliseconds: 350), () {
          if (!mounted) return;
          setState(() => _subcategory = '');
          context
              .read<ProductBloc>()
              .add(LoadProductsPage(page: 1, search: val.trim()));
        });
      },
      decoration: inputDec(
        hint: 'Search by title, SKU, technical or brand...',
        icon: Icons.search_rounded,
        suffix: _searchController.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Clear search',
                icon: const Icon(Icons.close_rounded, size: 16),
                onPressed: () {
                  _searchDebounce?.cancel();
                  _searchController.clear();
                  setState(() {});
                  context
                      .read<ProductBloc>()
                      .add(const LoadProductsPage(page: 1, search: ''));
                },
              ),
      ),
    );

    final categoryDropdown = DropdownButtonFormField<String?>(
      isExpanded: true,
      icon: Icon(Icons.keyboard_arrow_down_rounded,
          size: 18, color: scheme.onSurfaceVariant),
      style: TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        color: scheme.onSurface,
      ),
      initialValue:
          distinctCategoryNames.contains(productState.selectedCategory)
              ? productState.selectedCategory
              : null,
      decoration: inputDec(
        hint: 'All Categories',
        icon: Icons.category_outlined,
      ),
      dropdownColor: isDark ? const Color(0xFF141A17) : Colors.white,
      items: [
        const DropdownMenuItem(
          value: null,
          child: Text('All Categories', overflow: TextOverflow.ellipsis),
        ),
        ...distinctCategoryNames.map((name) => DropdownMenuItem(
              value: name,
              child: Text(name, overflow: TextOverflow.ellipsis),
            )),
      ],
      onChanged: (val) {
        setState(() => _subcategory = '');
        if (val == null || val.isEmpty) {
          context.read<ProductBloc>().add(const LoadProductsPage(
                page: 1,
                clearCategoryId: true,
                clearCategoryName: true,
              ));
          return;
        }
        final matched = categoryState.categories
            .where((c) => c.name.trim() == val.trim())
            .firstOrNull;
        context.read<ProductBloc>().add(LoadProductsPage(
              page: 1,
              categoryId: matched?.id,
              clearCategoryId: matched == null,
              categoryName: val,
            ));
      },
    );

    final subCategoryOptions = <String, String>{
      '': 'All Sub-categories',
      for (final category in categoryState.categories)
        if (productState.selectedCategory == null ||
            category.name.trim() == productState.selectedCategory)
          for (final child in category.subCategories)
            child.id: productState.selectedCategory == null
                ? '${category.name} / ${child.name}'
                : child.name,
    };

    final subCategoryDropdown = _styledFilterDropdown(
      key: ValueKey(productState.selectedCategory),
      value: _subcategory,
      options: subCategoryOptions,
      icon: Icons.account_tree_outlined,
      decoration: inputDec(
        hint: 'All Sub-categories',
        icon: Icons.account_tree_outlined,
      ),
      onChanged: (value) {
        setState(() => _subcategory = value);
        if (value.isEmpty) {
          final parent = categoryState.categories
              .where((c) => c.name.trim() == productState.selectedCategory)
              .firstOrNull;
          context.read<ProductBloc>().add(LoadProductsPage(
                page: 1,
                categoryId: parent?.id,
                clearCategoryId: parent == null,
              ));
        } else {
          context.read<ProductBloc>().add(LoadProductsPage(
                page: 1,
                categoryId: value,
              ));
        }
      },
    );

    final availabilityDropdown = _styledFilterDropdown(
      value: productState.availabilityFilter,
      options: const {
        '': 'All Availability',
        'IN_STOCK': 'In Stock',
        'LOW_STOCK': 'Low Stock',
        'OUT_OF_STOCK': 'Not in Stock',
      },
      icon: Icons.inventory_outlined,
      decoration: inputDec(
        hint: 'All Availability',
        icon: Icons.inventory_outlined,
      ),
      onChanged: (value) => context.read<ProductBloc>().add(LoadProductsPage(
            page: 1,
            availabilityFilter: value,
            clearAvailabilityFilter: value.isEmpty,
          )),
    );

    final statusDropdown = _styledFilterDropdown(
      value: productState.statusFilter,
      options: const {
        'ALL': 'All Statuses',
        'ACTIVE': 'Active',
        'INACTIVE': 'Inactive',
        'DRAFT': 'Draft',
      },
      icon: Icons.flag_outlined,
      decoration: inputDec(
        hint: 'All Statuses',
        icon: Icons.flag_outlined,
      ),
      onChanged: (value) => context.read<ProductBloc>().add(LoadProductsPage(
            page: 1,
            statusFilter: value,
          )),
    );

    final featuredDropdown = _styledFilterDropdown(
      value: productState.featuredFilter == null
          ? ''
          : productState.featuredFilter!
              ? 'true'
              : 'false',
      options: const {
        '': 'All Products',
        'true': 'Featured Only',
        'false': 'Non-featured',
      },
      icon: Icons.star_outline_rounded,
      decoration: inputDec(
        hint: 'All Products',
        icon: Icons.star_outline_rounded,
      ),
      onChanged: (value) => context.read<ProductBloc>().add(LoadProductsPage(
            page: 1,
            featuredFilter: value.isEmpty ? null : value == 'true',
            clearFeaturedFilter: value.isEmpty,
          )),
    );

    final includeDeletedChip = FilterChip(
      showCheckmark: false,
      elevation: 0,
      pressElevation: 0,
      surfaceTintColor: Colors.transparent,
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      shape: const StadiumBorder(),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      labelPadding: EdgeInsets.zero,
      label: Text(
        'Show deleted',
        style: GoogleFonts.plusJakartaSans(
          fontSize: 12,
          fontWeight:
              productState.includeDeleted ? FontWeight.w700 : FontWeight.w600,
          color: productState.includeDeleted ? Colors.white : sem.textSecondary,
        ),
      ),
      selected: productState.includeDeleted,
      selectedColor: scheme.primary,
      backgroundColor: sem.surfaceSubtle,
      side: BorderSide(
        color: productState.includeDeleted ? scheme.primary : sem.borderSubtle,
      ),
      onSelected: (selected) => context
          .read<ProductBloc>()
          .add(LoadProductsPage(page: 1, includeDeleted: selected)),
    );

    final hasActiveFilters = _hasActiveFilters(productState);

    final resetButton = TextButton.icon(
      onPressed: _resetAllFilters,
      icon: const Icon(Icons.restart_alt_rounded, size: 16),
      label: const Text('Reset'),
    );

    return Container(
      padding: EdgeInsets.all(isMobile ? 10 : 12),
      decoration: BoxDecoration(
        color: sem.surfaceElevated,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: sem.borderSubtle),
      ),
      child: isMobile
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                searchField,
                const SizedBox(height: 8),
                categoryDropdown,
                const SizedBox(height: 8),
                subCategoryDropdown,
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(child: availabilityDropdown),
                    const SizedBox(width: 8),
                    Expanded(child: featuredDropdown),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(child: statusDropdown),
                    const SizedBox(width: 8),
                    includeDeletedChip,
                  ],
                ),
                if (hasActiveFilters) ...[
                  const SizedBox(height: 6),
                  Align(
                    alignment: Alignment.centerRight,
                    child: resetButton,
                  ),
                ],
              ],
            )
          : Wrap(
              spacing: 10,
              runSpacing: 10,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                SizedBox(width: 280, child: searchField),
                SizedBox(width: 185, child: categoryDropdown),
                SizedBox(width: 185, child: subCategoryDropdown),
                SizedBox(width: 155, child: statusDropdown),
                SizedBox(width: 160, child: availabilityDropdown),
                SizedBox(width: 160, child: featuredDropdown),
                includeDeletedChip,
                if (hasActiveFilters) resetButton,
              ],
            ),
    );
  }

  bool _hasActiveFilters(ProductState productState) {
    return _searchController.text.isNotEmpty ||
        productState.selectedCategory != null ||
        productState.selectedCategoryId != null ||
        _subcategory.isNotEmpty ||
        productState.statusFilter != 'ALL' ||
        productState.availabilityFilter.isNotEmpty ||
        productState.featuredFilter != null ||
        productState.includeDeleted;
  }

  void _resetAllFilters() {
    _searchDebounce?.cancel();
    _searchController.clear();
    setState(() => _subcategory = '');
    context.read<ProductBloc>().add(const LoadProductsPage(
          page: 1,
          search: '',
          clearCategoryId: true,
          clearCategoryName: true,
          clearCollectionId: true,
          statusFilter: 'ALL',
          clearAvailabilityFilter: true,
          clearFeaturedFilter: true,
          includeDeleted: false,
        ));
  }

  Widget _buildCategoryFilterStrip({
    required BuildContext context,
    required AppSemanticColors sem,
    required Color primary,
    required List<String> distinctCategoryNames,
    required ProductState productState,
    required CategoryState categoryState,
  }) {
    final options = ['All', ...distinctCategoryNames];
    final selectedCat = productState.selectedCategory ?? 'All';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: sem.surfaceElevated,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: sem.borderSubtle),
      ),
      child: Row(
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.filter_list_rounded, size: 14, color: sem.textMuted),
              const SizedBox(width: 6),
              Text(
                'By Category',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.2,
                  color: sem.textMuted,
                ),
              ),
            ],
          ),
          Container(
            width: 1,
            height: 18,
            margin: const EdgeInsets.symmetric(horizontal: 10),
            color: sem.borderSubtle,
          ),
          Expanded(
            child: Listener(
              onPointerSignal: (event) {
                if (event is PointerScrollEvent &&
                    _categoryStripController.hasClients) {
                  final delta = event.scrollDelta.dx != 0
                      ? event.scrollDelta.dx
                      : event.scrollDelta.dy;
                  final target = (_categoryStripController.offset + delta)
                      .clamp(
                          0.0,
                          _categoryStripController
                              .position.maxScrollExtent);
                  _categoryStripController.jumpTo(target);
                }
              },
              child: ScrollConfiguration(
                behavior: ScrollConfiguration.of(context).copyWith(
                  dragDevices: {
                    PointerDeviceKind.touch,
                    PointerDeviceKind.mouse,
                    PointerDeviceKind.trackpad,
                  },
                ),
                child: SingleChildScrollView(
                  controller: _categoryStripController,
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: Row(
                    children: options.map((cat) {
                      final isSelected = selectedCat == cat;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          showCheckmark: false,
                          elevation: 0,
                          pressElevation: 0,
                          surfaceTintColor: Colors.transparent,
                          materialTapTargetSize:
                              MaterialTapTargetSize.shrinkWrap,
                          shape: const StadiumBorder(),
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          labelPadding: EdgeInsets.zero,
                          label: Text(
                            cat,
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12,
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w600,
                              color:
                                  isSelected ? Colors.white : sem.textSecondary,
                            ),
                          ),
                          selected: isSelected,
                          selectedColor: primary,
                          backgroundColor: sem.surfaceSubtle,
                          side: BorderSide(
                            color: isSelected ? primary : sem.borderSubtle,
                          ),
                          onSelected: (_) {
                            setState(() => _subcategory = '');
                            if (cat == 'All') {
                              context.read<ProductBloc>().add(
                                    const LoadProductsPage(
                                      page: 1,
                                      clearCategoryId: true,
                                      clearCategoryName: true,
                                    ),
                                  );
                            } else {
                              final matched = categoryState.categories
                                  .where((c) => c.name.trim() == cat.trim())
                                  .firstOrNull;
                              context.read<ProductBloc>().add(
                                    LoadProductsPage(
                                      page: 1,
                                      categoryId: matched?.id,
                                      clearCategoryId: matched == null,
                                      categoryName: cat,
                                    ),
                                  );
                            }
                          },
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActiveFilterBanner({
    required BuildContext context,
    required AppSemanticColors sem,
    required ProductState productState,
    required int totalItems,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: sem.info.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: sem.info.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Icon(Icons.filter_alt_rounded, size: 16, color: sem.info),
          const SizedBox(width: 8),
          Expanded(
            child: Text.rich(
              TextSpan(
                text: 'Active Filters: ',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: sem.textSecondary,
                ),
                children: [
                  if (productState.selectedCategory != null)
                    TextSpan(
                      text: 'Category: ${productState.selectedCategory} • ',
                      style: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.w700,
                        color: sem.textPrimary,
                      ),
                    ),
                  if (productState.selectedSubCategory != null)
                    TextSpan(
                      text:
                          'Sub-Category: ${productState.selectedSubCategory} • ',
                      style: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.w700,
                        color: sem.textPrimary,
                      ),
                    ),
                  if (productState.statusFilter != 'ALL')
                    TextSpan(
                      text: 'Status: ${productState.statusFilter} • ',
                      style: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.w700,
                        color: sem.textPrimary,
                      ),
                    ),
                  if (productState.availabilityFilter.isNotEmpty)
                    TextSpan(
                      text:
                          'Availability: ${productState.availabilityFilter} • ',
                      style: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.w700,
                        color: sem.textPrimary,
                      ),
                    ),
                  if (productState.featuredFilter != null)
                    TextSpan(
                      text:
                          '${productState.featuredFilter! ? 'Featured' : 'Non-featured'} • ',
                      style: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.w700,
                        color: sem.textPrimary,
                      ),
                    ),
                  if (_searchController.text.isNotEmpty)
                    TextSpan(
                      text: 'Query: "${_searchController.text}" • ',
                      style: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.w700,
                        color: sem.textPrimary,
                      ),
                    ),
                  TextSpan(
                    text: '($totalItems products found)',
                    style: GoogleFonts.plusJakartaSans(
                      color: sem.info,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
          InkWell(
            onTap: _resetAllFilters,
            borderRadius: BorderRadius.circular(6),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.close_rounded, size: 14, color: sem.info),
                  const SizedBox(width: 4),
                  Text(
                    'Reset Filters',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: sem.info,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _styledFilterDropdown({
    Key? key,
    required String value,
    required Map<String, String> options,
    required IconData icon,
    required InputDecoration decoration,
    required ValueChanged<String> onChanged,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final selected = options.containsKey(value) ? value : '';
    return DropdownButtonFormField<String>(
      key: key,
      initialValue: selected,
      isExpanded: true,
      icon: Icon(Icons.keyboard_arrow_down_rounded,
          size: 18, color: scheme.onSurfaceVariant),
      style: TextStyle(
        fontSize: 12.5,
        fontWeight: FontWeight.w600,
        color: scheme.onSurface,
      ),
      decoration: decoration,
      items: options.entries
          .map((e) => DropdownMenuItem(
                value: e.key,
                child: Text(e.value, overflow: TextOverflow.ellipsis),
              ))
          .toList(),
      onChanged: (v) {
        if (v != null) onChanged(v);
      },
    );
  }

  Widget _buildAvailabilityBadge(ProductModel prod) {
    final sem = AppSemanticColors.of(context);
    final availableStock = prod.variants
        .where((v) => v.isActive)
        .fold<int>(0, (total, v) => total + v.inventoryQuantity);
    final isInStock = availableStock > 0;
    final isLowStock = availableStock > 0 && availableStock < 10;

    final Color color;
    final String label;
    if (!isInStock) {
      color = sem.danger;
      label = 'Out of stock';
    } else if (isLowStock) {
      color = sem.warning;
      label = 'Low · ${AppFormatters.formatNumber(availableStock)}';
    } else {
      color = sem.success;
      label = 'In stock · ${AppFormatters.formatNumber(availableStock)}';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: color.withValues(alpha: 0.28),
          width: 0.8,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: color,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileProductList({
    required List<ProductModel> pagedProducts,
    required bool isLoading,
    required bool isDark,
    required Color primary,
    required List<dynamic> categories,
  }) {
    final scheme = Theme.of(context).colorScheme;
    if (isLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 40),
        child: Center(child: CircularProgressIndicator()),
      );
    }
    if (pagedProducts.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 36),
        child: Center(
          child: Text(
            'No products match your filters.',
            style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
          ),
        ),
      );
    }

    return Column(
      children: pagedProducts.map((prod) {
        final categoryName = prod.resolveCategoryName(categories.cast());

        return InkWell(
          onTap: () => _showProductDetailsModal(prod),
          borderRadius: BorderRadius.circular(12),
          child: Container(
            margin: const EdgeInsets.only(bottom: 10),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: scheme.surface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: Theme.of(context).dividerColor.withValues(alpha: .18),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    ImagePreview(
                      url: prod.images.isNotEmpty ? prod.images.first : null,
                      width: 48,
                      height: 48,
                      borderRadius: 8,
                      enableEnlarge: true,
                      title: prod.title,
                      subtitle: categoryName.isNotEmpty ? categoryName : null,
                      images: prod.images,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            prod.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            [
                              if (categoryName.isNotEmpty) categoryName,
                              if (prod.brand.isNotEmpty) prod.brand,
                            ].join(' · '),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    prod.status == 'active'
                        ? StatusBadge.success('Active')
                        : prod.status == 'draft'
                            ? StatusBadge.warning('Draft')
                            : StatusBadge.neutral('Archived'),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '₹${prod.price.toStringAsFixed(0)}',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: isDark
                                ? const Color(0xFF34D399)
                                : const Color(0xFF059669),
                          ),
                        ),
                        if (prod.mrp > prod.price) ...[
                          const SizedBox(width: 5),
                          Text(
                            '₹${prod.mrp.toStringAsFixed(0)}',
                            style: TextStyle(
                              fontSize: 11,
                              decoration: TextDecoration.lineThrough,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 7, vertical: 3),
                      decoration: BoxDecoration(
                        color: scheme.onSurface.withValues(alpha: .06),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        prod.variants.length <= 1
                            ? '1 Variant'
                            : '${prod.variants.length} Variants',
                        style: const TextStyle(
                            fontSize: 11, fontWeight: FontWeight.w700),
                      ),
                    ),
                    _buildAvailabilityBadge(prod),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TableActionButton.view(
                      tooltip: 'View Details',
                      onTap: () => _showProductDetailsModal(prod),
                    ),
                    const SizedBox(width: 6),
                    TableActionButton.edit(
                      tooltip: 'Edit Product',
                      color: primary,
                      onTap: () =>
                          _showAddEditProductModal(existingProduct: prod),
                    ),
                    const SizedBox(width: 6),
                    TableActionButton.delete(
                      tooltip: 'Delete Product',
                      onTap: () => _confirmDeleteProduct(prod),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}

class _VariantsHoverBadge extends StatefulWidget {
  final List<ProductVariant> variants;
  final VoidCallback? onTap;

  const _VariantsHoverBadge({
    required this.variants,
    this.onTap,
  });

  @override
  State<_VariantsHoverBadge> createState() => _VariantsHoverBadgeState();
}

class _VariantsHoverBadgeState extends State<_VariantsHoverBadge> {
  final LayerLink _layerLink = LayerLink();
  OverlayEntry? _overlayEntry;
  Timer? _hideTimer;
  bool _triggerHovered = false;
  bool _menuHovered = false;

  @override
  void dispose() {
    _hideTimer?.cancel();
    _removeOverlay();
    super.dispose();
  }

  void _scheduleHide() {
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(milliseconds: 120), () {
      if (!_triggerHovered && !_menuHovered) {
        _removeOverlay();
      }
    });
  }

  void _showOverlay() {
    _hideTimer?.cancel();
    if (_overlayEntry != null || widget.variants.isEmpty) return;

    final overlay = Overlay.of(context);
    final renderBox = context.findRenderObject() as RenderBox?;
    final size = renderBox?.size ?? const Size(90, 24);
    final pos = renderBox?.localToGlobal(Offset.zero) ?? Offset.zero;
    final screenHeight = MediaQuery.of(context).size.height;
    final estimatedHeight =
        (widget.variants.length * 46.0 + 44.0).clamp(90.0, 290.0);
    final openUpwards = pos.dy + size.height + estimatedHeight + 16 > screenHeight &&
        pos.dy > estimatedHeight + 16;

    _overlayEntry = OverlayEntry(
      builder: (overlayCtx) {
        final sem = AppSemanticColors.of(overlayCtx);
        final primary = Theme.of(overlayCtx).colorScheme.primary;
        final isDark = Theme.of(overlayCtx).brightness == Brightness.dark;
        final activeCount = widget.variants.where((v) => v.isActive).length;

        return Positioned(
          width: 316,
          child: CompositedTransformFollower(
            link: _layerLink,
            showWhenUnlinked: false,
            targetAnchor:
                openUpwards ? Alignment.topLeft : Alignment.bottomLeft,
            followerAnchor:
                openUpwards ? Alignment.bottomLeft : Alignment.topLeft,
            offset: Offset(0, openUpwards ? -6 : 6),
            child: MouseRegion(
              onEnter: (_) {
                _menuHovered = true;
                _hideTimer?.cancel();
              },
              onExit: (_) {
                _menuHovered = false;
                _scheduleHide();
              },
              child: Material(
                color: Colors.transparent,
                child: Container(
                  constraints: const BoxConstraints(maxHeight: 290),
                  decoration: BoxDecoration(
                    color: sem.surfaceElevated,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(color: sem.borderSubtle),
                    boxShadow: [
                      BoxShadow(
                        color:
                            Colors.black.withValues(alpha: isDark ? 0.45 : 0.12),
                        blurRadius: 18,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 8),
                        decoration: BoxDecoration(
                          color: sem.surfaceSubtle,
                          border: Border(
                            bottom: BorderSide(color: sem.borderSubtle),
                          ),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${widget.variants.length} ${widget.variants.length == 1 ? 'Variant' : 'Variants'}',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: sem.textPrimary,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: primary.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                '$activeCount active',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  color: primary,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Flexible(
                        child: ListView.separated(
                          shrinkWrap: true,
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          itemCount: widget.variants.length,
                          separatorBuilder: (_, __) => Divider(
                            height: 1,
                            thickness: 0.7,
                            color: sem.borderSubtle,
                          ),
                          itemBuilder: (_, idx) {
                            final v = widget.variants[idx];
                            final stockColor = !v.isActive
                                ? sem.textMuted
                                : v.inventoryQuantity <= 0
                                    ? sem.danger
                                    : v.inventoryQuantity < 10
                                        ? sem.warning
                                        : sem.success;

                            return Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 7),
                              child: Row(
                                children: [
                                  Container(
                                    width: 6,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      color: stockColor,
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Row(
                                          children: [
                                            Flexible(
                                              child: Text(
                                                v.title,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style:
                                                    GoogleFonts.plusJakartaSans(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w600,
                                                  color: v.isActive
                                                      ? sem.textPrimary
                                                      : sem.textMuted,
                                                ),
                                              ),
                                            ),
                                            if (v.isDefault) ...[
                                              const SizedBox(width: 5),
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 4,
                                                        vertical: 1),
                                                decoration: BoxDecoration(
                                                  color: sem.surfaceSubtle,
                                                  borderRadius:
                                                      BorderRadius.circular(3),
                                                  border: Border.all(
                                                      color: sem.borderSubtle),
                                                ),
                                                child: Text(
                                                  'Default',
                                                  style: GoogleFonts
                                                      .plusJakartaSans(
                                                    fontSize: 9,
                                                    fontWeight: FontWeight.w700,
                                                    color: sem.textMuted,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ],
                                        ),
                                        const SizedBox(height: 1),
                                        Text(
                                          !v.isActive
                                              ? 'Inactive'
                                              : v.inventoryQuantity <= 0
                                                  ? 'Out of stock'
                                                  : '${AppFormatters.formatNumber(v.inventoryQuantity)} in stock',
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w500,
                                            color: stockColor,
                                            fontFeatures: const [
                                              FontFeature.tabularFigures()
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.end,
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        '₹${v.price.toStringAsFixed(0)}',
                                        style: GoogleFonts.plusJakartaSans(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: sem.textPrimary,
                                          fontFeatures: const [
                                            FontFeature.tabularFigures()
                                          ],
                                        ),
                                      ),
                                      if (v.mrp > v.price)
                                        Text(
                                          '₹${v.mrp.toStringAsFixed(0)}',
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 10,
                                            decoration:
                                                TextDecoration.lineThrough,
                                            color: sem.textMuted,
                                            fontFeatures: const [
                                              FontFeature.tabularFigures()
                                            ],
                                          ),
                                        ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );

    overlay.insert(_overlayEntry!);
    if (mounted) setState(() {});
  }

  void _removeOverlay() {
    _overlayEntry?.remove();
    _overlayEntry = null;
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final sem = AppSemanticColors.of(context);
    final primary = Theme.of(context).colorScheme.primary;
    final isOpen = _overlayEntry != null;
    final label = widget.variants.length <= 1
        ? '${widget.variants.isEmpty ? 0 : 1} variant'
        : '${widget.variants.length} variants';

    return CompositedTransformTarget(
      link: _layerLink,
      child: MouseRegion(
        cursor: widget.variants.isNotEmpty
            ? SystemMouseCursors.click
            : MouseCursor.defer,
        onEnter: (_) {
          _triggerHovered = true;
          _showOverlay();
        },
        onExit: (_) {
          _triggerHovered = false;
          _scheduleHide();
        },
        child: InkWell(
          onTap: widget.onTap,
          borderRadius: BorderRadius.circular(5),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 140),
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
            decoration: BoxDecoration(
              color: isOpen
                  ? primary.withValues(alpha: 0.1)
                  : sem.surfaceSubtle,
              borderRadius: BorderRadius.circular(5),
              border: Border.all(
                color: isOpen
                    ? primary.withValues(alpha: 0.45)
                    : sem.borderSubtle,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: isOpen ? primary : sem.textPrimary,
                  ),
                ),
                if (widget.variants.isNotEmpty) ...[
                  const SizedBox(width: 2),
                  Icon(
                    isOpen
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    size: 13,
                    color: isOpen ? primary : sem.textMuted,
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


