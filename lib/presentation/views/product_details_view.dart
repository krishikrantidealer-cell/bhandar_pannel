import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import '../../core/utils/formatters.dart';
import '../../data/repositories/bhandar_repository.dart';
import '../../logic/categories/category_bloc.dart';
import '../../logic/categories/category_state.dart';
import '../../logic/products/product_bloc.dart';
import '../../logic/products/product_event.dart';
import '../../logic/products/product_state.dart';
import '../../logic/theme/theme_bloc.dart';
import '../../logic/theme/theme_state.dart';
import '../../models/product_model.dart';
import '../widgets/image_preview.dart';
import '../widgets/status_badge.dart';

class ProductDetailsView extends StatefulWidget {
  final String productId;
  final ProductModel? initialProduct;

  const ProductDetailsView({
    super.key,
    required this.productId,
    this.initialProduct,
  });

  @override
  State<ProductDetailsView> createState() => _ProductDetailsViewState();
}

class _ProductDetailsViewState extends State<ProductDetailsView> {
  int _selectedImageIndex = 0;

  ProductModel? _fetchedProduct;
  bool _fetchingProduct = false;

  @override
  void initState() {
    super.initState();
    final productState = context.read<ProductBloc>().state;
    if (productState.products.isEmpty && !productState.isLoading) {
      context.read<ProductBloc>().add(const LoadProducts());
    }
    _ensureProductLoaded();
  }

