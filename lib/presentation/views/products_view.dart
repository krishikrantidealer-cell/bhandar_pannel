import 'home_sections_view.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../core/utils/formatters.dart';
import '../../data/repositories/bhandar_repository.dart';
import '../widgets/featured_layout_dialog.dart';
import '../../logic/products/product_bloc.dart';
import '../../logic/products/product_event.dart';
import '../../logic/products/product_state.dart';
import '../../logic/categories/category_bloc.dart';
import '../../logic/categories/category_state.dart';
import '../../logic/collections/collection_bloc.dart';
import '../../logic/collections/collection_state.dart';
import '../../logic/banners/banner_bloc.dart';
import '../../logic/banners/banner_state.dart';
import '../../logic/theme/theme_bloc.dart';
import '../../logic/theme/theme_state.dart';
import '../../models/product_model.dart';
import '../widgets/custom_table.dart';
import '../widgets/status_badge.dart';
import '../widgets/image_preview.dart';
import 'categories_view.dart';
import 'collections_view.dart';
import 'banners_view.dart';

class ProductsView extends StatefulWidget {
  final int initialTabIndex;
  const ProductsView({super.key, this.initialTabIndex = 0});

  @override
  State<ProductsView> createState() => _ProductsViewState();
}

class _ProductsViewState extends State<ProductsView>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(
      length: 5,
      vsync: this,
      initialIndex: widget.initialTabIndex.clamp(0, 3),
    );
    _tabController.addListener(() {
      setState(() {});
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return BlocBuilder<ThemeBloc, ThemeState>(
      builder: (context, themeState) {
        return BlocBuilder<CategoryBloc, CategoryState>(
          builder: (context, categoryState) {
            return BlocBuilder<ProductBloc, ProductState>(
              builder: (context, productState) {
                return BlocBuilder<CollectionBloc, CollectionState>(
                  builder: (context, collectionState) {
                    return BlocBuilder<BannerBloc, BannerState>(
                      builder: (context, bannerState) {
                        final productCount = productState.allProducts.length;
                        final productCountBadge =
                            productState.status == ProductStatus.failure
                                ? '!'
                                : productState.isLoading
                                    ? '…'
                                    : '$productCount';
                        final categoryCount = categoryState.categories.length;
                        final collectionCount =
                            collectionState.collections.length;
                        final bannerCount = bannerState.banners.length;

                        return Scaffold(
                          backgroundColor: Colors.transparent,
                          body: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (productState.status == ProductStatus.failure)
                                MaterialBanner(
                                  content: const Text(
                                      'Products could not be loaded. Check the backend connection and try again.'),
                                  leading: const Icon(Icons.cloud_off_outlined),
                                  actions: [
                                    TextButton(
                                      onPressed: () => context
                                          .read<ProductBloc>()
                                          .add(const LoadProducts()),
                                      child: const Text('Retry'),
                                    ),
                                  ],
                                ),
                              // Top Sub-Navigation Tab Bar with Smooth Hover Animations
                              Container(
                                height: 52,
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? const Color(0xFF0B0F0D)
                                      : Colors.white,
                                  border: Border(
                                    bottom: BorderSide(
                                      color: isDark
                                          ? const Color(0xFF141A17)
                                          : const Color(0xFFE2E8F0),
                                      width: 1,
                                    ),
                                  ),
                                ),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 14, vertical: 6),
                                child: SingleChildScrollView(
                                  scrollDirection: Axis.horizontal,
                                  child: Row(
                                    children: [
                                      _HoverableTabButton(
                                        icon: Icons.inventory_2_outlined,
                                        title: 'Products',
                                        count: productCountBadge,
                                        isSelected: _tabController.index == 0,
                                        isDark: isDark,
                                        onTap: () =>
                                            _tabController.animateTo(0),
                                      ),
                                      const SizedBox(width: 6),
                                      _HoverableTabButton(
                                        icon: Icons.category_outlined,
                                        title: 'Categories',
                                        count: '$categoryCount',
                                        isSelected: _tabController.index == 1,
                                        isDark: isDark,
                                        onTap: () =>
                                            _tabController.animateTo(1),
                                      ),
                                      const SizedBox(width: 6),
                                      _HoverableTabButton(
                                        icon:
                                            Icons.collections_bookmark_outlined,
                                        title: 'Collections & Crops',
                                        count: '$collectionCount',
                                        isSelected: _tabController.index == 2,
                                        isDark: isDark,
                                        onTap: () =>
                                            _tabController.animateTo(2),
                                      ),
                                      const SizedBox(width: 6),
                                      _HoverableTabButton(
                                        icon: Icons.view_carousel_outlined,
                                        title: 'Banners & Promotions',
                                        count: '$bannerCount',
                                        isSelected: _tabController.index == 3,
                                        isDark: isDark,
                                        onTap: () =>
                                            _tabController.animateTo(3),
                                      ),
                                      const SizedBox(width: 6),
                                      _HoverableTabButton(
                                        icon: Icons.view_agenda_outlined,
                                        title: 'Homepage Sections',
                                        count: '',
                                        isSelected: _tabController.index == 4,
                                        isDark: isDark,
                                        onTap: () => _tabController.animateTo(4),
                                      ),
                                    ],
                                  ),
                                ),
                              ),

                              // Tab Views Content
                              Expanded(
                                child: TabBarView(
                                  controller: _tabController,
                                  children: const [
                                    // 1. Products Tab (Preserved state with AutomaticKeepAlive)
                                    _ProductCatalogTab(),

                                    // 2. Categories Tab
                                    CategoriesView(isEmbedded: true),

                                    // 3. Collection Tab
                                    CollectionsView(isEmbedded: true),

                                    // 4. Banners Tab
                                    BannersView(isEmbedded: true),
                                    HomeSectionsView(),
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
          },
        );
      },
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

    return BlocBuilder<ThemeBloc, ThemeState>(
      builder: (context, themeState) {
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

                // Compute deduplicated categories based on category selection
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
                    final theme = Theme.of(context);
                    final scheme = theme.colorScheme;

                    return SingleChildScrollView(
                      padding: EdgeInsets.all(isMobile ? 12 : 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // 0. Master Catalog Header
                          _buildCatalogHeader(
                            context: context,
                            isMobile: isMobile,
                            isDark: isDark,
                            primary: themeState.currentPalette.primary,
                            totalProducts: totalItems,
                          ),
                          const SizedBox(height: 12),

                          // 1. Unified Responsive Filter Toolbar
                          _buildFilterToolbar(
                            context: context,
                            isMobile: isMobile,
                            isDark: isDark,
                            scheme: scheme,
                            distinctCategoryNames: distinctCategoryNames,
                            productState: productState,
                            categoryState: categoryState,
                          ),
                          const SizedBox(height: 12),

                          // 2. Products Catalog (Cards on Mobile, Table on Desktop)
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeInOutCubic,
                            decoration: BoxDecoration(
                              color: isDark
                                  ? themeState.currentPalette.surfaceDark
                                  : themeState.currentPalette.surfaceLight,
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isDark
                                    ? const Color(0xFF222C27)
                                    : const Color(0xFFE2E8F0),
                                width: 1,
                              ),
                            ),
                            child: Padding(
                              padding: EdgeInsets.all(isMobile ? 10 : 14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 6,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    alignment: WrapAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Product Catalog ($totalItems Products)',
                                        style: TextStyle(
                                          fontSize: 14,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: -0.2,
                                          color: isDark
                                              ? const Color(0xFFF8FAFC)
                                              : const Color(0xFF0F172A),
                                        ),
                                      ),
                                      if (productState.selectedCategory !=
                                              null ||
                                          productState.selectedSubCategory !=
                                              null)
                                        Wrap(
                                          spacing: 6,
                                          runSpacing: 4,
                                          children: [
                                            if (productState.selectedCategory !=
                                                null)
                                              Chip(
                                                visualDensity:
                                                    VisualDensity.compact,
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 6),
                                                label: Text(
                                                  'Category: ${productState.selectedCategory}',
                                                  style: const TextStyle(
                                                      fontSize: 11.5,
                                                      fontWeight:
                                                          FontWeight.w600),
                                                ),
                                                onDeleted: () {
                                                  setState(
                                                      () => _subcategory = '');
                                                  context
                                                      .read<ProductBloc>()
                                                      .add(
                                                          const LoadProductsPage(
                                                        page: 1,
                                                        clearCategoryId: true,
                                                        clearCategoryName: true,
                                                      ));
                                                },
                                              ),
                                            if (productState
                                                    .selectedSubCategory !=
                                                null)
                                              Chip(
                                                visualDensity:
                                                    VisualDensity.compact,
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 6),
                                                label: Text(
                                                  'Sub-Category: ${productState.selectedSubCategory}',
                                                  style: const TextStyle(
                                                      fontSize: 11.5,
                                                      fontWeight:
                                                          FontWeight.w600),
                                                ),
                                                onDeleted: () {
                                                  setState(
                                                      () => _subcategory = '');
                                                  context.read<ProductBloc>().add(
                                                      const FilterProductsBySubCategory(
                                                          null));
                                                },
                                              ),
                                          ],
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  if (isCompactTable)
                                    _buildMobileProductList(
                                      pagedProducts: pagedProducts,
                                      isLoading: productState.isLoading,
                                      isDark: isDark,
                                      primary:
                                          themeState.currentPalette.primary,
                                      categories: categoryState.categories,
                                    )
                                  else
                                    CustomTable(
                                      minWidth: 1160,
                                      isLoading: productState.isLoading,
                                      loadingRowCount: 8,
                                      columns: const [
                                        TableColumnDef(
                                            label: 'Image', width: 50),
                                        TableColumnDef(
                                            label: 'Product-Title', flex: 3),
                                        TableColumnDef(
                                            label: 'Category', flex: 2),
                                        TableColumnDef(label: 'Price', flex: 2),
                                        TableColumnDef(
                                            label: 'Variants', width: 132),
                                        TableColumnDef(
                                            label: 'Brand', width: 230),
                                        TableColumnDef(
                                            label: 'Availability', width: 150),
                                        TableColumnDef(
                                            label: 'Status', flex: 1),
                                        TableColumnDef(
                                            label: 'Actions',
                                            width: 105,
                                            alignment: Alignment.centerRight),
                                      ],
                                      rows: pagedProducts.map((prod) {
                                        final categoryName =
                                            prod.resolveCategoryName(
                                                categoryState.categories);

                                        return [
                                          // Image (Click to enlarge)
                                          ImagePreview(
                                            url: prod.images.isNotEmpty
                                                ? prod.images.first
                                                : null,
                                            width: 36,
                                            height: 36,
                                            borderRadius: 6,
                                            enableEnlarge: true,
                                            title: prod.title,
                                            subtitle: categoryName.isNotEmpty
                                                ? categoryName
                                                : null,
                                            images: prod.images,
                                          ),

                                          // Title (Clickable)
                                          InkWell(
                                            onTap: () =>
                                                _showProductDetailsModal(prod),
                                            borderRadius:
                                                BorderRadius.circular(4),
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
                                                        style: TextStyle(
                                                          fontWeight:
                                                              FontWeight.w700,
                                                          fontSize: 13,
                                                          color: isDark
                                                              ? const Color(
                                                                  0xFFF8FAFC)
                                                              : const Color(
                                                                  0xFF0F172A),
                                                        ),
                                                        maxLines: 2,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                      ),
                                                    ),
                                                    if (prod.buy1get1) ...[
                                                      const SizedBox(width: 4),
                                                      Container(
                                                        padding:
                                                            const EdgeInsets
                                                                .symmetric(
                                                                horizontal: 5,
                                                                vertical: 1),
                                                        decoration:
                                                            BoxDecoration(
                                                          color: const Color(
                                                                  0xFFEF4444)
                                                              .withValues(
                                                                  alpha: 0.12),
                                                          borderRadius:
                                                              BorderRadius
                                                                  .circular(3),
                                                          border: Border.all(
                                                            color: const Color(
                                                                    0xFFEF4444)
                                                                .withValues(
                                                                    alpha: 0.4),
                                                            width: 0.8,
                                                          ),
                                                        ),
                                                        child: const Text(
                                                          '1+1 Free',
                                                          style: TextStyle(
                                                            fontSize: 9.5,
                                                            fontWeight:
                                                                FontWeight.w800,
                                                            color: Color(
                                                                0xFFEF4444),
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
                                                            top: 1),
                                                    child: Text(
                                                      'Option: ${prod.sku!}',
                                                      style: TextStyle(
                                                        fontSize: 11,
                                                        fontWeight:
                                                            FontWeight.w500,
                                                        color: isDark
                                                            ? const Color(
                                                                0xFFCBD5E1)
                                                            : const Color(
                                                                0xFF475569),
                                                      ),
                                                    ),
                                                  ),
                                              ],
                                            ),
                                          ),

                                          // Category
                                          Align(
                                            alignment: Alignment.centerLeft,
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Container(
                                                  padding: const EdgeInsets
                                                      .symmetric(
                                                      horizontal: 7,
                                                      vertical: 3),
                                                  decoration: BoxDecoration(
                                                    color:
                                                        const Color(0xFF059669)
                                                            .withValues(
                                                                alpha: 0.12),
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            4),
                                                    border: Border.all(
                                                      color: const Color(
                                                              0xFF059669)
                                                          .withValues(
                                                              alpha: 0.3),
                                                      width: 0.8,
                                                    ),
                                                  ),
                                                  child: Row(
                                                    mainAxisSize:
                                                        MainAxisSize.min,
                                                    children: [
                                                      const Icon(
                                                          Icons
                                                              .category_rounded,
                                                          size: 11,
                                                          color: Color(
                                                              0xFF059669)),
                                                      const SizedBox(width: 4),
                                                      Flexible(
                                                        child: Text(
                                                          categoryName,
                                                          style:
                                                              const TextStyle(
                                                            fontSize: 11.5,
                                                            fontWeight:
                                                                FontWeight.w700,
                                                            color: Color(
                                                                0xFF059669),
                                                          ),
                                                          maxLines: 1,
                                                          overflow: TextOverflow
                                                              .ellipsis,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),

                                          // Price & MRP
                                          Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Text(
                                                    '₹${prod.price.toStringAsFixed(0)}',
                                                    style: TextStyle(
                                                      fontSize: 13,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                      color: isDark
                                                          ? const Color(
                                                              0xFF34D399)
                                                          : const Color(
                                                              0xFF059669),
                                                    ),
                                                  ),
                                                  if (prod.mrp >
                                                      prod.price) ...[
                                                    const SizedBox(width: 5),
                                                    Text(
                                                      '₹${prod.mrp.toStringAsFixed(0)}',
                                                      style: TextStyle(
                                                        fontSize: 10.5,
                                                        decoration:
                                                            TextDecoration
                                                                .lineThrough,
                                                        color: isDark
                                                            ? const Color(
                                                                0xFF94A3B8)
                                                            : const Color(
                                                                0xFF94A3B8),
                                                      ),
                                                    ),
                                                  ],
                                                ],
                                              ),
                                            ],
                                          ),

                                          // Variants Count & Preview
                                          Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Container(
                                                padding:
                                                    const EdgeInsets.symmetric(
                                                        horizontal: 6,
                                                        vertical: 2),
                                                decoration: BoxDecoration(
                                                  color: isDark
                                                      ? const Color(0xFF141A17)
                                                      : const Color(0xFFF1F5F9),
                                                  borderRadius:
                                                      BorderRadius.circular(4),
                                                  border: Border.all(
                                                    color: isDark
                                                        ? const Color(
                                                            0xFF222C27)
                                                        : const Color(
                                                            0xFFCBD5E1),
                                                    width: 0.8,
                                                  ),
                                                ),
                                                child: Text(
                                                  prod.variants.length <= 1
                                                      ? '1 Variant'
                                                      : '${prod.variants.length} Variants',
                                                  style: TextStyle(
                                                    fontSize: 11.5,
                                                    fontWeight: FontWeight.w800,
                                                    color: isDark
                                                        ? const Color(
                                                            0xFFF8FAFC)
                                                        : const Color(
                                                            0xFF0F172A),
                                                  ),
                                                ),
                                              ),
                                              if (prod.variants.isNotEmpty &&
                                                  prod.variants.first.title !=
                                                      'Default') ...[
                                                const SizedBox(height: 2),
                                                Text(
                                                  prod.variants
                                                          .map((v) => v.title)
                                                          .take(2)
                                                          .join(', ') +
                                                      (prod.variants.length > 2
                                                          ? '...'
                                                          : ''),
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w500,
                                                    color: isDark
                                                        ? const Color(
                                                            0xFFCBD5E1)
                                                        : const Color(
                                                            0xFF475569),
                                                  ),
                                                  maxLines: 1,
                                                  overflow:
                                                      TextOverflow.ellipsis,
                                                ),
                                              ],
                                            ],
                                          ),

                                          // Brand has its own fixed-width cell so it
                                          // remains visually separate from variants.
                                          Padding(
                                            padding:
                                                const EdgeInsets.only(left: 12),
                                            child: Text(
                                              prod.brand.isEmpty
                                                  ? '—'
                                                  : prod.brand,
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w700,
                                                color: isDark
                                                    ? const Color(0xFFF8FAFC)
                                                    : const Color(0xFF1E293B),
                                              ),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                            ),
                                          ),

                                          // Availability is derived from active variant stock.
                                          _buildAvailabilityBadge(prod),

                                          // Status
                                          prod.isDeleted
                                              ? StatusBadge.danger('Deleted')
                                              : prod.status == 'active'
                                                  ? StatusBadge.success(
                                                      'Active')
                                                  : prod.status == 'draft'
                                                      ? StatusBadge.warning(
                                                          'Draft')
                                                      : StatusBadge.neutral(
                                                          'Archived'),

                                          // Actions
                                          Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              TableActionButton.view(
                                                tooltip: 'View Details',
                                                onTap: () =>
                                                    _showProductDetailsModal(
                                                        prod),
                                              ),
                                              const SizedBox(width: 5),
                                              if (prod.isDeleted)
                                                IconButton(
                                                  tooltip: 'Restore Product',
                                                  icon: const Icon(
                                                      Icons
                                                          .restore_from_trash_rounded,
                                                      size: 18,
                                                      color: Color(0xFF10B981)),
                                                  onPressed: () => context
                                                      .read<ProductBloc>()
                                                      .add(RestoreProductEvent(
                                                          prod.id)),
                                                )
                                              else ...[
                                                TableActionButton.edit(
                                                  tooltip: 'Edit Product',
                                                  color: themeState
                                                      .currentPalette.primary,
                                                  onTap: () =>
                                                      _showAddEditProductModal(
                                                          existingProduct:
                                                              prod),
                                                ),
                                                const SizedBox(width: 5),
                                                TableActionButton.delete(
                                                  tooltip: 'Delete Product',
                                                  onTap: () =>
                                                      _confirmDeleteProduct(
                                                          prod),
                                                ),
                                              ],
                                            ],
                                          ),
                                        ];
                                      }).toList(),
                                    ),

                                  const SizedBox(height: 10),

                                  // Pagination Controls Footer
                                  AnimatedContainer(
                                    duration: const Duration(milliseconds: 350),
                                    curve: Curves.easeInOutCubic,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 10, vertical: 6),
                                    decoration: BoxDecoration(
                                      color: isDark
                                          ? const Color(0xFF0B0F0D)
                                              .withValues(alpha: 0.4)
                                          : const Color(0xFFF8FAFC),
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(
                                        color: isDark
                                            ? const Color(0xFF222C27)
                                            : const Color(0xFFE2E8F0),
                                        width: 0.8,
                                      ),
                                    ),
                                    child: Wrap(
                                      alignment: WrapAlignment.spaceBetween,
                                      runSpacing: 8,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      children: [
                                        // Left: Item counts & Page size selector
                                        Wrap(
                                          spacing: 10,
                                          runSpacing: 6,
                                          crossAxisAlignment:
                                              WrapCrossAlignment.center,
                                          children: [
                                            Text(
                                              totalItems == 0
                                                  ? 'No products found'
                                                  : 'Showing ${startIndex + 1}–$endIndex of $totalItems products',
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                                color: isDark
                                                    ? const Color(0xFFF1F5F9)
                                                    : const Color(0xFF334155),
                                              ),
                                            ),
                                            const SizedBox(width: 14),
                                            Text(
                                              'Rows per page:',
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                                color: isDark
                                                    ? const Color(0xFFF1F5F9)
                                                    : const Color(0xFF334155),
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            DropdownButtonHideUnderline(
                                              child: DropdownButton<int>(
                                                value: [10, 25, 50, 100]
                                                        .contains(pageSize)
                                                    ? pageSize
                                                    : 25,
                                                dropdownColor: isDark
                                                    ? const Color(0xFF141A17)
                                                    : Colors.white,
                                                items: const [
                                                  DropdownMenuItem(
                                                      value: 10,
                                                      child: Text('10',
                                                          style: TextStyle(
                                                              fontSize: 12))),
                                                  DropdownMenuItem(
                                                      value: 25,
                                                      child: Text('25',
                                                          style: TextStyle(
                                                              fontSize: 12))),
                                                  DropdownMenuItem(
                                                      value: 50,
                                                      child: Text('50',
                                                          style: TextStyle(
                                                              fontSize: 12))),
                                                  DropdownMenuItem(
                                                      value: 100,
                                                      child: Text('100',
                                                          style: TextStyle(
                                                              fontSize: 12))),
                                                ],
                                                onChanged: (val) {
                                                  if (val != null) {
                                                    context
                                                        .read<ProductBloc>()
                                                        .add(LoadProductsPage(
                                                            page: 1,
                                                            limit: val));
                                                  }
                                                },
                                              ),
                                            ),
                                          ],
                                        ),

                                        // Right: Page navigation buttons
                                        Wrap(
                                          crossAxisAlignment:
                                              WrapCrossAlignment.center,
                                          children: [
                                            IconButton(
                                              icon: const Icon(
                                                  Icons.first_page_rounded,
                                                  size: 18),
                                              padding: EdgeInsets.zero,
                                              constraints:
                                                  const BoxConstraints.tightFor(
                                                      width: 26, height: 26),
                                              tooltip: 'First Page',
                                              onPressed: safeCurrentPage > 1 &&
                                                      !productState.isLoading
                                                  ? () => context
                                                      .read<ProductBloc>()
                                                      .add(
                                                          const LoadProductsPage(
                                                              page: 1))
                                                  : null,
                                            ),
                                            IconButton(
                                              icon: const Icon(
                                                  Icons.chevron_left_rounded,
                                                  size: 18),
                                              padding: EdgeInsets.zero,
                                              constraints:
                                                  const BoxConstraints.tightFor(
                                                      width: 26, height: 26),
                                              tooltip: 'Previous Page',
                                              onPressed: safeCurrentPage > 1 &&
                                                      !productState.isLoading
                                                  ? () => context
                                                      .read<ProductBloc>()
                                                      .add(LoadProductsPage(
                                                          page:
                                                              safeCurrentPage -
                                                                  1))
                                                  : null,
                                            ),
                                            const SizedBox(width: 4),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 8,
                                                      vertical: 3),
                                              decoration: BoxDecoration(
                                                color: themeState
                                                    .currentPalette.primary
                                                    .withValues(alpha: 0.12),
                                                borderRadius:
                                                    BorderRadius.circular(4),
                                              ),
                                              child: Text(
                                                'Page $safeCurrentPage of $totalPages',
                                                style: TextStyle(
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: themeState
                                                      .currentPalette.primary,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 4),
                                            IconButton(
                                              icon: const Icon(
                                                  Icons.chevron_right_rounded,
                                                  size: 18),
                                              padding: EdgeInsets.zero,
                                              constraints:
                                                  const BoxConstraints.tightFor(
                                                      width: 26, height: 26),
                                              tooltip: 'Next Page',
                                              onPressed: safeCurrentPage <
                                                          totalPages &&
                                                      !productState.isLoading
                                                  ? () => context
                                                      .read<ProductBloc>()
                                                      .add(LoadProductsPage(
                                                          page:
                                                              safeCurrentPage +
                                                                  1))
                                                  : null,
                                            ),
                                            IconButton(
                                              icon: const Icon(
                                                  Icons.last_page_rounded,
                                                  size: 18),
                                              padding: EdgeInsets.zero,
                                              constraints:
                                                  const BoxConstraints.tightFor(
                                                      width: 26, height: 26),
                                              tooltip: 'Last Page',
                                              onPressed: safeCurrentPage <
                                                          totalPages &&
                                                      !productState.isLoading
                                                  ? () => context
                                                      .read<ProductBloc>()
                                                      .add(LoadProductsPage(
                                                          page: totalPages))
                                                  : null,
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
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
      },
    );
  }

  Widget _buildCatalogHeader({
    required BuildContext context,
    required bool isMobile,
    required bool isDark,
    required Color primary,
    required int totalProducts,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final titleBlock = Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: primary.withValues(alpha: isDark ? .20 : .12),
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: primary.withValues(alpha: .28)),
          ),
          child: Icon(Icons.inventory_2_rounded, size: 20, color: primary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Products Catalog',
                style: TextStyle(
                  fontSize: isMobile ? 16 : 18,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                  color: scheme.onSurface,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '$totalProducts items · Manage pricing, variants, stock & featured order',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  color: scheme.onSurfaceVariant,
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
      children: [
        OutlinedButton.icon(
          icon: const Icon(Icons.star_outline_rounded, size: 17),
          label: const Text('Arrange Featured'),
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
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
              borderRadius: BorderRadius.circular(10),
            ),
          ),
          icon: const Icon(Icons.add_rounded, size: 18),
          label: const Text(
            'Add Product',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
          ),
        ),
      ],
    );

    return Container(
      padding: EdgeInsets.all(isMobile ? 14 : 16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.alphaBlend(
              primary.withValues(alpha: isDark ? .14 : .07),
              scheme.surface,
            ),
            scheme.surface,
          ],
        ),
        border: Border.all(color: primary.withValues(alpha: .22)),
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
    required bool isMobile,
    required bool isDark,
    required ColorScheme scheme,
    required List<String> distinctCategoryNames,
    required ProductState productState,
    required CategoryState categoryState,
  }) {
    final theme = Theme.of(context);
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide(color: theme.dividerColor.withValues(alpha: .22)),
    );
    final focusedBorder = OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide(color: scheme.primary, width: 1.4),
    );
    InputDecoration inputDec({
      required String hint,
      required IconData icon,
      Widget? suffix,
    }) =>
        InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(
            fontSize: 12.5,
            color: scheme.onSurfaceVariant.withValues(alpha: .8),
          ),
          isDense: true,
          filled: true,
          fillColor: scheme.surface,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
          prefixIcon: Icon(icon, size: 17, color: scheme.onSurfaceVariant),
          prefixIconConstraints:
              const BoxConstraints(minWidth: 38, minHeight: 38),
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
      label: const Text('Show deleted', style: TextStyle(fontSize: 12)),
      selected: productState.includeDeleted,
      onSelected: (selected) => context
          .read<ProductBloc>()
          .add(LoadProductsPage(page: 1, includeDeleted: selected)),
    );

    final hasActiveFilters = _searchController.text.isNotEmpty ||
        productState.selectedCategory != null ||
        productState.selectedCategoryId != null ||
        _subcategory.isNotEmpty ||
        productState.statusFilter != 'ALL' ||
        productState.availabilityFilter.isNotEmpty ||
        productState.featuredFilter != null ||
        productState.includeDeleted;

    final resetButton = TextButton.icon(
      onPressed: () {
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
      },
      icon: const Icon(Icons.restart_alt_rounded, size: 16),
      label: const Text('Reset'),
    );

    return Container(
      padding: EdgeInsets.all(isMobile ? 10 : 12),
      decoration: BoxDecoration(
        color: scheme.onSurface.withValues(alpha: isDark ? .04 : .025),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.dividerColor.withValues(alpha: .16)),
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
    final availableStock = prod.variants
        .where((v) => v.isActive)
        .fold<int>(0, (total, v) => total + v.inventoryQuantity);
    final isInStock = availableStock > 0;
    final isLowStock = availableStock > 0 && availableStock < 10;

    final Color color;
    final String label;
    if (!isInStock) {
      color = const Color(0xFFEF4444);
      label = 'Not in stock';
    } else if (isLowStock) {
      color = const Color(0xFFF59E0B);
      label = 'Low stock · ${AppFormatters.formatNumber(availableStock)}';
    } else {
      color = const Color(0xFF10B981);
      label = 'In stock · ${AppFormatters.formatNumber(availableStock)}';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(5),
        border: Border.all(
          color: color.withValues(alpha: 0.3),
          width: 0.8,
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
          color: color,
        ),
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

class _HoverableTabButton extends StatefulWidget {
  final IconData icon;
  final String title;
  final String count;
  final bool isSelected;
  final bool isDark;
  final VoidCallback onTap;

  const _HoverableTabButton({
    required this.icon,
    required this.title,
    required this.count,
    required this.isSelected,
    required this.isDark,
    required this.onTap,
  });

  @override
  State<_HoverableTabButton> createState() => _HoverableTabButtonState();
}

class _HoverableTabButtonState extends State<_HoverableTabButton> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    // ── Simple & Clean Dark Grey & Grey Palette ─────────────────────────────
    final Color textColor;
    final Color iconColor;
    final Color bgColor;
    final Color borderColor;
    final Color countBgColor;
    final Color countTextColor;
    final FontWeight fontWeight;

    if (widget.isSelected) {
      // Selected State: Solid Active Grey / Dark Slate
      textColor =
          widget.isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);
      iconColor =
          widget.isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);
      bgColor =
          widget.isDark ? const Color(0xFF222C27) : const Color(0xFFE2E8F0);
      borderColor =
          widget.isDark ? const Color(0xFF475569) : const Color(0xFFCBD5E1);
      countBgColor = widget.isDark ? const Color(0xFF141A17) : Colors.white;
      countTextColor =
          widget.isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A);
      fontWeight = FontWeight.w700;
    } else if (_isHovered) {
      // Hover State: Simple Crisp Light Grey
      textColor =
          widget.isDark ? const Color(0xFFF8FAFC) : const Color(0xFF1E293B);
      iconColor =
          widget.isDark ? const Color(0xFFE2E8F0) : const Color(0xFF334155);
      bgColor =
          widget.isDark ? const Color(0xFF141A17) : const Color(0xFFF1F5F9);
      borderColor =
          widget.isDark ? const Color(0xFF222C27) : const Color(0xFFE2E8F0);
      countBgColor =
          widget.isDark ? const Color(0xFF222C27) : const Color(0xFFE2E8F0);
      countTextColor =
          widget.isDark ? const Color(0xFFE2E8F0) : const Color(0xFF475569);
      fontWeight = FontWeight.w600;
    } else {
      // Normal Inactive State: Pure Alpha Zero to prevent transparent-black lerp blip
      textColor =
          widget.isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
      iconColor =
          widget.isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
      bgColor =
          widget.isDark ? const Color(0x001E293B) : const Color(0x00F1F5F9);
      borderColor =
          widget.isDark ? const Color(0x00334155) : const Color(0x00E2E8F0);
      countBgColor =
          widget.isDark ? const Color(0xFF0B0F0D) : const Color(0xFFF1F5F9);
      countTextColor =
          widget.isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B);
      fontWeight = FontWeight.w500;
    }

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: GestureDetector(
        onTap: widget.onTap,
        behavior: HitTestBehavior.opaque,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(6),
            border: Border.all(
              color: borderColor,
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                widget.icon,
                size: 15,
                color: iconColor,
              ),
              const SizedBox(width: 7),
              Text(
                widget.title,
                style: TextStyle(
                  fontWeight: fontWeight,
                  fontSize: 12.5,
                  color: textColor,
                  letterSpacing: -0.1,
                ),
              ),
              const SizedBox(width: 7),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                decoration: BoxDecoration(
                  color: countBgColor,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  widget.count,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: countTextColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
