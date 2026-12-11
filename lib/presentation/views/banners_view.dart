import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/utils/app_toast.dart';
import '../../core/utils/image_upload_helper.dart';
import '../../data/repositories/bhandar_repository.dart';
import '../../logic/banners/banner_bloc.dart';
import '../../logic/banners/banner_event.dart';
import '../../logic/banners/banner_state.dart';
import '../../logic/theme/theme_bloc.dart';
import '../../logic/theme/theme_state.dart';
import '../../models/banner_model.dart';
import '../../models/category_model.dart';
import '../../models/collection_model.dart';
import '../../models/product_model.dart';
import '../widgets/image_preview.dart';
import '../widgets/shimmer_loading.dart';

class BannersView extends StatefulWidget {
  final bool isEmbedded;
  const BannersView({super.key, this.isEmbedded = false});

  @override
  State<BannersView> createState() => _BannersViewState();
}

class _BannersViewState extends State<BannersView>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  // 'all', 'home', 'hero', 'strip', 'category', 'popup', 'active'
  String _selectedFilter = 'all';
  bool _isGridView = false;
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  static String _formatCustomPlacement(String raw) {
    final clean = raw.trim().replaceAll('_', ' ').toLowerCase();
    if (clean.isEmpty) return 'Custom Banner';
    return clean
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .map((w) => '${w[0].toUpperCase()}${w.substring(1)}')
        .join(' ');
  }

  static String _placementLabelForKey(String key) {
    return switch (key.trim().toUpperCase()) {
      'HOME' || 'HERO' => 'Home Carousel',
      'CATEGORY' => 'Category Banner',
      'EXCLUSIVE' => 'Exclusive Banner',
      'PROMOTIONAL' => 'Promotional Banner',
      'PROMOTIONAL_HOME_FOOTER' => 'Home Footer Banner (2170 × 475)',
      _ => _formatCustomPlacement(key),
    };
  }

  static bool _isPromotionalPlacementKey(String key) =>
      key.trim().toUpperCase() == 'PROMOTIONAL' ||
      key.trim().toUpperCase().startsWith('PROMOTIONAL_');

  static String _placementLabel(BannerType type, [String? placementKey]) =>
      switch (type) {
        BannerType.home => 'Home Carousel',
        BannerType.category => 'Category Banner',
        BannerType.exclusive => 'Exclusive Banner',
        BannerType.promotional => 'Promotional Banner',
        BannerType.custom => _formatCustomPlacement(placementKey ?? 'Custom'),
      };

  static Color _placementColor(BannerType type) => switch (type) {
        BannerType.home => const Color(0xFF16834B),
        BannerType.category => const Color(0xFF3B82F6),
        BannerType.exclusive => const Color(0xFF8B5CF6),
        BannerType.promotional => const Color(0xFF0D9488),
        BannerType.custom => const Color(0xFFD97706),
      };

  static IconData _placementIcon(BannerType type) => switch (type) {
        BannerType.home => Icons.phone_android_rounded,
        BannerType.category => Icons.category_outlined,
        BannerType.exclusive => Icons.auto_awesome_rounded,
        BannerType.promotional => Icons.campaign_rounded,
        BannerType.custom => Icons.layers_outlined,
      };

  void _openBannerStudio(
    BuildContext context, {
    BannerModel? existingBanner,
    BannerType defaultType = BannerType.home,
  }) {
    final bannerBloc = context.read<BannerBloc>();
    final homeBannerCount =
        bannerBloc.state.banners.where((b) => b.type == BannerType.home).length;
    final existingPlacements = bannerBloc.state.banners
        .map((b) => b.resolvedPlacement)
        .where((p) => p.isNotEmpty)
        .toSet()
        .toList();
    final activePromotionalPlacements = bannerBloc.state.banners
        .where((b) =>
            b.isActive && _isPromotionalPlacementKey(b.resolvedPlacement))
        .map((b) => b.resolvedPlacement)
        .toSet();
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _BannerStudioDialog(
        existingBanner: existingBanner,
        defaultType: defaultType,
        homeBannerCount: homeBannerCount,
        repository: bannerBloc.repository,
        existingPlacements: existingPlacements,
        activePromotionalPlacements: activePromotionalPlacements,
        onSave: (bannerData) {
          if (existingBanner == null) {
            bannerBloc.add(AddBannerEvent(bannerData));
          } else {
            bannerBloc.add(UpdateBannerEvent(existingBanner.id, bannerData));
          }
        },
      ),
    );
  }

  void _confirmDeleteBanner(BuildContext context, BannerModel banner) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Banner?'),
        content: Text(
          'Are you sure you want to delete "${banner.title}"? This banner will no longer appear on the app.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFEF4444),
            ),
            onPressed: () {
              context.read<BannerBloc>().add(DeleteBannerEvent(banner.id));
              Navigator.of(ctx).pop();
            },
            child: const Text('Delete Banner'),
          ),
        ],
      ),
    );
  }

  void _changePlacement(
      BuildContext context, BannerModel banner, BannerType t) {
    if (t == banner.type) return;
    if ((t == BannerType.home || t == BannerType.promotional) &&
        t != banner.type) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Replace the artwork in Edit Banner Studio to move it to ${_placementLabel(t)}.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    context
        .read<BannerBloc>()
        .add(UpdateBannerEvent(banner.id, {'type': t.name.toUpperCase()}));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Banner moved to ${_placementLabel(t)}'),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return BlocBuilder<ThemeBloc, ThemeState>(
      builder: (context, themeState) {
        return BlocConsumer<BannerBloc, BannerState>(
          listenWhen: (prev, curr) =>
              curr.status == BannerStateStatus.failure &&
              curr.errorMessage != null &&
              curr.errorMessage != prev.errorMessage,
          listener: (context, state) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.errorMessage!),
                backgroundColor: Theme.of(context).colorScheme.error,
                behavior: SnackBarBehavior.floating,
              ),
            );
          },
          builder: (context, bannerState) {
            final allBanners = bannerState.banners;
            final activeCount = allBanners.where((b) => b.isActive).length;
            final query = _searchController.text.trim().toLowerCase();

            final displayed = allBanners.where((b) {
              final matchesFilter = switch (_selectedFilter) {
                'home' => b.type == BannerType.home,
                'category' => b.type == BannerType.category,
                'exclusive' => b.type == BannerType.exclusive,
                'promotional' => b.type == BannerType.promotional ||
                    b.resolvedPlacement.startsWith('PROMOTIONAL_'),
                'active' => b.isActive,
                _ => true,
              };
              if (!matchesFilter) return false;
              if (query.isEmpty) return true;
              return b.title.toLowerCase().contains(query) ||
                  (b.subtitle?.toLowerCase().contains(query) ?? false) ||
                  (b.linkValue?.toLowerCase().contains(query) ?? false) ||
                  (b.categorySlug?.toLowerCase().contains(query) ?? false);
            }).toList();

            return LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                final isMobile = width < 700;
                final showGrid = _isGridView || isMobile;

                return SingleChildScrollView(
                  padding: EdgeInsets.all(
                      widget.isEmbedded ? (isMobile ? 12 : 16) : 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildBannerHeader(
                        context: context,
                        isMobile: isMobile,
                        isDark: isDark,
                        totalCount: allBanners.length,
                        activeCount: activeCount,
                      ),
                      const SizedBox(height: 14),
                      if (bannerState.status == BannerStateStatus.failure)
                        Container(
                          margin: const EdgeInsets.only(bottom: 12),
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color:
                                const Color(0xFFEF4444).withValues(alpha: .1),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: const Color(0xFFEF4444)
                                  .withValues(alpha: .35),
                            ),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  bannerState.errorMessage ??
                                      'Could not load banners.',
                                  style:
                                      const TextStyle(color: Color(0xFFEF4444)),
                                ),
                              ),
                              TextButton(
                                onPressed: () => context
                                    .read<BannerBloc>()
                                    .add(const LoadBanners()),
                                child: const Text('Retry'),
                              ),
                            ],
                          ),
                        ),
                      _buildFilterToolbar(
                        context: context,
                        isMobile: isMobile,
                        isDark: isDark,
                        scheme: scheme,
                        allBanners: allBanners,
                        activeCount: activeCount,
                      ),
                      const SizedBox(height: 14),
                      if (bannerState.isLoading)
                        _buildLoadingSkeleton(isDark, themeState.borderRadius)
                      else if (displayed.isEmpty)
                        _buildEmptyState(context, scheme, allBanners.isEmpty)
                      else if (showGrid)
                        _buildGridView(
                          context: context,
                          banners: displayed,
                          width: width,
                          isDark: isDark,
                          scheme: scheme,
                        )
                      else
                        _buildListView(
                          context: context,
                          banners: displayed,
                          isDark: isDark,
                          scheme: scheme,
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

  Widget _buildBannerHeader({
    required BuildContext context,
    required bool isMobile,
    required bool isDark,
    required int totalCount,
    required int activeCount,
  }) {
    final scheme = Theme.of(context).colorScheme;
    const accent = Color(0xFFD97706);

    final titleBlock = Row(
      children: [
        Container(
          width: 40,
          height: 40,
          decoration: BoxDecoration(
            color: accent.withValues(alpha: isDark ? .22 : .12),
            borderRadius: BorderRadius.circular(11),
            border: Border.all(color: accent.withValues(alpha: .3)),
          ),
          child:
              const Icon(Icons.view_carousel_rounded, size: 20, color: accent),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'Banner Management',
                    style: TextStyle(
                      fontSize: isMobile ? 16 : 18,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                      color: scheme.onSurface,
                    ),
                  ),
                  _CountBadge(
                    icon: Icons.photo_library_outlined,
                    label: '$totalCount Total',
                    color: const Color(0xFF3B82F6),
                  ),
                  _CountBadge(
                    icon: Icons.check_circle_outline_rounded,
                    label: '$activeCount Active',
                    color: const Color(0xFF16834B),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                'Configure home carousel, category banners & mobile app preview',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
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
        if (!isMobile)
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: scheme.onSurface.withValues(alpha: isDark ? .06 : .05),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: Theme.of(context).dividerColor.withValues(alpha: .16),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _ViewToggleBtn(
                  icon: Icons.view_list_rounded,
                  tooltip: 'List view',
                  selected: !_isGridView,
                  onTap: () => setState(() => _isGridView = false),
                ),
                const SizedBox(width: 2),
                _ViewToggleBtn(
                  icon: Icons.grid_view_rounded,
                  tooltip: 'Grid view',
                  selected: _isGridView,
                  onTap: () => setState(() => _isGridView = true),
                ),
              ],
            ),
          ),
        FilledButton.icon(
          onPressed: () => _openBannerStudio(context),
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFF16834B),
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
          icon: const Icon(Icons.add_rounded, size: 18),
          label: const Text(
            'Upload Banner',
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
              accent.withValues(alpha: isDark ? .14 : .07),
              scheme.surface,
            ),
            scheme.surface,
          ],
        ),
        border: Border.all(color: accent.withValues(alpha: .24)),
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
    required List<BannerModel> allBanners,
    required int activeCount,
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

    final filters = [
      ('all', 'All (${allBanners.length})'),
      (
        'home',
        'Home Carousel (${allBanners.where((b) => b.type == BannerType.home).length}/6)'
      ),
      (
        'category',
        'Category (${allBanners.where((b) => b.type == BannerType.category).length})'
      ),
      (
        'exclusive',
        'Exclusive (${allBanners.where((b) => b.type == BannerType.exclusive).length})'
      ),
      (
        'promotional',
        'Promotional (${allBanners.where((b) => b.type == BannerType.promotional || b.resolvedPlacement.startsWith('PROMOTIONAL_')).length})'
      ),
      ('active', 'Active ($activeCount)'),
    ];

    final hasFilters =
        _searchController.text.trim().isNotEmpty || _selectedFilter != 'all';

    return Container(
      padding: EdgeInsets.all(isMobile ? 10 : 12),
      decoration: BoxDecoration(
        color: scheme.onSurface.withValues(alpha: isDark ? .04 : .025),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.dividerColor.withValues(alpha: .16)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: isMobile ? double.infinity : 270,
                child: TextField(
                  controller: _searchController,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    color: scheme.onSurface,
                  ),
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Search banners...',
                    hintStyle: TextStyle(
                      fontSize: 12.5,
                      color: scheme.onSurfaceVariant.withValues(alpha: .8),
                    ),
                    isDense: true,
                    filled: true,
                    fillColor: scheme.surface,
                    contentPadding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 11),
                    prefixIcon: Icon(Icons.search_rounded,
                        size: 17, color: scheme.onSurfaceVariant),
                    prefixIconConstraints:
                        const BoxConstraints(minWidth: 38, minHeight: 38),
                    suffixIcon: _searchController.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Clear search',
                            icon: const Icon(Icons.close_rounded, size: 16),
                            onPressed: () =>
                                setState(() => _searchController.clear()),
                          ),
                    border: border,
                    enabledBorder: border,
                    focusedBorder: focusedBorder,
                  ),
                ),
              ),
              ...filters.map((entry) {
                final (key, label) = entry;
                final selected = _selectedFilter == key;
                return InkWell(
                  onTap: () => setState(() => _selectedFilter = key),
                  borderRadius: BorderRadius.circular(20),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      color:
                          selected ? const Color(0xFF16834B) : scheme.surface,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: selected
                            ? const Color(0xFF16834B)
                            : theme.dividerColor.withValues(alpha: .22),
                      ),
                    ),
                    child: Text(
                      label,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight:
                            selected ? FontWeight.w700 : FontWeight.w600,
                        color:
                            selected ? Colors.white : scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                );
              }),
              if (hasFilters)
                TextButton.icon(
                  onPressed: () => setState(() {
                    _searchController.clear();
                    _selectedFilter = 'all';
                  }),
                  icon: const Icon(Icons.restart_alt_rounded, size: 16),
                  label: const Text('Reset'),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildListView({
    required BuildContext context,
    required List<BannerModel> banners,
    required bool isDark,
    required ColorScheme scheme,
  }) {
    final theme = Theme.of(context);
    return Column(
      children: banners.map((banner) {
        final pColor = _placementColor(banner.type);
        final linkText = _formatLinkTarget(banner);

        return Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(14),
            border:
                Border.all(color: theme.dividerColor.withValues(alpha: .18)),
          ),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Container(
                  width: 128,
                  height: 68,
                  color: scheme.onSurface.withValues(alpha: isDark ? .06 : .04),
                  child: ImagePreview(
                    url: banner.imageUrl,
                    width: 128,
                    height: 68,
                    fit: BoxFit.cover,
                    borderRadius: 0,
                    enableEnlarge: true,
                    title: banner.title,
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      banner.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                          fontSize: 14.5, fontWeight: FontWeight.w700),
                    ),
                    if (banner.subtitle != null &&
                        banner.subtitle!.trim().isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        banner.subtitle!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            fontSize: 12, color: scheme.onSurfaceVariant),
                      ),
                    ],
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(Icons.link_rounded,
                            size: 13, color: scheme.onSurfaceVariant),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            linkText,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              _PlacementMenuBadge(
                banner: banner,
                color: pColor,
                label: _placementLabel(banner.type, banner.resolvedPlacement),
                icon: _placementIcon(banner.type),
                onSelected: (t) => _changePlacement(context, banner, t),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: scheme.onSurface.withValues(alpha: .06),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  'P: ${banner.priority}',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Switch(
                value: banner.isActive,
                onChanged: (_) => context
                    .read<BannerBloc>()
                    .add(ToggleBannerStatusEvent(banner.id)),
              ),
              IconButton(
                tooltip: 'Edit Banner',
                icon: const Icon(Icons.edit_outlined, size: 18),
                onPressed: () =>
                    _openBannerStudio(context, existingBanner: banner),
              ),
              IconButton(
                tooltip: 'Delete Banner',
                icon: const Icon(Icons.delete_outline,
                    size: 18, color: Color(0xFFEF4444)),
                onPressed: () => _confirmDeleteBanner(context, banner),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildGridView({
    required BuildContext context,
    required List<BannerModel> banners,
    required double width,
    required bool isDark,
    required ColorScheme scheme,
  }) {
    final theme = Theme.of(context);
    const gap = 14.0;
    final columns = width >= 1100
        ? 3
        : width >= 660
            ? 2
            : 1;

    final rows = <Widget>[];
    for (var i = 0; i < banners.length; i += columns) {
      final slice = banners.skip(i).take(columns).toList();
      if (rows.isNotEmpty) rows.add(const SizedBox(height: gap));
      rows.add(IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: List.generate(columns, (j) {
            if (j >= slice.length) {
              return const Expanded(child: SizedBox.shrink());
            }
            final banner = slice[j];
            final pColor = _placementColor(banner.type);
            final linkText = _formatLinkTarget(banner);

            return Expanded(
              child: Padding(
                padding: EdgeInsets.only(left: j == 0 ? 0 : gap),
                child: Container(
                  decoration: BoxDecoration(
                    color: scheme.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                        color: theme.dividerColor.withValues(alpha: .18)),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        height: 134,
                        color: scheme.onSurface
                            .withValues(alpha: isDark ? .06 : .04),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            ImagePreview(
                              url: banner.imageUrl,
                              width: double.infinity,
                              height: 134,
                              fit: BoxFit.cover,
                              borderRadius: 0,
                              enableEnlarge: true,
                              title: banner.title,
                            ),
                            Positioned(
                              top: 8,
                              left: 8,
                              child: _PlacementMenuBadge(
                                banner: banner,
                                color: pColor,
                                label: _placementLabel(
                                    banner.type, banner.resolvedPlacement),
                                icon: _placementIcon(banner.type),
                                filled: true,
                                onSelected: (t) =>
                                    _changePlacement(context, banner, t),
                              ),
                            ),
                            Positioned(
                              top: 8,
                              right: 8,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: .72),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  'P: ${banner.priority}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      banner.title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        fontSize: 14.5,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Switch(
                                    value: banner.isActive,
                                    onChanged: (_) => context
                                        .read<BannerBloc>()
                                        .add(
                                            ToggleBannerStatusEvent(banner.id)),
                                  ),
                                ],
                              ),
                              if (banner.subtitle != null &&
                                  banner.subtitle!.trim().isNotEmpty) ...[
                                Text(
                                  banner.subtitle!,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: scheme.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(height: 4),
                              ],
                              const Spacer(),
                              Row(
                                children: [
                                  Icon(Icons.link_rounded,
                                      size: 13, color: scheme.onSurfaceVariant),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      linkText,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      Divider(
                        height: 1,
                        color: theme.dividerColor.withValues(alpha: .14),
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 2),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            TextButton.icon(
                              onPressed: () => _openBannerStudio(
                                context,
                                existingBanner: banner,
                              ),
                              icon: const Icon(Icons.edit_outlined, size: 15),
                              label: const Text('Edit',
                                  style: TextStyle(fontSize: 12)),
                            ),
                            TextButton.icon(
                              onPressed: () =>
                                  _confirmDeleteBanner(context, banner),
                              icon: const Icon(Icons.delete_outline,
                                  size: 15, color: Color(0xFFEF4444)),
                              label: const Text(
                                'Delete',
                                style: TextStyle(
                                    fontSize: 12, color: Color(0xFFEF4444)),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
        ),
      ));
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: rows,
    );
  }

  String _formatLinkTarget(BannerModel banner) {
    final externalUrl = banner.externalUrl?.trim();
    final target = banner.linkValue ?? banner.categorySlug ?? banner.targetLink;
    final kind = (banner.linkType ?? 'LINK').toUpperCase();
    final hasTarget = target != null && target.trim().isNotEmpty;
    final hasExternalUrl = externalUrl != null && externalUrl.isNotEmpty;
    if (hasTarget && hasExternalUrl) {
      return '$kind: ${target.trim()} → EXTERNAL URL: $externalUrl';
    }
    if (hasExternalUrl) return 'EXTERNAL URL: $externalUrl';
    if (!hasTarget) return 'No Redirect';
    return '$kind: ${target.trim()}';
  }

  Widget _buildLoadingSkeleton(bool isDark, double borderRadius) {
    return Shimmer(
      child: Column(
        children: List.generate(
          3,
          (_) => Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  const SkeletonBox(width: 128, height: 68, borderRadius: 8),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: const [
                        SkeletonBox(width: 180, height: 15, borderRadius: 4),
                        SizedBox(height: 8),
                        SkeletonBox(width: 240, height: 12, borderRadius: 3),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildEmptyState(
      BuildContext context, ColorScheme scheme, bool trulyEmpty) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 16),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: Theme.of(context).dividerColor.withValues(alpha: .16),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.photo_library_outlined,
              size: 44, color: scheme.onSurfaceVariant.withValues(alpha: .55)),
          const SizedBox(height: 10),
          Text(
            trulyEmpty ? 'No banners yet' : 'No banners match your filters',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: scheme.onSurface,
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () => _openBannerStudio(context),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Upload Banner'),
          ),
        ],
      ),
    );
  }
}

class _CountBadge extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  const _CountBadge(
      {required this.icon, required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fg = isDark ? Color.lerp(color, Colors.white, .35)! : color;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: isDark ? .18 : .1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withValues(alpha: .28)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: fg),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

class _ViewToggleBtn extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final bool selected;
  final VoidCallback onTap;

  const _ViewToggleBtn({
    required this.icon,
    required this.tooltip,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(8),
        child: Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: selected
                ? scheme.primary.withValues(alpha: .16)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            icon,
            size: 18,
            color: selected ? scheme.primary : scheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}

class _PlacementMenuBadge extends StatelessWidget {
  final BannerModel banner;
  final Color color;
  final String label;
  final IconData icon;
  final bool filled;
  final ValueChanged<BannerType> onSelected;

  const _PlacementMenuBadge({
    required this.banner,
    required this.color,
    required this.label,
    required this.icon,
    this.filled = false,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fg = filled
        ? Colors.white
        : (isDark ? Color.lerp(color, Colors.white, .35)! : color);
    final bg = filled
        ? color.withValues(alpha: .92)
        : color.withValues(alpha: isDark ? .18 : .1);

    return PopupMenuButton<BannerType>(
      tooltip: 'Change placement',
      initialValue: banner.type,
      onSelected: onSelected,
      itemBuilder: (_) => const [
        PopupMenuItem(value: BannerType.home, child: Text('Home Carousel')),
        PopupMenuItem(
            value: BannerType.category, child: Text('Category Banner')),
        PopupMenuItem(
            value: BannerType.exclusive, child: Text('Exclusive Banner')),
        PopupMenuItem(
            value: BannerType.promotional, child: Text('Promotional Banner')),
      ],
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(8),
          border:
              filled ? null : Border.all(color: color.withValues(alpha: .3)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 12.5, color: fg),
            const SizedBox(width: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: fg,
              ),
            ),
            const SizedBox(width: 2),
            Icon(Icons.arrow_drop_down_rounded, size: 15, color: fg),
          ],
        ),
      ),
    );
  }
}

class _BannerStudioDialog extends StatefulWidget {
  final BannerModel? existingBanner;
  final BannerType defaultType;
  final int homeBannerCount;
  final BhandarRepository repository;
  final List<String> existingPlacements;
  final Set<String> activePromotionalPlacements;
  final ValueChanged<Map<String, dynamic>> onSave;

  const _BannerStudioDialog({
    this.existingBanner,
    required this.defaultType,
    required this.homeBannerCount,
    required this.repository,
    this.existingPlacements = const [],
    this.activePromotionalPlacements = const {},
    required this.onSave,
  });

  @override
  State<_BannerStudioDialog> createState() => _BannerStudioDialogState();
}

class _BannerStudioDialogState extends State<_BannerStudioDialog> {
  static const String _newPlacementSentinel = '__NEW__';
  late final TextEditingController _titleCtrl;
  late final TextEditingController _imageUrlCtrl;
  late final TextEditingController _externalUrlCtrl;
  String _pairedImageUrl = '';
  String _mediumImageUrl = '';
  bool _uploadingImage = false;
  late final TextEditingController _priorityCtrl;
  final Map<String, List<_BannerTargetOption>> _targetOptionsByType = {};
  final Set<String> _targetLoadingTypes = {};
  final Map<String, String> _targetErrors = {};
  String? _selectedTargetSlug;

  late BannerType _type;
  late String _placementKey;
  late List<String> _availablePlacements;
  late String _linkType;
  late bool _isActive;
  int _tabIndex = 0; // 0 = Configuration, 1 = Live Mobile App Preview

  bool get _isPromotionalPlacement =>
      _BannersViewState._isPromotionalPlacementKey(_placementKey);
  bool get _hasActivePromotionalPlacementConflict {
    final existing = widget.existingBanner;
    return _isPromotionalPlacement &&
        _isActive &&
        widget.activePromotionalPlacements.contains(_placementKey) &&
        !(existing?.isActive == true &&
            existing?.resolvedPlacement == _placementKey);
  }

  @override
  void initState() {
    super.initState();
    final b = widget.existingBanner;
    _titleCtrl = TextEditingController(text: b?.title ?? '');
    _imageUrlCtrl = TextEditingController(text: b?.imageUrl ?? '');
    _externalUrlCtrl = TextEditingController(
      text: (b?.externalUrl?.trim().isNotEmpty == true)
          ? b!.externalUrl!.trim()
          : (b?.linkType ?? '').toUpperCase() == 'URL'
              ? b?.linkValue ?? b?.targetLink ?? ''
              : '',
    );
    _pairedImageUrl = _imageUrlCtrl.text;
    _mediumImageUrl = b?.imageUrlMedium ?? '';
    _priorityCtrl = TextEditingController(
      text: b != null ? '${b.priority}' : '0',
    );
    _type = b?.type ?? widget.defaultType;
    _placementKey =
        (b?.resolvedPlacement ?? widget.defaultType.name).toUpperCase();
    if (_placementKey == 'CUSTOM') _placementKey = 'HOME';
    final set = <String>{
      'HOME',
      'CATEGORY',
      'EXCLUSIVE',
      'PROMOTIONAL',
      'PROMOTIONAL_HOME_FOOTER',
      ...widget.existingPlacements,
      _placementKey
    };
    _availablePlacements = set.where((p) => p.isNotEmpty).toList();
    final rawLinkType = (b?.linkType ?? '').trim().toLowerCase();
    const allowedLinkTypes = {'none', 'product', 'category', 'collection'};
    _linkType = allowedLinkTypes.contains(rawLinkType) ? rawLinkType : 'none';
    if (_isCatalogLinkType(_linkType)) _selectedTargetSlug = b?.linkValue;
    _isActive = b?.isActive ?? true;
    if (_isCatalogLinkType(_linkType)) {
      Future<void>.microtask(() => _loadTargetOptions(_linkType));
    }
  }

  static bool _isCatalogLinkType(String linkType) =>
      const {'product', 'category', 'collection'}.contains(linkType);

  Future<void> _loadTargetOptions(String linkType) async {
    if (!_isCatalogLinkType(linkType) ||
        _targetOptionsByType.containsKey(linkType) ||
        !_targetLoadingTypes.add(linkType)) {
      return;
    }
    if (mounted) setState(() => _targetErrors.remove(linkType));
    try {
      final options = <_BannerTargetOption>[];
      if (linkType == 'product') {
        final first = await widget.repository.getAdminProductsPage(
            page: 1, limit: 500, status: 'ALL', includeDeleted: false);
        options.addAll(_productTargetOptions(first.products));
        for (var page = 2; page <= first.pages; page++) {
          final next = await widget.repository.getAdminProductsPage(
              page: page, limit: 500, status: 'ALL', includeDeleted: false);
          options.addAll(_productTargetOptions(next.products));
        }
      } else if (linkType == 'category') {
        final first = await widget.repository
            .getAdminCategoriesPage(page: 1, limit: 500, status: 'ALL');
        options.addAll(_categoryTargetOptions(first.categories));
        for (var page = 2; page <= first.pages; page++) {
          final next = await widget.repository
              .getAdminCategoriesPage(page: page, limit: 500, status: 'ALL');
          options.addAll(_categoryTargetOptions(next.categories));
        }
      } else {
        final first = await widget.repository
            .getAdminCollectionsPage(page: 1, limit: 500, status: 'ALL');
        options.addAll(_collectionTargetOptions(first.collections));
        for (var page = 2; page <= first.pages; page++) {
          final next = await widget.repository
              .getAdminCollectionsPage(page: page, limit: 500, status: 'ALL');
          options.addAll(_collectionTargetOptions(next.collections));
        }
      }
      final unique = <String, _BannerTargetOption>{};
      for (final option in options) {
        if (option.slug.isNotEmpty) unique[option.slug] = option;
      }
      if (!mounted) return;
      setState(() {
        _targetOptionsByType[linkType] = unique.values.toList();
        _targetErrors.remove(linkType);
      });
    } catch (error) {
      if (mounted) setState(() => _targetErrors[linkType] = error.toString());
    } finally {
      _targetLoadingTypes.remove(linkType);
      if (mounted) setState(() {});
    }
  }

  List<_BannerTargetOption> _productTargetOptions(
          List<ProductModel> products) =>
      products
          .map((product) => _BannerTargetOption(
                slug: product.slug,
                title: product.title,
                subtitle: product.brand.isEmpty
                    ? product.slug
                    : '${product.brand} · ${product.slug}',
                isActive: product.status.toUpperCase() == 'ACTIVE' &&
                    !product.isDeleted,
              ))
          .where((option) => option.slug.isNotEmpty)
          .toList();

  List<_BannerTargetOption> _categoryTargetOptions(
          List<CategoryModel> categories) =>
      categories
          .expand((category) => [
                _BannerTargetOption(
                  slug: category.slug,
                  title: category.name,
                  subtitle: category.slug,
                  isActive: category.isActive,
                ),
                ...category.subCategories
                    .map((subcategory) => _BannerTargetOption(
                          slug: subcategory.slug,
                          title: subcategory.name,
                          subtitle: '${category.name} · ${subcategory.slug}',
                          isActive: category.isActive && subcategory.isActive,
                        )),
              ])
          .where((option) => option.slug.isNotEmpty)
          .toList();

  List<_BannerTargetOption> _collectionTargetOptions(
          List<CollectionModel> collections) =>
      collections
          .expand((collection) => [
                _BannerTargetOption(
                  slug: collection.slug,
                  title: collection.name,
                  subtitle: collection.slug,
                  isActive: collection.isActive,
                ),
                ...collection.subCollections
                    .map((subcategory) => _BannerTargetOption(
                          slug: subcategory.slug,
                          title: subcategory.name,
                          subtitle: '${collection.name} · ${subcategory.slug}',
                          isActive: collection.isActive && subcategory.isActive,
                        )),
              ])
          .where((option) => option.slug.isNotEmpty)
          .toList();

  void _changeLinkType(String value) {
    if (_linkType == value) return;
    setState(() {
      _linkType = value;
      _selectedTargetSlug = null;
    });
    if (_isCatalogLinkType(value)) _loadTargetOptions(value);
  }

  Future<void> _openTargetPicker() async {
    final options = (_targetOptionsByType[_linkType] ?? const [])
        .where((option) => !_isActive || option.isActive)
        .toList();
    final selected = await showDialog<_BannerTargetOption>(
      context: context,
      builder: (_) => _BannerTargetPickerDialog(
        title: switch (_linkType) {
          'product' => 'Select a Product',
          'category' => 'Select a Category',
          _ => 'Select a Collection',
        },
        options: options,
        selectedSlug: _selectedTargetSlug,
      ),
    );
    if (selected != null && mounted) {
      setState(() => _selectedTargetSlug = selected.slug);
    }
  }

  _BannerTargetOption? get _selectedTarget {
    for (final option in _targetOptionsByType[_linkType] ?? const []) {
      if (option.slug == _selectedTargetSlug) return option;
    }
    return null;
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _imageUrlCtrl.dispose();
    _externalUrlCtrl.dispose();
    _priorityCtrl.dispose();
    super.dispose();
  }

  String get _ratioSpec => _placementKey == 'PROMOTIONAL_HOME_FOOTER'
      ? 'Ratio: 4.57 : 1 · 2170 × 475 px'
      : switch (_type) {
          BannerType.home => 'Ratio: 2.1 : 1 · 1080 × 514 px',
          BannerType.category => 'Ratio: 16 : 9 · 800 × 450 px',
          BannerType.exclusive => 'Ratio: 2.35 : 1 · 1200 × 510 px',
          BannerType.promotional => 'Ratio: 3.03 : 1 · 1366 × 450 px',
          BannerType.custom => 'Custom placement · $_placementKey',
        };

  String get _gcsFolderHint {
    if (_placementKey == 'PROMOTIONAL' ||
        _placementKey.startsWith('PROMOTIONAL_')) {
      return 'promotional_banners/ (shared promotional media folder)';
    }
    return switch (_placementKey) {
      'HOME' || 'HERO' => 'home carousel_banner/',
      'CATEGORY' => 'category_banner/',
      'EXCLUSIVE' => 'exclusive_banners/',
      _ => '${_placementKey.toLowerCase()}_banners/',
    };
  }

  Future<void> _pickAndUpload() async {
    if (_uploadingImage) return;
    if (_hasActivePromotionalPlacementConflict) {
      AppToast.show(
        context,
        message:
            'This promotional placement already has an active banner. Edit it to replace the image, or deactivate it first.',
        isError: true,
      );
      return;
    }
    final isHome = _placementKey == 'HOME' || _placementKey == 'HERO';
    final editingHome = widget.existingBanner?.type == BannerType.home;
    if (isHome && widget.homeBannerCount >= 6 && !editingHome) {
      AppToast.show(context,
          message:
              'Home Carousel is full (6 of 6). Remove a Home banner before uploading another.',
          isError: true);
      return;
    }
    final image = await ImageUploadHelper.pickAndUploadBannerImage(
      context: context,
      placement: _placementKey,
      onLoadingStateChanged: (busy) => setState(() => _uploadingImage = busy),
    );
    if (image != null && mounted) {
      setState(() {
        _imageUrlCtrl.text = image.imageUrl;
        _pairedImageUrl = image.imageUrl;
        _mediumImageUrl = image.imageUrlMedium;
      });
    }
  }

  Future<void> _promptNewPlacement() async {
    final ctrl = TextEditingController();
    final created = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('New Banner Placement'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Enter a placement key (e.g. Promotional Sidebar). Keys beginning with “Promotional” reuse the shared promotional_banners folder; other placements use their own folder.',
              style: TextStyle(fontSize: 12.5),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: 'Placement Name *',
                hintText: 'e.g. Festival Offers',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              final normalized = ctrl.text
                  .trim()
                  .toUpperCase()
                  .replaceAll(RegExp(r'[\s-]+'), '_')
                  .replaceAll(RegExp(r'[^A-Z0-9_]'), '');
              if (normalized.length < 2 || normalized.length > 40) {
                AppToast.show(
                  ctx,
                  message:
                      'Placement name must be 2–40 letters, digits, or underscores.',
                  isError: true,
                );
                return;
              }
              Navigator.of(ctx).pop(normalized);
            },
            child: const Text('Create Placement'),
          ),
        ],
      ),
    );
    ctrl.dispose();
    if (created == null || !mounted) return;
    setState(() {
      if (!_availablePlacements.contains(created)) {
        _availablePlacements = [..._availablePlacements, created];
      }
      _placementKey = created;
      _type = switch (created) {
        'HOME' || 'HERO' => BannerType.home,
        'CATEGORY' => BannerType.category,
        'EXCLUSIVE' => BannerType.exclusive,
        'PROMOTIONAL' => BannerType.promotional,
        _ => BannerType.custom,
      };
    });
  }

  void _submit() {
    if (_uploadingImage) return;
    final editingHomeBanner = widget.existingBanner?.type == BannerType.home;
    if ((_placementKey == 'HOME' || _placementKey == 'HERO') &&
        widget.homeBannerCount >= 6 &&
        !editingHomeBanner) {
      AppToast.show(context,
          message:
              'Home Carousel is full (6 of 6). Remove a Home banner before adding another.',
          isError: true);
      return;
    }
    final title = _titleCtrl.text.trim();
    final imageUrl = _imageUrlCtrl.text.trim();
    if (title.isEmpty || imageUrl.isEmpty) {
      AppToast.show(
        context,
        message: 'Please provide both Banner Title and Image URL.',
        isError: true,
      );
      return;
    }

    if (_hasActivePromotionalPlacementConflict) {
      AppToast.show(
        context,
        message:
            'This promotional placement already has an active banner. Edit it to replace the image, or deactivate it first.',
        isError: true,
      );
      return;
    }

    final externalUrl = _externalUrlCtrl.text.trim();
    final linkVal = _linkType == 'none' ? '' : (_selectedTargetSlug ?? '');
    final selectedTarget = _selectedTarget;
    final hasValidCatalogTarget = !_isCatalogLinkType(_linkType) ||
        (selectedTarget != null && (!_isActive || selectedTarget.isActive));
    if (_isCatalogLinkType(_linkType) && !hasValidCatalogTarget) {
      AppToast.show(
        context,
        message: 'Select an available $_linkType from the catalogue.',
        isError: true,
      );
      return;
    }
    if (externalUrl.isNotEmpty) {
      final parsedUrl = Uri.tryParse(externalUrl);
      if (parsedUrl == null ||
          parsedUrl.scheme.toLowerCase() != 'https' ||
          parsedUrl.host.isEmpty ||
          parsedUrl.userInfo.isNotEmpty ||
          externalUrl.length > 4096 ||
          externalUrl.contains(RegExp(r'[\s\\]'))) {
        AppToast.show(
          context,
          message:
              'Enter a valid HTTPS external URL without embedded credentials.',
          isError: true,
        );
        return;
      }
    }
    if (_linkType != 'none' && linkVal.isEmpty) {
      AppToast.show(
        context,
        message: 'Please select a target from the catalogue.',
        isError: true,
      );
      return;
    }

    final displayOrder = int.tryParse(_priorityCtrl.text.trim()) ?? 0;
    widget.onSave({
      'title': title,
      'imageUrl': imageUrl,
      'imageUrlMedium': imageUrl == _pairedImageUrl ? _mediumImageUrl : '',
      'type': _placementKey,
      'linkType': _linkType.toUpperCase(),
      'linkValue': linkVal,
      'externalUrl': externalUrl,
      'displayOrder': displayOrder < 0 ? 0 : displayOrder,
      'isActive': _isActive,
    });
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final isEditing = widget.existingBanner != null;
    final screenWidth = MediaQuery.sizeOf(context).width;
    final isMobile = screenWidth < 600;

    return Dialog(
      backgroundColor: scheme.surface,
      insetPadding: EdgeInsets.symmetric(
        horizontal: isMobile ? 12 : 24,
        vertical: 20,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: theme.dividerColor.withValues(alpha: .18)),
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: 620,
          maxHeight: MediaQuery.sizeOf(context).height * 0.90,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Studio Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 16, 12),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: const Color(0xFF16834B).withValues(alpha: .14),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: const Color(0xFF16834B).withValues(alpha: .3),
                      ),
                    ),
                    child: const Icon(
                      Icons.add_photo_alternate_rounded,
                      size: 19,
                      color: Color(0xFF16834B),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              isEditing
                                  ? 'Edit Banner Studio'
                                  : 'Upload Banner Studio',
                              style: const TextStyle(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 7, vertical: 2),
                              decoration: BoxDecoration(
                                color: const Color(0xFF3B82F6)
                                    .withValues(alpha: .14),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                isEditing ? 'EDITING' : 'NEW BANNER',
                                style: const TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF3B82F6),
                                ),
                              ),
                            ),
                          ],
                        ),
                        Text(
                          'Configure banner placement, specs & mobile preview',
                          style: TextStyle(
                              fontSize: 11.5, color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.close_rounded, size: 19),
                  ),
                ],
              ),
            ),
            // 2-Tab Studio Switcher
            Container(
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(
                      color: theme.dividerColor.withValues(alpha: .14)),
                  bottom: BorderSide(
                      color: theme.dividerColor.withValues(alpha: .14)),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _StudioTab(
                      icon: Icons.tune_rounded,
                      label: 'Banner Configuration',
                      selected: _tabIndex == 0,
                      onTap: () => setState(() => _tabIndex = 0),
                    ),
                  ),
                  Expanded(
                    child: _StudioTab(
                      icon: Icons.smartphone_rounded,
                      label: 'Live Mobile App Preview',
                      selected: _tabIndex == 1,
                      onTap: () => setState(() => _tabIndex = 1),
                    ),
                  ),
                ],
              ),
            ),
            // Scrollable Body
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: _tabIndex == 0
                    ? _buildConfigTab(context, scheme, isDark, isMobile)
                    : _buildMobilePreviewTab(context, scheme),
              ),
            ),
            // Footer
            Container(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(
                      color: theme.dividerColor.withValues(alpha: .14)),
                ),
              ),
              child: Row(
                children: [
                  if (!isMobile)
                    Expanded(
                      child: Text(
                        'Changes publish to live store',
                        style: TextStyle(
                          fontSize: 11.5,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    )
                  else
                    const Spacer(),
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton.icon(
                    onPressed: _uploadingImage ? null : _submit,
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF16834B),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    icon: const Icon(Icons.cloud_done_outlined, size: 17),
                    label: Text(isEditing ? 'Save Changes' : 'Upload Banner'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildConfigTab(
    BuildContext context,
    ColorScheme scheme,
    bool isDark,
    bool isMobile,
  ) {
    final theme = Theme.of(context);
    final imgUrl = _imageUrlCtrl.text.trim();

    Widget sectionCard({required Widget child}) => Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: scheme.onSurface.withValues(alpha: isDark ? .04 : .025),
            borderRadius: BorderRadius.circular(14),
            border:
                Border.all(color: theme.dividerColor.withValues(alpha: .16)),
          ),
          child: child,
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        sectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.image_outlined,
                      size: 17, color: Color(0xFF16834B)),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Banner Artwork *',
                      style:
                          TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                    ),
                  ),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: scheme.surface,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: theme.dividerColor.withValues(alpha: .2),
                      ),
                    ),
                    child: Text(
                      _ratioSpec,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              InkWell(
                onTap: _uploadingImage ? null : _pickAndUpload,
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  height: 136,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    color: scheme.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: theme.dividerColor.withValues(alpha: .22),
                    ),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: imgUrl.isEmpty
                      ? Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: const Color(0xFF16834B)
                                    .withValues(alpha: .12),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(
                                Icons.cloud_upload_outlined,
                                size: 22,
                                color: Color(0xFF16834B),
                              ),
                            ),
                            const SizedBox(height: 8),
                            const Text(
                              'Click to upload banner artwork',
                              style: TextStyle(
                                  fontSize: 12.5, fontWeight: FontWeight.w700),
                            ),
                            Text(
                              'Supports PNG, JPG, WebP',
                              style: TextStyle(
                                fontSize: 11,
                                color: scheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        )
                      : Stack(
                          fit: StackFit.expand,
                          children: [
                            ImagePreview(
                              url: imgUrl,
                              width: double.infinity,
                              height: 136,
                              fit: BoxFit.cover,
                              borderRadius: 0,
                              enableEnlarge: false,
                            ),
                            Positioned(
                              bottom: 8,
                              left: 8,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: .7),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Text(
                                  'Active Artwork',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              bottom: 8,
                              right: 8,
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 9, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: .72),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.cloud_upload_outlined,
                                        size: 13, color: Colors.white),
                                    SizedBox(width: 4),
                                    Text(
                                      'Replace Image',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _imageUrlCtrl,
                onChanged: (_) => setState(() {}),
                style: const TextStyle(fontSize: 12.5),
                decoration: InputDecoration(
                  labelText: 'Image URL',
                  hintText: 'https://storage.googleapis.com/...',
                  isDense: true,
                  filled: true,
                  fillColor: scheme.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        sectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.dashboard_customize_outlined,
                      size: 17, color: Color(0xFF16834B)),
                  SizedBox(width: 8),
                  Text(
                    'Placement & Display Settings',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (isMobile) ...[
                _placementDropdown(scheme),
                const SizedBox(height: 10),
                _priorityField(scheme),
              ] else
                Row(
                  children: [
                    Expanded(flex: 2, child: _placementDropdown(scheme)),
                    const SizedBox(width: 10),
                    Expanded(child: _priorityField(scheme)),
                  ],
                ),
              const SizedBox(height: 10),
              TextField(
                controller: _titleCtrl,
                onChanged: (_) => setState(() {}),
                style: const TextStyle(fontSize: 13),
                decoration: InputDecoration(
                  labelText: 'Banner Display Title *',
                  hintText: 'e.g. Monsoon Crop Protection Sale',
                  isDense: true,
                  filled: true,
                  fillColor: scheme.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        sectionCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.touch_app_outlined,
                      size: 17, color: Color(0xFF16834B)),
                  SizedBox(width: 8),
                  Text(
                    'Tap & Navigation Trigger',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _linkType,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: 'Redirect Action',
                  isDense: true,
                  filled: true,
                  fillColor: scheme.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                items: const [
                  DropdownMenuItem(
                      value: 'none', child: Text('None (Static display only)')),
                  DropdownMenuItem(
                      value: 'product', child: Text('Open Product Details')),
                  DropdownMenuItem(
                      value: 'category', child: Text('Open Category')),
                  DropdownMenuItem(
                      value: 'collection', child: Text('Open Collection')),
                ],
                onChanged: (v) {
                  if (v != null) _changeLinkType(v);
                },
              ),
              if (_isCatalogLinkType(_linkType)) ...[
                const SizedBox(height: 10),
                _buildCatalogTargetField(scheme),
              ],
              const SizedBox(height: 10),
              TextField(
                controller: _externalUrlCtrl,
                keyboardType: TextInputType.url,
                autocorrect: false,
                style: const TextStyle(fontSize: 13),
                decoration: InputDecoration(
                  labelText: 'External URL (optional)',
                  hintText: 'https://example.com/page',
                  helperText:
                      'Opens instead of the selected catalog destination. Leave blank to use the redirect action.',
                  isDense: true,
                  filled: true,
                  fillColor: scheme.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        sectionCard(
          child: SwitchListTile(
            value: _isActive,
            onChanged: (v) => setState(() => _isActive = v),
            contentPadding: EdgeInsets.zero,
            dense: true,
            title: const Text(
              'Publish & Activate Banner',
              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
            ),
            subtitle: Text(
              _isActive
                  ? 'Visible to customers in the mobile app'
                  : 'Hidden from customers',
              style: TextStyle(fontSize: 11.5, color: scheme.onSurfaceVariant),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCatalogTargetField(ColorScheme scheme) {
    final options = _targetOptionsByType[_linkType] ?? const [];
    final selected = _selectedTarget;
    final loading = _targetLoadingTypes.contains(_linkType);
    final error = _targetErrors[_linkType];
    final kind = switch (_linkType) {
      'product' => 'product',
      'category' => 'category',
      _ => 'collection',
    };
    final label = switch (_linkType) {
      'product' => 'Product *',
      'category' => 'Category *',
      _ => 'Collection *',
    };

    if (loading) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _catalogTargetLabel(label, scheme),
          InputDecorator(
            decoration: InputDecoration(
              isDense: true,
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: const Row(
              children: [
                SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
                SizedBox(width: 10),
                Text('Loading catalogue options...'),
              ],
            ),
          ),
        ],
      );
    }

    if (error != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _catalogTargetLabel(label, scheme),
          InputDecorator(
            decoration: InputDecoration(
              isDense: true,
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Could not load $kind options.',
                    style: TextStyle(color: scheme.error, fontSize: 12),
                  ),
                ),
                TextButton(
                  onPressed: () => _loadTargetOptions(_linkType),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ],
      );
    }

    final hasEligibleOption =
        options.any((option) => !_isActive || option.isActive);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _catalogTargetLabel(label, scheme),
        InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: hasEligibleOption ? _openTargetPicker : null,
          child: InputDecorator(
            isEmpty: selected == null,
            decoration: InputDecoration(
              isDense: true,
              filled: true,
              fillColor: scheme.surface,
              suffixIcon: const Icon(Icons.search_rounded),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            child: selected == null
                ? Text(
                    _selectedTargetSlug == null
                        ? hasEligibleOption
                            ? 'Search and select a $kind'
                            : 'No eligible $kind options found'
                        : 'Saved target is unavailable: $_selectedTargetSlug',
                    style: TextStyle(
                      fontSize: 13,
                      color: _selectedTargetSlug == null
                          ? scheme.onSurfaceVariant
                          : scheme.error,
                    ),
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(selected.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w600)),
                      Text(selected.subtitle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: 11, color: scheme.onSurfaceVariant)),
                    ],
                  ),
          ),
        ),
        if (_isActive && selected != null && !selected.isActive)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 4),
            child: Text(
              'This target is inactive. Choose an active target or keep the banner unpublished.',
              style: TextStyle(color: scheme.error, fontSize: 11),
            ),
          )
        else if (!hasEligibleOption)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 4),
            child: Text(
              'Only active catalogue entries can be linked to an active banner.',
              style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 11),
            ),
          ),
      ],
    );
  }

  Widget _catalogTargetLabel(String label, ColorScheme scheme) => Padding(
        padding: const EdgeInsets.only(left: 4, bottom: 5),
        child: Text(
          label,
          style: TextStyle(
            color: scheme.onSurfaceVariant,
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
      );

  Widget _placementDropdown(ColorScheme scheme) {
    return DropdownButtonFormField<String>(
      initialValue: _placementKey,
      isExpanded: true,
      decoration: InputDecoration(
        labelText: 'Section Placement *',
        helperText: 'GCS folder: $_gcsFolderHint',
        helperStyle: TextStyle(fontSize: 10.5, color: scheme.onSurfaceVariant),
        isDense: true,
        filled: true,
        fillColor: scheme.surface,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      ),
      items: [
        for (final key in _availablePlacements)
          DropdownMenuItem<String>(
            value: key,
            child: Text(_BannersViewState._placementLabelForKey(key)),
          ),
        const DropdownMenuItem<String>(
          value: _newPlacementSentinel,
          child: Row(
            children: [
              Icon(Icons.add_circle_outline_rounded,
                  size: 16, color: Color(0xFF16834B)),
              SizedBox(width: 6),
              Text('New Placement...',
                  style: TextStyle(
                      fontWeight: FontWeight.w600, color: Color(0xFF16834B))),
            ],
          ),
        ),
      ],
      onChanged: (v) {
        if (v == null) return;
        if (v == _newPlacementSentinel) {
          _promptNewPlacement();
          return;
        }
        setState(() {
          _placementKey = v;
          _type = switch (v) {
            'HOME' || 'HERO' => BannerType.home,
            'CATEGORY' => BannerType.category,
            'EXCLUSIVE' => BannerType.exclusive,
            'PROMOTIONAL' => BannerType.promotional,
            _ => BannerType.custom,
          };
        });
      },
    );
  }

  Widget _priorityField(ColorScheme scheme) {
    return TextField(
      controller: _priorityCtrl,
      keyboardType: TextInputType.number,
      style: const TextStyle(fontSize: 13),
      decoration: InputDecoration(
        labelText: 'Priority Order',
        isDense: true,
        filled: true,
        fillColor: scheme.surface,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  Widget _buildMobilePreviewTab(BuildContext context, ColorScheme scheme) {
    final imgUrl = _imageUrlCtrl.text.trim();
    final title = _titleCtrl.text.trim().isEmpty
        ? 'Banner Title'
        : _titleCtrl.text.trim();
    final subtitle =
        '${_BannersViewState._placementLabel(_type, _placementKey)} · Priority ${_priorityCtrl.text.trim().isEmpty ? "0" : _priorityCtrl.text.trim()}';

    return Center(
      child: Container(
        width: 260,
        decoration: BoxDecoration(
          color: const Color(0xFF0B0F0D),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: const Color(0xFF222C27), width: 4),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: .28),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Phone Status & App Bar
            Container(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
              color: const Color(0xFF16834B),
              child: const Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('9:41',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700)),
                      Row(
                        children: [
                          Icon(Icons.signal_cellular_alt_rounded,
                              size: 12, color: Colors.white),
                          SizedBox(width: 4),
                          Icon(Icons.wifi_rounded,
                              size: 12, color: Colors.white),
                          SizedBox(width: 4),
                          Icon(Icons.battery_full_rounded,
                              size: 12, color: Colors.white),
                        ],
                      ),
                    ],
                  ),
                  SizedBox(height: 10),
                  Row(
                    children: [
                      Icon(Icons.storefront_rounded,
                          size: 16, color: Colors.white),
                      SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          'Krishi Bhandar',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      Icon(Icons.notifications_none_rounded,
                          size: 16, color: Colors.white),
                    ],
                  ),
                ],
              ),
            ),
            // Phone Body
            Container(
              color: Colors.white,
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Live Section Preview',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFFECFDF5),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          _BannersViewState._placementLabel(_type)
                              .toUpperCase(),
                          style: const TextStyle(
                            fontSize: 8.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF059669),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      height: 118,
                      width: double.infinity,
                      color: const Color(0xFFF1F5F9),
                      child: imgUrl.isEmpty
                          ? const Center(
                              child: Icon(Icons.image_outlined,
                                  size: 32, color: Color(0xFF94A3B8)),
                            )
                          : ImagePreview(
                              url: imgUrl,
                              width: double.infinity,
                              height: 118,
                              fit: BoxFit.cover,
                              borderRadius: 0,
                              enableEnlarge: false,
                            ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: Color(0xFF64748B),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BannerTargetOption {
  final String slug;
  final String title;
  final String subtitle;
  final bool isActive;

  const _BannerTargetOption({
    required this.slug,
    required this.title,
    required this.subtitle,
    required this.isActive,
  });
}

class _BannerTargetPickerDialog extends StatelessWidget {
  final String title;
  final List<_BannerTargetOption> options;
  final String? selectedSlug;

  const _BannerTargetPickerDialog({
    required this.title,
    required this.options,
    required this.selectedSlug,
  });

  @override
  Widget build(BuildContext context) {
    var query = '';
    final scheme = Theme.of(context).colorScheme;
    return StatefulBuilder(
      builder: (context, setDialogState) {
        final normalizedQuery = query.trim().toLowerCase();
        final filtered = options
            .where((option) =>
                normalizedQuery.isEmpty ||
                option.title.toLowerCase().contains(normalizedQuery) ||
                option.slug.toLowerCase().contains(normalizedQuery) ||
                option.subtitle.toLowerCase().contains(normalizedQuery))
            .toList();
        return AlertDialog(
          title: Text(title),
          content: SizedBox(
            width: 520,
            height: 480,
            child: Column(
              children: [
                TextField(
                  autofocus: true,
                  decoration: const InputDecoration(
                    hintText: 'Search by name or slug',
                    prefixIcon: Icon(Icons.search_rounded),
                    isDense: true,
                  ),
                  onChanged: (value) => setDialogState(() => query = value),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: filtered.isEmpty
                      ? const Center(
                          child: Text('No matching catalogue entries.'))
                      : ListView.separated(
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) => const Divider(height: 1),
                          itemBuilder: (context, index) {
                            final option = filtered[index];
                            return ListTile(
                              dense: true,
                              title: Text(option.title,
                                  maxLines: 1, overflow: TextOverflow.ellipsis),
                              subtitle: Text(option.subtitle,
                                  maxLines: 1, overflow: TextOverflow.ellipsis),
                              trailing: selectedSlug == option.slug
                                  ? Icon(Icons.check_circle,
                                      color: scheme.primary)
                                  : null,
                              onTap: () => Navigator.of(context).pop(option),
                            );
                          },
                        ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Cancel')),
          ],
        );
      },
    );
  }
}

class _StudioTab extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _StudioTab({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 10),
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(
              color: selected ? const Color(0xFF16834B) : Colors.transparent,
              width: 2.2,
            ),
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 16,
              color:
                  selected ? const Color(0xFF16834B) : scheme.onSurfaceVariant,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  color: selected
                      ? const Color(0xFF16834B)
                      : scheme.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