  Future<void> _ensureProductLoaded() async {
    if (widget.initialProduct != null) return;
    final inList = context
        .read<ProductBloc>()
        .state
        .products
        .any((p) => p.id == widget.productId);
    if (inList) return;
    setState(() => _fetchingProduct = true);
    try {
      final fetched = await context
          .read<BhandarRepository>()
          .getAdminProductById(widget.productId);
      if (!mounted) return;
      setState(() {
        _fetchedProduct = fetched;
        _fetchingProduct = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _fetchingProduct = false);
    }
  }

  void _confirmDelete(BuildContext context, ProductModel product) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? const Color(0xFF141A17) : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(
            color: isDark ? const Color(0xFF222C27) : const Color(0xFFE2E8F0),
          ),
        ),
        title: const Text('Delete Product?'),
        content: Text(
          'Are you sure you want to delete "${product.title}"? This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              context.read<ProductBloc>().add(DeleteProductEvent(product.id));
              Navigator.of(ctx).pop();
              context.go('/products');
            },
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  void _copyProductId(BuildContext context, String id) {
    Clipboard.setData(ClipboardData(text: id));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Copied Product ID: $id'),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  String _formatDescription(String raw) {
    var text = raw
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'</p\s*>', caseSensitive: false), '\n\n')
        .replaceAll(RegExp(r'</h[1-6]\s*>', caseSensitive: false), '\n\n')
        .replaceAll(RegExp(r'<li\b[^>]*>', caseSensitive: false), '• ')
        .replaceAll(RegExp(r'</li\s*>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'<[^>]+>'), '');

    text = text
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'")
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();
    return text;
  }

  String _formatPackSummary(ProductVariant v) {
    if (v.packSize != null && v.packSizeUnit != null && v.packSizeUnit!.isNotEmpty) {
      final sizeStr = v.packSize! % 1 == 0
          ? v.packSize!.toInt().toString()
          : v.packSize!.toString();
      if (v.packQuantity != null && v.packQuantity! > 1) {
        return '$sizeStr ${v.packSizeUnit} × ${v.packQuantity}';
      }
      return '$sizeStr ${v.packSizeUnit}';
    }
    if (v.weight != null && v.weight!.isNotEmpty) {
      return v.weight!;
    }
    if (v.productWeight != null &&
        v.productWeightUnit != null &&
        v.productWeightUnit!.isNotEmpty) {
      final wStr = v.productWeight! % 1 == 0
          ? v.productWeight!.toInt().toString()
          : v.productWeight!.toString();
      return '$wStr ${v.productWeightUnit}';
    }
    return '—';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return BlocBuilder<ThemeBloc, ThemeState>(
      builder: (context, themeState) {
        return BlocBuilder<ProductBloc, ProductState>(
          builder: (context, productState) {
            return BlocBuilder<CategoryBloc, CategoryState>(
              builder: (context, categoryState) {
                final product = productState.products
                        .where((p) => p.id == widget.productId)
                        .firstOrNull ??
                    _fetchedProduct ??
                    widget.initialProduct;

                if (product == null) {
                  if (productState.isLoading || _fetchingProduct) {
                    return Center(
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(
                          themeState.currentPalette.primary,
                        ),
                      ),
                    );
                  }
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.search_off_rounded,
                          size: 54,
                          color: Color(0xFF94A3B8),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'Product Not Found',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'No product matches ID "${widget.productId}".',
                          style: const TextStyle(color: Color(0xFF94A3B8)),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: () => context.go('/products'),
                          icon: const Icon(Icons.arrow_back_rounded, size: 16),
                          label: const Text('Return to Products Catalog'),
                        ),
                      ],
                    ),
                  );
                }

                final categoryName =
                    product.resolveCategoryName(categoryState.categories);
                final allCategoryNames =
                    product.resolveAllCategoryNames(categoryState.categories);
                final allImages = product.images;
                final currentImageUrl = _selectedImageIndex < allImages.length
                    ? allImages[_selectedImageIndex]
                    : allImages.firstOrNull;

                return LayoutBuilder(
                  builder: (context, constraints) {
                    final isWide = constraints.maxWidth >= 960;
                    return SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 16,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildHeaderBanner(
                            context,
                            product: product,
                            categoryName: categoryName,
                            themeState: themeState,
                            isDark: isDark,
                            isCompact: constraints.maxWidth < 760,
                          ),
                          const SizedBox(height: 16),
                          _buildKpiStrip(
                            product: product,
                            categoryName: categoryName,
                            allCategoryNames: allCategoryNames,
                            themeState: themeState,
                            isDark: isDark,
                            maxWidth: constraints.maxWidth,
                          ),
                          const SizedBox(height: 16),
                          if (isWide)
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  flex: 5,
                                  child: _buildMediaGalleryCard(
                                    product,
                                    allImages,
                                    currentImageUrl,
                                    categoryName,
                                    themeState,
                                    isDark,
                                  ),
                                ),
                                const SizedBox(width: 16),
                                Expanded(
                                  flex: 7,
                                  child: _buildVariantsMatrixCard(
                                    product,
                                    themeState,
                                    isDark,
                                  ),
                                ),
                              ],
                            )
                          else
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildMediaGalleryCard(
                                  product,
                                  allImages,
                                  currentImageUrl,
                                  categoryName,
                                  themeState,
                                  isDark,
                                ),
                                const SizedBox(height: 16),
                                _buildVariantsMatrixCard(
                                  product,
                                  themeState,
                                  isDark,
                                ),
                              ],
                            ),
                          const SizedBox(height: 16),
                          _buildSpecificationsCard(
                            product,
                            categoryName,
                            allCategoryNames,
                            themeState,
                            isDark,
                            constraints.maxWidth,
                          ),
                          const SizedBox(height: 16),
                          _buildDescriptionCard(
                            product,
                            themeState,
                            isDark,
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

  Widget _buildHeaderBanner(
    BuildContext context, {
    required ProductModel product,
    required String categoryName,
    required ThemeState themeState,
    required bool isDark,
    required bool isCompact,
  }) {
    final borderColor =
        isDark ? const Color(0xFF222C27) : const Color(0xFFE2E8F0);
    final statusBadge = product.status == 'active'
        ? StatusBadge.success('Active')
        : product.status == 'draft'
            ? StatusBadge.warning('Draft')
            : StatusBadge.neutral('Archived');

    final titleBlock = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Tooltip(
          message: 'Back to Products',
          child: InkWell(
            onTap: () => context.go('/products'),
            borderRadius: BorderRadius.circular(10),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF0B0F0D)
                    : const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: borderColor),
              ),
              child: Icon(
                Icons.arrow_back_rounded,
                size: 18,
                color: isDark ? Colors.white70 : Colors.black87,
              ),
            ),
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    product.title,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: isDark
                          ? const Color(0xFFF8FAFC)
                          : const Color(0xFF0F172A),
                    ),
                  ),
                  statusBadge,
                  if (product.isFeatured)
                    StatusBadge.warning('Featured'),
                  if (product.buy1get1)
                    StatusBadge.danger('1+1 Offer'),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '${product.brand.isNotEmpty ? product.brand : 'Unbranded'}  ·  $categoryName  ·  ${product.variants.length} ${product.variants.length == 1 ? 'variant' : 'variants'}',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                  color: isDark
                      ? const Color(0xFF94A3B8)
                      : const Color(0xFF64748B),
                ),
              ),
            ],
          ),
        ),
      ],
    );

    final actionButtons = Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        OutlinedButton.icon(
          onPressed: () => _copyProductId(context, product.id),
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            side: BorderSide(color: borderColor),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          icon: const Icon(Icons.copy_rounded, size: 14),
          label: const Text('Copy ID', style: TextStyle(fontSize: 12)),
        ),
        ElevatedButton.icon(
          onPressed: () =>
              context.push('/products/${product.id}/edit', extra: product),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF10B981),
            foregroundColor: Colors.white,
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          icon: const Icon(Icons.edit_rounded, size: 15),
          label: const Text(
            'Edit Product',
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
          ),
        ),
        IconButton(
          onPressed: () => _confirmDelete(context, product),
          tooltip: 'Delete Product',
          icon: const Icon(
            Icons.delete_outline_rounded,
            size: 18,
            color: Color(0xFFEF4444),
          ),
          style: IconButton.styleFrom(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
              side: BorderSide(
                color: const Color(0xFFEF4444).withValues(alpha: 0.35),
              ),
            ),
          ),
        ),
      ],
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        gradient: isDark
            ? const LinearGradient(
                colors: [Color(0xFF111C17), Color(0xFF141A17)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              )
            : const LinearGradient(
                colors: [Color(0xFFECFDF5), Color(0xFFFFFFFF)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
        borderRadius: BorderRadius.circular(themeState.borderRadius),
        border: Border.all(color: borderColor),
      ),
      child: isCompact
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                titleBlock,
                const SizedBox(height: 14),
                actionButtons,
              ],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(child: titleBlock),
                const SizedBox(width: 16),
                actionButtons,
              ],
            ),
    );
  }

  Widget _buildKpiStrip({
    required ProductModel product,
    required String categoryName,
    required List<String> allCategoryNames,
    required ThemeState themeState,
    required bool isDark,
    required double maxWidth,
  }) {
    final discountPercent = product.mrp > product.price && product.mrp > 0
        ? (((product.mrp - product.price) / product.mrp) * 100).round()
        : 0;
    final activeVariants =
        product.variants.where((v) => v.isActive).toList();
    final lowStockVariantsCount = activeVariants
        .where((v) => v.inventoryQuantity > 0 && v.inventoryQuantity < 10)
        .length;

    final Color stockAccent;
    final String stockSubtitle;
    if (product.stock <= 0) {
      stockAccent = const Color(0xFFEF4444);
      stockSubtitle = 'Not in stock · 0 active units';
    } else if (lowStockVariantsCount > 0 || product.stock < 10) {
      stockAccent = const Color(0xFFF59E0B);
      stockSubtitle = lowStockVariantsCount > 0
          ? 'Low stock · $lowStockVariantsCount variant(s) < 10'
          : 'Low stock · Below 10 units';
    } else {
      stockAccent = const Color(0xFF10B981);
      stockSubtitle = 'In stock · Ready for orders';
    }

    final cards = [
      _buildKpiCard(
        label: 'SELLING PRICE',
        value: AppFormatters.formatCurrency(product.price),
        subtitle: discountPercent > 0
            ? 'MRP ${AppFormatters.formatCurrency(product.mrp)} · $discountPercent% OFF'
            : 'MRP ${AppFormatters.formatCurrency(product.mrp)}',
        icon: Icons.currency_rupee_rounded,
        accent: const Color(0xFF10B981),
        themeState: themeState,
        isDark: isDark,
      ),
      _buildKpiCard(
        label: 'ACTIVE INVENTORY',
        value: '${AppFormatters.formatNumber(product.stock)} units',
        subtitle: stockSubtitle,
        icon: Icons.inventory_2_rounded,
        accent: stockAccent,
        themeState: themeState,
        isDark: isDark,
      ),
      _buildKpiCard(
        label: 'VARIANTS',
        value: '${product.variants.length} options',
        subtitle:
            '${activeVariants.length} active · ${product.variants.length - activeVariants.length} inactive',
        icon: Icons.tune_rounded,
        accent: const Color(0xFF3B82F6),
        themeState: themeState,
        isDark: isDark,
      ),
      _buildKpiCard(
        label: 'TAXONOMY & TAGS',
        value: categoryName,
        subtitle:
            '${allCategoryNames.length} cat · ${product.assignedCollections.length} col · ${product.tags.length} tags',
        icon: Icons.category_rounded,
        accent: const Color(0xFF8B5CF6),
        themeState: themeState,
        isDark: isDark,
      ),
    ];

    if (maxWidth >= 960) {
      return Row(
        children: [
          for (int i = 0; i < cards.length; i++) ...[
            Expanded(child: cards[i]),
            if (i < cards.length - 1) const SizedBox(width: 12),
          ],
        ],
      );
    }
    if (maxWidth >= 560) {
      return Column(
        children: [
          Row(
            children: [
              Expanded(child: cards[0]),
              const SizedBox(width: 12),
              Expanded(child: cards[1]),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: cards[2]),
              const SizedBox(width: 12),
              Expanded(child: cards[3]),
            ],
          ),
        ],
      );
    }
    return Column(
      children: [
        for (int i = 0; i < cards.length; i++) ...[
          cards[i],
          if (i < cards.length - 1) const SizedBox(height: 10),
        ],
      ],
    );
  }

  Widget _buildKpiCard({
    required String label,
    required String value,
    required String subtitle,
    required IconData icon,
    required Color accent,
    required ThemeState themeState,
    required bool isDark,
  }) {
    final borderColor =
        isDark ? const Color(0xFF222C27) : const Color(0xFFE2E8F0);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF141A17) : Colors.white,
        borderRadius: BorderRadius.circular(themeState.borderRadius),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: accent.withValues(alpha: 0.3)),
            ),
            child: Icon(icon, size: 18, color: accent),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                    color: isDark
                        ? const Color(0xFF94A3B8)
                        : const Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                    color: isDark
                        ? const Color(0xFFF8FAFC)
                        : const Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                    color: isDark
                        ? const Color(0xFF94A3B8)
                        : const Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required ThemeState themeState,
    required bool isDark,
    required Widget child,
    Widget? trailing,
  }) {
    final borderColor =
        isDark ? const Color(0xFF222C27) : const Color(0xFFE2E8F0);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF141A17) : Colors.white,
        borderRadius: BorderRadius.circular(themeState.borderRadius),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  icon,
                  size: 15,
                  color: const Color(0xFF10B981),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.4,
                    color: isDark
                        ? const Color(0xFFF8FAFC)
                        : const Color(0xFF0F172A),
                  ),
                ),
              ),
              if (trailing != null) trailing,
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  Widget _buildMediaGalleryCard(
    ProductModel product,
    List<String> allImages,
    String? currentImageUrl,
    String categoryName,
    ThemeState themeState,
    bool isDark,
  ) {
    final borderColor =
        isDark ? const Color(0xFF222C27) : const Color(0xFFE2E8F0);
    return _buildSectionCard(
      title: 'Product Media Gallery',
      icon: Icons.photo_library_rounded,
      themeState: themeState,
      isDark: isDark,
      trailing: allImages.isNotEmpty
          ? Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color:
                    isDark ? const Color(0xFF0B0F0D) : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: borderColor),
              ),
              child: Text(
                '${(_selectedImageIndex < allImages.length ? _selectedImageIndex : 0) + 1} / ${allImages.length}',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: isDark
                      ? const Color(0xFFCBD5E1)
                      : const Color(0xFF475569),
                ),
              ),
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 280,
            width: double.infinity,
            decoration: BoxDecoration(
              color:
                  isDark ? const Color(0xFF0B0F0D) : const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: borderColor),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(9),
              child: ImagePreview(
                url: currentImageUrl,
                fit: BoxFit.contain,
                enableEnlarge: true,
                title: product.title,
                subtitle: categoryName.isNotEmpty ? categoryName : null,
                images: allImages,
              ),
            ),
          ),
          if (allImages.length > 1) ...[
            const SizedBox(height: 12),
            SizedBox(
              height: 64,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: allImages.length,
                separatorBuilder: (context, index) => const SizedBox(width: 8),
                itemBuilder: (context, idx) {
                  final isSelected = idx == _selectedImageIndex;
                  return InkWell(
                    onTap: () => setState(() => _selectedImageIndex = idx),
                    borderRadius: BorderRadius.circular(8),
                    child: Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF0B0F0D)
                            : const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isSelected
                              ? const Color(0xFF10B981)
                              : borderColor,
                          width: isSelected ? 2.2 : 1,
                        ),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: ImagePreview(
                          url: allImages[idx],
                          fit: BoxFit.cover,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSpecificationsCard(
    ProductModel product,
    String categoryName,
    List<String> allCategoryNames,
    ThemeState themeState,
    bool isDark,
    double maxWidth,
  ) {
    final borderColor =
        isDark ? const Color(0xFF222C27) : const Color(0xFFE2E8F0);
    final tileColor =
        isDark ? const Color(0xFF0B0F0D) : const Color(0xFFF8FAFC);

    final specTiles = <Widget>[
      _buildSpecTile(
        label: 'PRIMARY CATEGORY',
        value: categoryName,
        valueColor: const Color(0xFF10B981),
        tileColor: tileColor,
        borderColor: borderColor,
        isDark: isDark,
      ),
      _buildSpecTile(
        label: 'BRAND / MANUFACTURER',
        value: product.brand.isNotEmpty ? product.brand : '—',
        tileColor: tileColor,
        borderColor: borderColor,
        isDark: isDark,
      ),
      _buildSpecTile(
        label: 'CATALOG STATUS',
        badge: product.status == 'active'
            ? StatusBadge.success('Active')
            : product.status == 'draft'
                ? StatusBadge.warning('Draft')
                : StatusBadge.neutral('Archived'),
        tileColor: tileColor,
        borderColor: borderColor,
        isDark: isDark,
      ),
      _buildSpecTile(
        label: 'FEATURED PRODUCT',
        value: product.isFeatured ? 'Yes' : 'No',
        valueColor: product.isFeatured ? const Color(0xFFF59E0B) : null,
        tileColor: tileColor,
        borderColor: borderColor,
        isDark: isDark,
      ),
      if (product.buy1get1)
        _buildSpecTile(
          label: 'PROMOTION',
          value: 'Buy 1 Get 1 Free',
          valueColor: const Color(0xFFEF4444),
          tileColor: tileColor,
          borderColor: borderColor,
          isDark: isDark,
        ),
    ];

    return _buildSectionCard(
      title: 'Specifications & Taxonomy',
      icon: Icons.info_outline_rounded,
      themeState: themeState,
      isDark: isDark,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (maxWidth >= 900)
            Row(
              children: [
                for (int i = 0; i < specTiles.length; i++) ...[
                  Expanded(child: specTiles[i]),
                  if (i < specTiles.length - 1) const SizedBox(width: 10),
                ],
              ],
            )
          else
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: specTiles
                  .map((tile) => SizedBox(width: 210, child: tile))
                  .toList(),
            ),
          if (allCategoryNames.length > 1 ||
              product.assignedCollections.isNotEmpty ||
              product.tags.isNotEmpty) ...[
            const SizedBox(height: 14),
            Divider(height: 1, color: borderColor),
            const SizedBox(height: 14),
          ],
          if (allCategoryNames.length > 1) ...[
            Text(
              'All Assigned Categories (${allCategoryNames.length})',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: isDark
                    ? const Color(0xFFCBD5E1)
                    : const Color(0xFF475569),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: allCategoryNames
                  .map(
                    (cat) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF10B981).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(
                          color:
                              const Color(0xFF10B981).withValues(alpha: 0.3),
                        ),
                      ),
                      child: Text(
                        cat,
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF10B981),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
            if (product.assignedCollections.isNotEmpty ||
                product.tags.isNotEmpty)
              const SizedBox(height: 12),
          ],
          if (product.assignedCollections.isNotEmpty) ...[
            Text(
              'Collections & Crops (${product.assignedCollections.length})',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: isDark
                    ? const Color(0xFFCBD5E1)
                    : const Color(0xFF475569),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: product.assignedCollections.map((col) {
                final isDealOrSpecial =
                    col.toLowerCase().contains('buy') ||
                        col.toLowerCase().contains('crop') ||
                        col.toLowerCase().contains('offer');
                final chipColor = isDealOrSpecial
                    ? const Color(0xFF8B5CF6)
                    : const Color(0xFF10B981);
                return Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: chipColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(
                      color: chipColor.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isDealOrSpecial
                            ? Icons.auto_awesome_rounded
                            : Icons.eco_rounded,
                        size: 12,
                        color: chipColor,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        col,
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: chipColor,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
            if (product.tags.isNotEmpty) const SizedBox(height: 12),
          ],
          if (product.tags.isNotEmpty) ...[
            Text(
              'Search Tags (${product.tags.length})',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: isDark
                    ? const Color(0xFFCBD5E1)
                    : const Color(0xFF475569),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: product.tags
                  .map(
                    (tag) => Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: tileColor,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: borderColor),
                      ),
                      child: Text(
                        '#$tag',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                          color: isDark
                              ? const Color(0xFFCBD5E1)
                              : const Color(0xFF334155),
                        ),
                      ),
                    ),
                  )
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSpecTile({
    required String label,
    String? value,
    Color? valueColor,
    Widget? badge,
    required Color tileColor,
    required Color borderColor,
    required bool isDark,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: tileColor,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
              color: isDark
                  ? const Color(0xFF94A3B8)
                  : const Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 6),
          if (badge != null)
            badge
          else
            Text(
              value ?? '—',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: valueColor ??
                    (isDark
                        ? const Color(0xFFF8FAFC)
                        : const Color(0xFF0F172A)),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildVariantsMatrixCard(
    ProductModel product,
    ThemeState themeState,
    bool isDark,
  ) {
    final borderColor =
        isDark ? const Color(0xFF222C27) : const Color(0xFFE2E8F0);
    return _buildSectionCard(
          title: 'Variant Matrix & Inventory',
          icon: Icons.layers_rounded,
          themeState: themeState,
          isDark: isDark,
          trailing: Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
            decoration: BoxDecoration(
              color: isDark
                  ? const Color(0xFF0B0F0D)
                  : const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: borderColor),
            ),
            child: Text(
              '${product.variants.length} ${product.variants.length == 1 ? 'Variant' : 'Variants'}',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: isDark
                    ? const Color(0xFFF8FAFC)
                    : const Color(0xFF0F172A),
              ),
            ),
          ),
          child: product.variants.isEmpty
              ? Text(
                  'No variants configured for this product.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: isDark
                        ? const Color(0xFF94A3B8)
                        : const Color(0xFF64748B),
                  ),
                )
              : LayoutBuilder(
                  builder: (context, tableConstraints) {
                    final tableWidth = tableConstraints.maxWidth < 620
                        ? 620.0
                        : tableConstraints.maxWidth;
                    return SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: SizedBox(
                        width: tableWidth,
                        child: Container(
                          decoration: BoxDecoration(
                            border: Border.all(color: borderColor),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(9),
                            child: Column(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                  color: isDark
                                      ? const Color(0xFF0B0F0D)
                                      : const Color(0xFFF1F5F9),
                                  child: const Row(
                                    children: [
                                      Expanded(
                                        flex: 3,
                                        child: Text(
                                          'VARIANT',
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w800,
                                            color: Color(0xFF94A3B8),
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        flex: 2,
                                        child: Text(
                                          'SKU',
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w800,
                                            color: Color(0xFF94A3B8),
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        flex: 2,
                                        child: Text(
                                          'PACK',
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w800,
                                            color: Color(0xFF94A3B8),
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        flex: 2,
                                        child: Text(
                                          'PRICE / MRP',
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w800,
                                            color: Color(0xFF94A3B8),
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        flex: 2,
                                        child: Text(
                                          'STOCK',
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w800,
                                            color: Color(0xFF94A3B8),
                                          ),
                                        ),
                                      ),
                                      Expanded(
                                        flex: 2,
                                        child: Text(
                                          'STATUS',
                                          style: TextStyle(
                                            fontSize: 10.5,
                                            fontWeight: FontWeight.w800,
                                            color: Color(0xFF94A3B8),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                ...product.variants
                                    .asMap()
                                    .entries
                                    .map((entry) {
                                  final v = entry.value;
                                  final isEven = entry.key % 2 == 0;
                                  final Color stockColor;
                                  final String stockLabel;
                                  if (v.inventoryQuantity <= 0) {
                                    stockColor = const Color(0xFFEF4444);
                                    stockLabel = 'Out (0)';
                                  } else if (v.inventoryQuantity < 10) {
                                    stockColor = const Color(0xFFF59E0B);
                                    stockLabel = 'Low · ${v.inventoryQuantity}';
                                  } else {
                                    stockColor = const Color(0xFF10B981);
                                    stockLabel =
                                        AppFormatters.formatNumber(
                                            v.inventoryQuantity);
                                  }

                                  return Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isEven
                                          ? Colors.transparent
                                          : (isDark
                                              ? const Color(0xFF0B0F0D)
                                                  .withValues(alpha: 0.35)
                                              : const Color(0xFFF8FAFC)),
                                      border: Border(
                                        top: BorderSide(
                                          color: borderColor.withValues(
                                            alpha: 0.6,
                                          ),
                                          width: 0.8,
                                        ),
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          flex: 3,
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                v.title.isNotEmpty
                                                    ? v.title
                                                    : 'Default',
                                                style: TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w700,
                                                  color: isDark
                                                      ? const Color(0xFFF8FAFC)
                                                      : const Color(0xFF0F172A),
                                                ),
                                              ),
                                              if (v.isDefault)
                                                Padding(
                                                  padding:
                                                      const EdgeInsets.only(
                                                    top: 3,
                                                  ),
                                                  child: Text(
                                                    'DEFAULT OPTION',
                                                    style: TextStyle(
                                                      fontSize: 9.5,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                      color: const Color(
                                                        0xFF10B981,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                        Expanded(
                                          flex: 2,
                                          child: Text(
                                            (v.sku != null &&
                                                    v.sku!.isNotEmpty)
                                                ? v.sku!
                                                : '—',
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 11,
                                              fontWeight: FontWeight.w500,
                                              color: isDark
                                                  ? const Color(0xFF94A3B8)
                                                  : const Color(0xFF64748B),
                                            ),
                                          ),
                                        ),
                                        Expanded(
                                          flex: 2,
                                          child: Text(
                                            _formatPackSummary(v),
                                            style: TextStyle(
                                              fontSize: 11.5,
                                              fontWeight: FontWeight.w600,
                                              color: isDark
                                                  ? const Color(0xFFCBD5E1)
                                                  : const Color(0xFF334155),
                                            ),
                                          ),
                                        ),
                                        Expanded(
                                          flex: 2,
                                          child: Column(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              Text(
                                                AppFormatters.formatCurrency(
                                                    v.price),
                                                style: const TextStyle(
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.w800,
                                                  color: Color(0xFF10B981),
                                                ),
                                              ),
                                              if (v.mrp > v.price)
                                                Text(
                                                  AppFormatters.formatCurrency(
                                                      v.mrp),
                                                  style: const TextStyle(
                                                    fontSize: 10.5,
                                                    decoration: TextDecoration
                                                        .lineThrough,
                                                    color: Color(0xFF94A3B8),
                                                  ),
                                                ),
                                            ],
                                          ),
                                        ),
                                        Expanded(
                                          flex: 2,
                                          child: Align(
                                            alignment: Alignment.centerLeft,
                                            child: Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 8,
                                                vertical: 3,
                                              ),
                                              decoration: BoxDecoration(
                                                color: stockColor.withValues(
                                                  alpha: 0.14,
                                                ),
                                                borderRadius:
                                                    BorderRadius.circular(999),
                                                border: Border.all(
                                                  color: stockColor.withValues(
                                                    alpha: 0.35,
                                                  ),
                                                ),
                                              ),
                                              child: Text(
                                                stockLabel,
                                                style: TextStyle(
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.w700,
                                                  color: stockColor,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                        Expanded(
                                          flex: 2,
                                          child: Align(
                                            alignment: Alignment.centerLeft,
                                            child: v.isActive
                                                ? StatusBadge.success('Active')
                                                : StatusBadge.neutral(
                                                    'Inactive',
                                                  ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                }),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
    );
  }

  Widget _buildDescriptionCard(
    ProductModel product,
    ThemeState themeState,
    bool isDark,
  ) {
    final borderColor =
        isDark ? const Color(0xFF222C27) : const Color(0xFFE2E8F0);
    final formattedDescription =
        product.description != null && product.description!.trim().isNotEmpty
            ? _formatDescription(product.description!)
            : '';

    return _buildSectionCard(
      title: 'Product Description',
      icon: Icons.description_outlined,
      themeState: themeState,
      isDark: isDark,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF0B0F0D) : const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: borderColor),
        ),
        child: formattedDescription.isEmpty
            ? Text(
                'No description provided for this product.',
                style: TextStyle(
                  fontSize: 12.5,
                  color: isDark
                      ? const Color(0xFF94A3B8)
                      : const Color(0xFF64748B),
                ),
              )
            : SelectableText(
                formattedDescription,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.6,
                  color: isDark
                      ? const Color(0xFFE2E8F0)
                      : const Color(0xFF1E293B),
                ),
              ),
      ),
    );
  }
}
