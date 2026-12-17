import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/network/api_client.dart';
import '../../logic/collections/collection_bloc.dart';
import '../../logic/collections/collection_event.dart';
import '../../logic/collections/collection_state.dart';
import '../../logic/products/product_bloc.dart';
import '../../logic/products/product_event.dart';
import '../../logic/products/product_state.dart';
import '../../logic/theme/theme_bloc.dart';
import '../../logic/theme/theme_state.dart';
import '../../models/collection_model.dart';
import '../../models/product_model.dart';
import '../../core/utils/image_upload_helper.dart';
import '../widgets/image_preview.dart';
import '../widgets/shimmer_loading.dart';

class CollectionsView extends StatefulWidget {
  final bool isEmbedded;
  const CollectionsView({super.key, this.isEmbedded = false});

  @override
  State<CollectionsView> createState() => _CollectionsViewState();
}

class _CollectionsViewState extends State<CollectionsView>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;
  final TextEditingController _searchController = TextEditingController();
  String _statusFilter = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showAddEditSubCollectionDialog({
    required BuildContext parentContext,
    SubCollectionModel? existingSub,
    VoidCallback? onDelete,
    required Function(SubCollectionModel updatedSub) onSave,
  }) {
    final nameCtl = TextEditingController(text: existingSub?.name ?? '');
    final slugCtl = TextEditingController(text: existingSub?.slug ?? '');
    final imgCtl = TextEditingController(text: existingSub?.image ?? '');
    var active = existingSub?.isActive ?? true;

    showDialog(
      context: parentContext,
      builder: (subCtx) => StatefulBuilder(
        builder: (dialogCtx, setSubState) {
          final isDark = Theme.of(dialogCtx).brightness == Brightness.dark;
          final primaryColor = Theme.of(dialogCtx).colorScheme.primary;
          final currentImg = imgCtl.text.trim();

          return AlertDialog(
            backgroundColor: isDark ? const Color(0xFF141A17) : Colors.white,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            titlePadding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            actionsPadding: const EdgeInsets.fromLTRB(20, 10, 20, 18),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: primaryColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    existingSub == null
                        ? Icons.add_photo_alternate_rounded
                        : Icons.edit_rounded,
                    color: primaryColor,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 10),
                Text(
                  existingSub == null
                      ? 'Add Sub-Collection'
                      : 'Edit Sub-Collection Details',
                  style: const TextStyle(
                      fontSize: 15.5, fontWeight: FontWeight.w700),
                ),
              ],
            ),
            content: SizedBox(
              width: 480,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Live Image Preview
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Container(
                          width: 64,
                          height: 64,
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF0B0F0D)
                                : const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: isDark
                                  ? const Color(0xFF222C27)
                                  : const Color(0xFFCBD5E1),
                            ),
                          ),
                          clipBehavior: Clip.antiAlias,
                          child: currentImg.isNotEmpty
                              ? ImagePreview(
                                  url: currentImg,
                                  width: 64,
                                  height: 64,
                                  fit: BoxFit.cover,
                                  enableEnlarge: true,
                                )
                              : const Center(
                                  child: Icon(Icons.image_outlined,
                                      size: 28, color: Color(0xFF94A3B8)),
                                ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                existingSub == null
                                    ? 'Create Sub-Collection'
                                    : 'Edit Sub-Collection Details',
                                style: const TextStyle(
                                    fontSize: 13, fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                'Upload a sub-collection image directly to Google Storage or paste URL below',
                                style: TextStyle(
                                    fontSize: 11,
                                    color: isDark
                                        ? const Color(0xFF94A3B8)
                                        : const Color(0xFF64748B)),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: TextField(
                            controller: nameCtl,
                            style: const TextStyle(fontSize: 13),
                            decoration: const InputDecoration(
                              labelText: 'Sub-Collection Name *',
                              hintText: 'e.g. Rice / Seeds',
                              isDense: true,
                            ),
                            onChanged: (v) {
                              if (slugCtl.text.isEmpty || existingSub == null) {
                                slugCtl.text = v
                                    .toLowerCase()
                                    .replaceAll(' ', '-')
                                    .replaceAll(RegExp(r'[^a-z0-9\-]'), '');
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 2,
                          child: TextField(
                            controller: slugCtl,
                            style: const TextStyle(fontSize: 13),
                            decoration: const InputDecoration(
                              labelText: 'Slug',
                              hintText: 'rice',
                              isDense: true,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF0B0F0D)
                            : const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                          'Product counts come from assigned products in the database.',
                          style: TextStyle(fontSize: 11)),
                    ),
                    const SizedBox(height: 12),

                    TextField(
                      controller: imgCtl,
                      style: const TextStyle(fontSize: 13),
                      onChanged: (_) => setSubState(() {}),
                      decoration: InputDecoration(
                        labelText: 'Sub-Collection Image URL (Google Bucket)',
                        hintText:
                            'https://storage.googleapis.com/... or paste image URL',
                        prefixIcon:
                            const Icon(Icons.image_search_rounded, size: 18),
                        suffixIcon: IconButton(
                          tooltip:
                              'Upload image to Krishi Bhandar Google Bucket',
                          icon: const Icon(Icons.cloud_upload_outlined,
                              color: Color(0xFF3B82F6), size: 18),
                          onPressed: () async {
                            final url =
                                await ImageUploadHelper.pickAndUploadImage(
                              context: dialogCtx,
                              folder: 'subcollection-image',
                            );
                            if (url != null && dialogCtx.mounted) {
                              setSubState(() {
                                imgCtl.text = url;
                              });
                            }
                          },
                        ),
                        isDense: true,
                      ),
                    ),
                    SwitchListTile(
                      title: const Text('Active in store'),
                      value: active,
                      onChanged: (value) => setSubState(() => active = value),
                    ),
                  ],
                ),
              ),
            ),
            actions: [
              if (onDelete != null)
                TextButton.icon(
                  style: TextButton.styleFrom(
                      foregroundColor: const Color(0xFFEF4444)),
                  icon: const Icon(Icons.delete_outline_rounded, size: 16),
                  label: const Text('Delete'),
                  onPressed: () {
                    onDelete();
                    Navigator.pop(subCtx);
                  },
                ),
              TextButton(
                  onPressed: () => Navigator.pop(subCtx),
                  child: const Text('Cancel')),
              ElevatedButton(
                onPressed: () {
                  final sName = nameCtl.text.trim();
                  if (sName.isEmpty) return;
                  final sSlug = slugCtl.text.trim().isNotEmpty
                      ? slugCtl.text.trim()
                      : sName
                          .toLowerCase()
                          .replaceAll(' ', '-')
                          .replaceAll(RegExp(r'[^a-z0-9\-]'), '');
                  final updated = SubCollectionModel(
                    id: existingSub?.id,
                    name: sName,
                    slug: sSlug,
                    image: imgCtl.text.trim().isNotEmpty
                        ? imgCtl.text.trim()
                        : null,
                    isActive: active,
                  );
                  onSave(updated);
                  Navigator.pop(subCtx);
                },
                child: Text(existingSub == null
                    ? 'Add Sub-Collection'
                    : 'Save Details'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showManageProductsDialog({
    required BuildContext parentContext,
    required String targetTitle,
    required String collectionId,
  }) {
    final productBloc = parentContext.read<ProductBloc>();
    final allProducts = <ProductModel>[];
    final selectedIds = <String>{};
    String searchQuery = '';
    bool savingAssignments = false;
    bool loadingProducts = true;
    bool catalogLoadStarted = false;
    String? catalogLoadError;

    showDialog(
      context: parentContext,
      builder: (dialogCtx) => StatefulBuilder(
        builder: (ctx, setDialogState) {
          if (!catalogLoadStarted) {
            catalogLoadStarted = true;
            Future<void>(() async {
              try {
                final loadedById = <String, ProductModel>{};
                var page = 1;
                var pages = 1;
                var expectedTotal = 0;

                // ProductBloc holds only the current admin-list page. Fetch the
                // complete, non-deleted catalog in bounded API pages instead.
                while (page <= pages) {
                  final result =
                      await productBloc.repository.getAdminProductsPage(
                    page: page,
                    limit: 500,
                    status: 'ALL',
                    includeDeleted: false,
                    sort: 'newest',
                  );
                  pages = result.pages > pages ? result.pages : pages;
                  expectedTotal = result.total;
                  for (final product in result.products) {
                    loadedById[product.id] = product;
                  }
                  if (result.products.isEmpty &&
                      loadedById.length < expectedTotal) {
                    throw StateError('The product list changed while loading.');
                  }
                  page++;
                }

                if (loadedById.length != expectedTotal) {
                  throw StateError('The product list changed while loading.');
                }
                if (!ctx.mounted) return;
                setDialogState(() {
                  allProducts
                    ..clear()
                    ..addAll(loadedById.values);
                  selectedIds
                    ..clear()
                    ..addAll(allProducts
                        .where((product) =>
                            product.assignedCollections.contains(collectionId))
                        .map((product) => product.id));
                  loadingProducts = false;
                  catalogLoadError = null;
                });
              } catch (error) {
                if (!ctx.mounted) return;
                setDialogState(() {
                  loadingProducts = false;
                  catalogLoadError = error.toString();
                });
              }
            });
          }
          final isDark = Theme.of(ctx).brightness == Brightness.dark;
          final primaryColor = Theme.of(ctx).colorScheme.primary;

          final filteredProducts = allProducts.where((p) {
            final matchesSearch = searchQuery.isEmpty ||
                p.title.toLowerCase().contains(searchQuery.toLowerCase()) ||
                p.brand.toLowerCase().contains(searchQuery.toLowerCase()) ||
                (p.sku != null &&
                    p.sku!.toLowerCase().contains(searchQuery.toLowerCase()));
            return matchesSearch;
          }).toList();

          return AlertDialog(
            backgroundColor: isDark ? const Color(0xFF141A17) : Colors.white,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            titlePadding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
            actionsPadding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF10B981).withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.inventory_2_outlined,
                      color: Color(0xFF10B981), size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Manage Products: $targetTitle',
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w700)),
                      Text(
                        'Select products to assign or remove from this collection / sub-collection',
                        style: TextStyle(
                            fontSize: 11.5,
                            color: isDark
                                ? const Color(0xFF94A3B8)
                                : const Color(0xFF64748B)),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: primaryColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    '${selectedIds.length} Selected',
                    style: TextStyle(
                        color: primaryColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
            content: SizedBox(
              width: 580,
              height: 480,
              child: Column(
                children: [
                  // Filter Bar
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          decoration: InputDecoration(
                            hintText: 'Search by title, brand, sku...',
                            prefixIcon: const Icon(Icons.search, size: 18),
                            isDense: true,
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 10),
                            border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8)),
                          ),
                          style: const TextStyle(fontSize: 12.5),
                          onChanged: (v) =>
                              setDialogState(() => searchQuery = v.trim()),
                        ),
                      ),
                      const SizedBox(width: 8),
                      TextButton.icon(
                        onPressed: () {
                          if (loadingProducts || savingAssignments) return;
                          setDialogState(() {
                            final visibleIds =
                                filteredProducts.map((p) => p.id);
                            selectedIds.addAll(visibleIds);
                          });
                        },
                        icon: const Icon(Icons.check_box_outlined, size: 16),
                        label: const Text('Select All',
                            style: TextStyle(fontSize: 11.5)),
                      ),
                      TextButton.icon(
                        onPressed: () {
                          if (loadingProducts || savingAssignments) return;
                          setDialogState(() {
                            final visibleIds =
                                filteredProducts.map((p) => p.id).toSet();
                            selectedIds
                                .removeWhere((id) => visibleIds.contains(id));
                          });
                        },
                        icon:
                            const Icon(Icons.check_box_outline_blank, size: 16),
                        label: const Text('Clear',
                            style: TextStyle(fontSize: 11.5)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  const Divider(height: 1),
                  // Products List
                  Expanded(
                    child: loadingProducts
                        ? const Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                CircularProgressIndicator(),
                                SizedBox(height: 12),
                                Text('Loading all products...'),
                              ],
                            ),
                          )
                        : catalogLoadError != null
                            ? Center(
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Text(
                                    'Could not load the complete product list. Close this dialog and try again.\n$catalogLoadError',
                                    textAlign: TextAlign.center,
                                  ),
                                ),
                              )
                            : filteredProducts.isEmpty
                                ? const Center(
                                    child: Text('No products match the filter.',
                                        style: TextStyle(
                                            fontSize: 12,
                                            color: Color(0xFF94A3B8))),
                                  )
                                : ListView.separated(
                                    itemCount: filteredProducts.length,
                                    separatorBuilder: (context, index) =>
                                        const Divider(height: 1),
                                    itemBuilder: (ctx, idx) {
                                      final p = filteredProducts[idx];
                                      final isSelected =
                                          selectedIds.contains(p.id);
                                      final imgUrl = p.images.isNotEmpty
                                          ? p.images.first
                                          : '';

                                      return CheckboxListTile(
                                        value: isSelected,
                                        activeColor: primaryColor,
                                        dense: true,
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                                horizontal: 8, vertical: 2),
                                        onChanged: savingAssignments
                                            ? null
                                            : (val) {
                                                setDialogState(() {
                                                  if (val == true) {
                                                    selectedIds.add(p.id);
                                                  } else {
                                                    selectedIds.remove(p.id);
                                                  }
                                                });
                                              },
                                        secondary: Container(
                                          width: 38,
                                          height: 38,
                                          decoration: BoxDecoration(
                                            color: isDark
                                                ? const Color(0xFF0B0F0D)
                                                : const Color(0xFFF1F5F9),
                                            borderRadius:
                                                BorderRadius.circular(6),
                                          ),
                                          clipBehavior: Clip.antiAlias,
                                          child: imgUrl.isNotEmpty
                                              ? ImagePreview(
                                                  url: imgUrl,
                                                  width: 38,
                                                  height: 38,
                                                  fit: BoxFit.cover)
                                              : const Icon(
                                                  Icons.inventory_2_outlined,
                                                  size: 20,
                                                  color: Color(0xFF94A3B8)),
                                        ),
                                        title: Text(p.title,
                                            style: const TextStyle(
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w600),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis),
                                        subtitle: Text(
                                          '₹${p.price.toStringAsFixed(0)} • ${p.brand.isNotEmpty ? p.brand : 'Krishi Bhandar'}',
                                          style: TextStyle(
                                              fontSize: 11,
                                              color: isDark
                                                  ? const Color(0xFF94A3B8)
                                                  : const Color(0xFF64748B)),
                                        ),
                                      );
                                    },
                                  ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(dialogCtx),
                  child: const Text('Cancel')),
              ElevatedButton.icon(
                icon: const Icon(Icons.save_rounded, size: 16),
                label: Text(selectedIds.length > 3000
                    ? 'Maximum 3000 products'
                    : 'Save Assignments (${selectedIds.length})'),
                onPressed: savingAssignments ||
                        loadingProducts ||
                        catalogLoadError != null ||
                        selectedIds.length > 3000
                    ? null
                    : () async {
                        setDialogState(() => savingAssignments = true);
                        final collectionBloc =
                            parentContext.read<CollectionBloc>();
                        try {
                          await collectionBloc.repository.setCollectionProducts(
                            collectionId,
                            selectedIds.toList(),
                          );
                        } catch (error) {
                          if (dialogCtx.mounted) {
                            setDialogState(() => savingAssignments = false);
                          }
                          if (parentContext.mounted) {
                            ScaffoldMessenger.of(parentContext).showSnackBar(
                              SnackBar(
                                content:
                                    Text('Failed to save assignments: $error'),
                                backgroundColor: const Color(0xFFEF4444),
                                behavior: SnackBarBehavior.floating,
                              ),
                            );
                          }
                          return;
                        }
                        if (!productBloc.isClosed) {
                          productBloc.add(const LoadProducts());
                        }
                        if (!collectionBloc.isClosed) {
                          collectionBloc.add(const LoadCollections());
                        }
                        if (dialogCtx.mounted) Navigator.pop(dialogCtx);
                        if (!parentContext.mounted) return;
                        ScaffoldMessenger.of(parentContext).showSnackBar(
                          SnackBar(
                            content: const Text('Assignments saved.'),
                            backgroundColor: const Color(0xFF10B981),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
              ),
            ],
          );
        },
      ),
    );
  }

  void _showAddEditCollectionModal({CollectionModel? existingCollection}) {
    final nameController =
        TextEditingController(text: existingCollection?.name ?? '');
    final slugController =
        TextEditingController(text: existingCollection?.slug ?? '');
    final descController =
        TextEditingController(text: existingCollection?.description ?? '');
    final bannerController =
        TextEditingController(text: existingCollection?.bannerImage ?? '');
    final stripBannerController =
        TextEditingController(text: existingCollection?.stripBanner ?? '');
    final bannerTitleController =
        TextEditingController(text: existingCollection?.bannerTitle ?? '');
    final priorityController = TextEditingController(
      text: existingCollection != null
          ? existingCollection.priority.toString()
          : '0',
    );

    // Copy existing subcollections so we can edit them
    List<SubCollectionModel> editableSubs = existingCollection != null
        ? List<SubCollectionModel>.from(existingCollection.subCollections)
        : [];

    bool isActive = existingCollection?.isActive ?? true;
    bool showInCollections = existingCollection?.showInCollections ?? true;
    bool showOnHome = existingCollection?.showOnHome ?? false;
    String homeOrderText = (existingCollection?.homeOrder ?? 0).toString();
    String headingType = existingCollection?.headingType ?? 'both';
    final bloc = context.read<CollectionBloc>();
    bool saving = false;
    String? saveError;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => StatefulBuilder(
        builder: (modalCtx, setModalState) {
          final isDark = Theme.of(modalCtx).brightness == Brightness.dark;
          final primaryColor = Theme.of(modalCtx).colorScheme.primary;
          final bannerUrl = bannerController.text.trim();
          final stripUrl = stripBannerController.text.trim();

          return AlertDialog(
            backgroundColor: isDark ? const Color(0xFF141A17) : Colors.white,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            titlePadding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            actionsPadding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
            title: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: primaryColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    existingCollection == null
                        ? Icons.collections_bookmark_rounded
                        : Icons.edit_note_rounded,
                    color: primaryColor,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        existingCollection == null
                            ? 'Add New Collection'
                            : 'Edit Collection',
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w700),
                      ),
                      Text(
                        'Configure main collection image, collection banner / text header, and sub-collections',
                        style: TextStyle(
                          fontSize: 11.5,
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
            content: SizedBox(
              width: 620,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Dual Banner Previews (Main & Strip)
                    Row(
                      children: [
                        // Collection Main Banner Preview
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Main Collection Image Preview',
                                  style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600)),
                              const SizedBox(height: 6),
                              Container(
                                height: 100,
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? const Color(0xFF0B0F0D)
                                      : const Color(0xFFF8FAFC),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: isDark
                                        ? const Color(0xFF222C27)
                                        : const Color(0xFFE2E8F0),
                                  ),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: bannerUrl.isNotEmpty
                                    ? ImagePreview(
                                        url: bannerUrl,
                                        width: double.infinity,
                                        height: 100,
                                        fit: BoxFit.cover,
                                        enableEnlarge: true,
                                      )
                                    : Center(
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Icon(Icons.image_outlined,
                                                size: 26,
                                                color: isDark
                                                    ? const Color(0xFF475569)
                                                    : const Color(0xFF94A3B8)),
                                            const SizedBox(height: 4),
                                            Text(
                                              'No Main Collection Image',
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: isDark
                                                    ? const Color(0xFF64748B)
                                                    : const Color(0xFF94A3B8),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 14),

                        // Strip Banner Preview
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Collection Banner Preview',
                                  style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600)),
                              const SizedBox(height: 6),
                              Container(
                                height: 100,
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? const Color(0xFF0B0F0D)
                                      : const Color(0xFFF8FAFC),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: isDark
                                        ? const Color(0xFF222C27)
                                        : const Color(0xFFE2E8F0),
                                  ),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: stripUrl.isNotEmpty
                                    ? ImagePreview(
                                        url: stripUrl,
                                        width: double.infinity,
                                        height: 100,
                                        fit: BoxFit.cover,
                                        enableEnlarge: true,
                                      )
                                    : Center(
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Icon(Icons.view_stream_outlined,
                                                size: 26,
                                                color: isDark
                                                    ? const Color(0xFF475569)
                                                    : const Color(0xFF94A3B8)),
                                            const SizedBox(height: 4),
                                            Text(
                                              'No Collection Banner',
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: isDark
                                                    ? const Color(0xFF64748B)
                                                    : const Color(0xFF94A3B8),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: TextField(
                            controller: nameController,
                            style: const TextStyle(fontSize: 13.5),
                            decoration: InputDecoration(
                              labelText: 'Collection Name *',
                              hintText: 'e.g. Shop by Crop or Monsoon Offers',
                              isDense: true,
                              filled: true,
                              fillColor: isDark
                                  ? const Color(0xFF0B0F0D)
                                  : const Color(0xFFF8FAFC),
                              border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8)),
                            ),
                            onChanged: (val) {
                              if (existingCollection == null) {
                                slugController.text = val
                                    .toLowerCase()
                                    .replaceAll(' ', '-')
                                    .replaceAll(RegExp(r'[^a-z0-9\-]'), '');
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: TextField(
                            controller: slugController,
                            style: const TextStyle(fontSize: 13.5),
                            decoration: InputDecoration(
                              labelText: 'Slug / Key *',
                              hintText: 'shop-by-crop',
                              isDense: true,
                              filled: true,
                              fillColor: isDark
                                  ? const Color(0xFF0B0F0D)
                                  : const Color(0xFFF8FAFC),
                              border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8)),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Header / Heading Style Selector
                    Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: DropdownButtonFormField<String>(
                            initialValue: headingType,
                            style: TextStyle(
                              fontSize: 13,
                              color: isDark ? Colors.white : Colors.black87,
                            ),
                            decoration: InputDecoration(
                              labelText: 'Heading Display Style',
                              isDense: true,
                              filled: true,
                              fillColor: isDark
                                  ? const Color(0xFF0B0F0D)
                                  : const Color(0xFFF8FAFC),
                              border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8)),
                            ),
                            items: const [
                              DropdownMenuItem(
                                  value: 'both',
                                  child:
                                      Text('Both (Strip Banner + Title Text)')),
                              DropdownMenuItem(
                                  value: 'strip_banner',
                                  child: Text('Strip Banner Heading')),
                              DropdownMenuItem(
                                  value: 'text',
                                  child: Text('Text Title Heading')),
                            ],
                            onChanged: (val) {
                              if (val != null) {
                                setModalState(() => headingType = val);
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 1,
                          child: TextField(
                            controller: priorityController,
                            keyboardType: TextInputType.number,
                            style: const TextStyle(fontSize: 13.5),
                            decoration: InputDecoration(
                              labelText: 'Priority',
                              hintText: '10',
                              isDense: true,
                              filled: true,
                              fillColor: isDark
                                  ? const Color(0xFF0B0F0D)
                                  : const Color(0xFFF8FAFC),
                              border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8)),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    TextField(
                      controller: bannerTitleController,
                      style: const TextStyle(fontSize: 13.5),
                      decoration: InputDecoration(
                        labelText: 'Banner / Header Title (Text Heading)',
                        hintText: 'Seasonal Agro Defense & Top Yield',
                        prefixIcon: const Icon(Icons.title_rounded, size: 18),
                        isDense: true,
                        filled: true,
                        fillColor: isDark
                            ? const Color(0xFF0B0F0D)
                            : const Color(0xFFF8FAFC),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                    const SizedBox(height: 12),

                    TextField(
                      controller: bannerController,
                      style: const TextStyle(fontSize: 13.5),
                      onChanged: (_) => setModalState(() {}),
                      decoration: InputDecoration(
                        labelText: 'Main Collection Image URL',
                        hintText:
                            'https://storage.googleapis.com/... or paste image URL',
                        prefixIcon: const Icon(Icons.image_outlined, size: 18),
                        suffixIcon: IconButton(
                          tooltip:
                              'Upload main collection image to Krishi Bhandar Google Bucket',
                          icon: const Icon(Icons.cloud_upload_outlined,
                              color: Color(0xFF3B82F6), size: 20),
                          onPressed: () async {
                            final url =
                                await ImageUploadHelper.pickAndUploadImage(
                              context: modalCtx,
                              folder: 'collection-banner',
                            );
                            if (url != null && modalCtx.mounted) {
                              setModalState(() {
                                bannerController.text = url;
                              });
                            }
                          },
                        ),
                        isDense: true,
                        filled: true,
                        fillColor: isDark
                            ? const Color(0xFF0B0F0D)
                            : const Color(0xFFF8FAFC),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                    const SizedBox(height: 12),

                    TextField(
                      controller: stripBannerController,
                      style: const TextStyle(fontSize: 13.5),
                      onChanged: (_) => setModalState(() {}),
                      decoration: InputDecoration(
                        labelText: 'Collection Banner URL',
                        hintText:
                            'https://storage.googleapis.com/... or paste collection banner URL',
                        prefixIcon:
                            const Icon(Icons.view_stream_outlined, size: 18),
                        suffixIcon: IconButton(
                          tooltip:
                              'Upload collection banner to Krishi Bhandar Google Bucket',
                          icon: const Icon(Icons.cloud_upload_outlined,
                              color: Color(0xFF3B82F6), size: 20),
                          onPressed: () async {
                            final url =
                                await ImageUploadHelper.pickAndUploadImage(
                              context: modalCtx,
                              folder: 'collection-strip',
                            );
                            if (url != null && modalCtx.mounted) {
                              setModalState(() {
                                stripBannerController.text = url;
                              });
                            }
                          },
                        ),
                        isDense: true,
                        filled: true,
                        fillColor: isDark
                            ? const Color(0xFF0B0F0D)
                            : const Color(0xFFF8FAFC),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                    const SizedBox(height: 12),

                    // Sub-Categories Section Editor
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF0B0F0D)
                            : const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isDark
                              ? const Color(0xFF222C27)
                              : const Color(0xFFE2E8F0),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Sub-Collections (${editableSubs.length})',
                                    style: const TextStyle(
                                        fontSize: 12.5,
                                        fontWeight: FontWeight.w700),
                                  ),
                                  Text(
                                    'Configure sub-collections and items for this collection',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: isDark
                                          ? const Color(0xFF94A3B8)
                                          : const Color(0xFF64748B),
                                    ),
                                  ),
                                ],
                              ),
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 6),
                                  minimumSize: Size.zero,
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                icon: const Icon(
                                    Icons.add_photo_alternate_rounded,
                                    size: 16),
                                label: const Text('Add Sub-Collection',
                                    style: TextStyle(fontSize: 11.5)),
                                onPressed: () {
                                  _showAddEditSubCollectionDialog(
                                    parentContext: modalCtx,
                                    onSave: (newSub) {
                                      setModalState(() {
                                        editableSubs.add(newSub);
                                      });
                                    },
                                  );
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          if (editableSubs.isEmpty)
                            Text(
                              'No sub-collections configured yet. Click "Add Sub-Collection" above.',
                              style: TextStyle(
                                fontSize: 11,
                                fontStyle: FontStyle.italic,
                                color: isDark
                                    ? const Color(0xFF64748B)
                                    : const Color(0xFF94A3B8),
                              ),
                            )
                          else
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children:
                                  editableSubs.asMap().entries.map((entry) {
                                final idx = entry.key;
                                final sub = entry.value;
                                return Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 5),
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? const Color(0xFF141A17)
                                        : Colors.white,
                                    borderRadius: BorderRadius.circular(8),
                                    border: Border.all(
                                      color: isDark
                                          ? const Color(0xFF222C27)
                                          : const Color(0xFFCBD5E1),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      if (sub.image != null &&
                                          sub.image!.isNotEmpty) ...[
                                        ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(4),
                                          child: ImagePreview(
                                            url: sub.image!,
                                            width: 24,
                                            height: 24,
                                            fit: BoxFit.cover,
                                            enableEnlarge: true,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                      ],
                                      Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            sub.name,
                                            style: const TextStyle(
                                                fontSize: 11.5,
                                                fontWeight: FontWeight.w700),
                                          ),
                                          if (sub.count != null &&
                                              sub.count!.isNotEmpty)
                                            Text(
                                              sub.count!,
                                              style: TextStyle(
                                                fontSize: 9.5,
                                                color: isDark
                                                    ? const Color(0xFF94A3B8)
                                                    : const Color(0xFF64748B),
                                              ),
                                            ),
                                        ],
                                      ),
                                      const SizedBox(width: 6),
                                      // Edit Sub Button
                                      InkWell(
                                        onTap: () {
                                          _showAddEditSubCollectionDialog(
                                            parentContext: modalCtx,
                                            existingSub: sub,
                                            onDelete: () {
                                              setModalState(() {
                                                editableSubs.removeAt(idx);
                                              });
                                            },
                                            onSave: (updatedSub) {
                                              setModalState(() {
                                                editableSubs[idx] = updatedSub;
                                              });
                                            },
                                          );
                                        },
                                        child: const Padding(
                                          padding: EdgeInsets.all(3),
                                          child: Icon(Icons.edit,
                                              size: 14,
                                              color: Color(0xFF3B82F6)),
                                        ),
                                      ),
                                      const SizedBox(width: 2),
                                      // Delete Sub Button
                                      InkWell(
                                        onTap: () {
                                          setModalState(() {
                                            editableSubs.removeAt(idx);
                                          });
                                        },
                                        child: const Padding(
                                          padding: EdgeInsets.all(3),
                                          child: Icon(Icons.close_rounded,
                                              size: 14,
                                              color: Color(0xFFEF4444)),
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              }).toList(),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    TextField(
                      controller: descController,
                      maxLines: 2,
                      style: const TextStyle(fontSize: 13.5),
                      decoration: InputDecoration(
                        labelText: 'Description (Optional)',
                        hintText: 'Brief summary of this product group',
                        isDense: true,
                        filled: true,
                        fillColor: isDark
                            ? const Color(0xFF0B0F0D)
                            : const Color(0xFFF8FAFC),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                    const SizedBox(height: 10),

                    SwitchListTile(
                      title: const Text('Active on Apps & Web',
                          style: TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w600)),
                      value: isActive,
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      onChanged: (val) {
                        setModalState(() => isActive = val);
                      },
                    ),
                    SwitchListTile(
                      title: const Text('Show in Collections section',
                          style: TextStyle(
                              fontSize: 13, fontWeight: FontWeight.w600)),
                      subtitle: const Text(
                          'When off, this collection can still be opened from a banner link.'),
                      value: showInCollections,
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      onChanged: (val) {
                        setModalState(() => showInCollections = val);
                      },
                    ),
                    SwitchListTile(
                      title: const Text('Show on Homepage'),
                      value: showOnHome,
                      contentPadding: EdgeInsets.zero,
                      onChanged: (value) => setModalState(() => showOnHome = value),
                    ),
                    if (showOnHome)
                      TextFormField(
                        initialValue: homeOrderText,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(labelText: 'Homepage order'),
                        onChanged: (value) => homeOrderText = value,
                      ),
                    if (saveError != null)
                      Text(saveError!,
                          style: TextStyle(
                              color: Theme.of(modalCtx).colorScheme.error)),
                  ],
                ),
              ),
            ),
            actions: [
              TextButton(
                  onPressed: saving ? null : () => Navigator.of(ctx).pop(),
                  child: const Text('Cancel')),
              ElevatedButton.icon(
                icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
                onPressed: saving
                    ? null
                    : () async {
                        final name = nameController.text.trim();
                        final slug = slugController.text.trim();
                        if (name.isEmpty) return;

                        final priority =
                            int.tryParse(priorityController.text.trim());
                        final homeOrder = int.tryParse(homeOrderText.trim());
                        if (showOnHome && (homeOrder == null || homeOrder < 0)) {
                          setModalState(() => saveError = 'Homepage order must be a non-negative whole number.');
                          return;
                        }
                        if (priority == null || priority < 0) {
                          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                              content: Text(
                                  'Priority must be a non-negative whole number.')));
                          return;
                        }

                        final collection = CollectionModel(
                          id: existingCollection?.id ?? '',
                          name: name,
                          slug: slug.isNotEmpty ? slug : name.toLowerCase(),
                          description: descController.text.trim(),
                          bannerImage: bannerController.text.trim(),
                          stripBanner: stripBannerController.text.trim(),
                          bannerTitle: bannerTitleController.text.trim(),
                          headingType: headingType,
                          priority: priority,
                          isActive: isActive,
                          showInCollections: showInCollections,
                          showOnHome: showOnHome,
                          homeOrder: homeOrder == null || homeOrder < 0 ? 0 : homeOrder,
                          version: existingCollection?.version,
                          subCollections: editableSubs,
                        );
                        setModalState(() {
                          saving = true;
                          saveError = null;
                        });
                        try {
                          if (existingCollection == null) {
                            await bloc.repository
                                .addCollection(collection.toJson());
                          } else {
                            await bloc.repository.updateCollection(
                                collection.id, collection.toJson());
                          }
                          if (!bloc.isClosed) bloc.add(const LoadCollections());
                          if (ctx.mounted) Navigator.of(ctx).pop();
                        } catch (error) {
                          final apiError = error is ApiException ? error : null;
                          final versionConflict = apiError?.statusCode == 409 &&
                              (apiError?.code ==
                                      'COLLECTION_VERSION_CONFLICT' ||
                                  apiError?.code == 'VERSION_CONFLICT');
                          if (versionConflict && !bloc.isClosed) {
                            bloc.add(const LoadCollections());
                          }
                          final conflictMessage = switch (apiError?.code) {
                            'SLUG_CONFLICT' =>
                              'This collection or one of its subcollections already uses this slug. Choose a unique slug.',
                            'COLLECTION_VERSION_CONFLICT' ||
                            'VERSION_CONFLICT' =>
                              'This collection changed elsewhere. Latest data has been reloaded; close and reopen it before saving again.',
                            'SUBCOLLECTION_IN_USE' =>
                              'This subcollection is used by products and cannot be removed.',
                            _ => null,
                          };
                          if (modalCtx.mounted) {
                            setModalState(() {
                              saving = false;
                              saveError = conflictMessage ??
                                  (apiError?.message ?? error.toString());
                            });
                          }
                        }
                      },
                label: Text(existingCollection == null
                    ? 'Create Collection'
                    : 'Save Changes'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _confirmDeleteCollection(CollectionModel col) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Collection?'),
        content: Text('Are you sure you want to delete "${col.name}"?'),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cancel')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFEF4444)),
            onPressed: () {
              context.read<CollectionBloc>().add(DeleteCollectionEvent(col.id));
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
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return BlocBuilder<ThemeBloc, ThemeState>(
      builder: (context, themeState) {
        return BlocBuilder<ProductBloc, ProductState>(
          builder: (context, productState) {
            return BlocBuilder<CollectionBloc, CollectionState>(
              builder: (context, collectionState) {
                final collections = collectionState.collections;
                final query = _searchController.text.toLowerCase().trim();
                final filtered = collections.where((c) {
                  final matchesQuery = query.isEmpty ||
                      c.name.toLowerCase().contains(query) ||
                      c.slug.toLowerCase().contains(query) ||
                      c.description.toLowerCase().contains(query);
                  final matchesStatus = _statusFilter.isEmpty ||
                      (_statusFilter == 'active' && c.isActive) ||
                      (_statusFilter == 'inactive' && !c.isActive);
                  return matchesQuery && matchesStatus;
                }).toList();

                return LayoutBuilder(
                  builder: (context, constraints) {
                    final isMobile = constraints.maxWidth < 700;

                    return SingleChildScrollView(
                      padding: EdgeInsets.all(
                          widget.isEmbedded ? (isMobile ? 12 : 16) : 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildCollectionHeader(
                            context: context,
                            isMobile: isMobile,
                            isDark: isDark,
                            totalCollections: collections.length,
                          ),
                          const SizedBox(height: 14),
                          if (collectionState.status ==
                              CollectionStatus.failure)
                            Container(
                              width: double.infinity,
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEF4444)
                                    .withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                    color: const Color(0xFFEF4444)
                                        .withValues(alpha: 0.35)),
                              ),
                              child: Row(children: [
                                Expanded(
                                    child: Text(
                                        collectionState.errorMessage ??
                                            'Could not load collections.',
                                        style: const TextStyle(
                                            color: Color(0xFFEF4444)))),
                                TextButton(
                                    onPressed: () => context
                                        .read<CollectionBloc>()
                                        .add(const LoadCollections()),
                                    child: const Text('Retry')),
                              ]),
                            ),
                          _buildCollectionFilterToolbar(
                            context: context,
                            isMobile: isMobile,
                            isDark: isDark,
                            scheme: scheme,
                            filteredCount: filtered.length,
                            totalCount: collections.length,
                          ),
                          const SizedBox(height: 14),
                          if (collectionState.isLoading)
                            LayoutBuilder(builder: (context, c) {
                              const gap = 14.0;
                              final cols = ((c.maxWidth + gap) / 300)
                                  .floor()
                                  .clamp(1, 4);
                              final w = (c.maxWidth - gap * (cols - 1)) / cols;
                              return Wrap(
                                spacing: gap,
                                runSpacing: gap,
                                children: List.generate(
                                  cols * 2,
                                  (_) => SizedBox(
                                    width: w,
                                    child: CategoryCardSkeleton(
                                      borderRadius: themeState.borderRadius,
                                    ),
                                  ),
                                ),
                              );
                            })
                          else if (filtered.isEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  vertical: 42, horizontal: 16),
                              decoration: BoxDecoration(
                                color: scheme.surface,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color:
                                      theme.dividerColor.withValues(alpha: .16),
                                ),
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.collections_bookmark_outlined,
                                    size: 42,
                                    color: scheme.onSurfaceVariant
                                        .withValues(alpha: .55),
                                  ),
                                  const SizedBox(height: 10),
                                  Text(
                                    collections.isEmpty
                                        ? 'No Collections Found'
                                        : 'No collections match your filters',
                                    style: theme.textTheme.titleSmall
                                        ?.copyWith(fontWeight: FontWeight.w700),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Create promotional groups or crop shelves for your store.',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            )
                          else
                            LayoutBuilder(
                              builder: (context, gridConstraints) {
                                const gap = 14.0;
                                final columns =
                                    ((gridConstraints.maxWidth + gap) / 310)
                                        .floor()
                                        .clamp(1, 4);
                                final rows = <Widget>[];
                                for (var i = 0;
                                    i < filtered.length;
                                    i += columns) {
                                  final slice =
                                      filtered.skip(i).take(columns).toList();
                                  if (rows.isNotEmpty) {
                                    rows.add(const SizedBox(height: gap));
                                  }
                                  rows.add(IntrinsicHeight(
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: List.generate(columns, (j) {
                                        if (j >= slice.length) {
                                          return const Expanded(
                                              child: SizedBox.shrink());
                                        }
                                        final col = slice[j];
                                        return Expanded(
                                          child: Padding(
                                            padding: EdgeInsets.only(
                                                left: j == 0 ? 0 : gap),
                                            child: _buildCollectionCard(
                                              context: context,
                                              col: col,
                                              isDark: isDark,
                                              scheme: scheme,
                                              primary: themeState
                                                  .currentPalette.primary,
                                            ),
                                          ),
                                        );
                                      }),
                                    ),
                                  ));
                                }
                                return Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: rows,
                                );
                              },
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

  Widget _buildCollectionHeader({
    required BuildContext context,
    required bool isMobile,
    required bool isDark,
    required int totalCollections,
  }) {
    final scheme = Theme.of(context).colorScheme;
    const accent = Color(0xFF7C3AED);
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
          child: const Icon(Icons.collections_bookmark_rounded,
              size: 20, color: accent),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Curated Collections & Sub-Collections',
                style: TextStyle(
                  fontSize: isMobile ? 15.5 : 17.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                  color: scheme.onSurface,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '$totalCollections collections · Manage crop shelves, banners & product assignments',
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
              ),
            ],
          ),
        ),
      ],
    );

    final addButton = FilledButton.icon(
      onPressed: () => _showAddEditCollectionModal(),
      style: FilledButton.styleFrom(
        backgroundColor: accent,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      icon: const Icon(Icons.add_rounded, size: 18),
      label: const Text(
        'Add Collection',
        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
      ),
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
                addButton,
              ],
            )
          : Row(
              children: [
                Expanded(child: titleBlock),
                const SizedBox(width: 14),
                addButton,
              ],
            ),
    );
  }

  Widget _buildCollectionFilterToolbar({
    required BuildContext context,
    required bool isMobile,
    required bool isDark,
    required ColorScheme scheme,
    required int filteredCount,
    required int totalCount,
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

    final hasFilters =
        _searchController.text.trim().isNotEmpty || _statusFilter.isNotEmpty;

    return Container(
      padding: EdgeInsets.all(isMobile ? 10 : 12),
      decoration: BoxDecoration(
        color: scheme.onSurface.withValues(alpha: isDark ? .04 : .025),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.dividerColor.withValues(alpha: .16)),
      ),
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          SizedBox(
            width: isMobile ? double.infinity : 300,
            child: TextField(
              controller: _searchController,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: scheme.onSurface,
              ),
              onChanged: (_) => setState(() {}),
              decoration: inputDec(
                hint: 'Search collections by title or slug...',
                icon: Icons.search_rounded,
                suffix: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear search',
                        icon: const Icon(Icons.close_rounded, size: 16),
                        onPressed: () =>
                            setState(() => _searchController.clear()),
                      ),
              ),
            ),
          ),
          SizedBox(
            width: isMobile ? double.infinity : 185,
            child: DropdownButtonFormField<String>(
              initialValue: _statusFilter,
              isExpanded: true,
              icon: Icon(Icons.keyboard_arrow_down_rounded,
                  size: 18, color: scheme.onSurfaceVariant),
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
                color: scheme.onSurface,
              ),
              decoration: inputDec(
                hint: 'All Statuses',
                icon: Icons.filter_list_rounded,
              ),
              items: const [
                DropdownMenuItem(value: '', child: Text('All Statuses')),
                DropdownMenuItem(value: 'active', child: Text('Active Only')),
                DropdownMenuItem(
                    value: 'inactive', child: Text('Inactive Only')),
              ],
              onChanged: (v) {
                if (v != null) setState(() => _statusFilter = v);
              },
            ),
          ),
          if (hasFilters)
            TextButton.icon(
              onPressed: () => setState(() {
                _searchController.clear();
                _statusFilter = '';
              }),
              icon: const Icon(Icons.restart_alt_rounded, size: 16),
              label: const Text('Reset'),
            ),
          Text(
            'Showing $filteredCount of $totalCount',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCollectionCard({
    required BuildContext context,
    required CollectionModel col,
    required bool isDark,
    required ColorScheme scheme,
    required Color primary,
  }) {
    final theme = Theme.of(context);
    final topImage =
        col.bannerImage.isNotEmpty ? col.bannerImage : (col.stripBanner ?? '');
    final activeColor =
        col.isActive ? const Color(0xFF16834B) : scheme.onSurfaceVariant;
    final headingLabel = col.headingType == 'strip_banner'
        ? 'Strip'
        : (col.headingType == 'text' ? 'Text' : 'Hybrid');

    return Container(
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: theme.dividerColor.withValues(alpha: .18)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            height: 108,
            color: scheme.onSurface.withValues(alpha: isDark ? .06 : .04),
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (topImage.isNotEmpty)
                  ImagePreview(
                    url: topImage,
                    width: double.infinity,
                    height: 108,
                    borderRadius: 0,
                    fit: BoxFit.cover,
                    enableEnlarge: true,
                    title: col.name,
                  )
                else
                  Center(
                    child: Icon(
                      Icons.collections_bookmark_outlined,
                      size: 28,
                      color: scheme.onSurfaceVariant.withValues(alpha: .55),
                    ),
                  ),
                Positioned(
                  top: 8,
                  right: 8,
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: scheme.surface.withValues(alpha: .92),
                      borderRadius: BorderRadius.circular(12),
                      border:
                          Border.all(color: activeColor.withValues(alpha: .45)),
                    ),
                    child: Text(
                      col.isActive ? 'Active' : 'Inactive',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: isDark && col.isActive
                            ? const Color(0xFF34D399)
                            : activeColor,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    col.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 14.5, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '/${col.slug}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                  if (col.description.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Text(
                      col.description,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: scheme.onSurfaceVariant.withValues(alpha: .85),
                      ),
                    ),
                  ],
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      _CollectionMetaPill(
                        icon: Icons.inventory_2_outlined,
                        label: '${col.productsCount} products',
                      ),
                      _CollectionMetaPill(
                        icon: Icons.low_priority_rounded,
                        label: 'Priority ${col.priority}',
                      ),
                      _CollectionMetaPill(
                        icon: Icons.view_compact_outlined,
                        label: headingLabel,
                      ),
                    ],
                  ),
                  const Spacer(),
                  const SizedBox(height: 12),
                  Divider(
                    height: 1,
                    color: theme.dividerColor.withValues(alpha: .14),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      Text(
                        'Sub-Collections (${col.subCollections.length})',
                        style: const TextStyle(
                            fontSize: 11, fontWeight: FontWeight.w700),
                      ),
                      InkWell(
                        onTap: () {
                          _showAddEditSubCollectionDialog(
                            parentContext: context,
                            onSave: (newSub) {
                              final updatedList = [
                                ...col.subCollections,
                                newSub
                              ];
                              context.read<CollectionBloc>().add(
                                    UpdateCollectionEvent(col.copyWith(
                                        subCollections: updatedList)),
                                  );
                            },
                          );
                        },
                        child: Text(
                          '+ Add Sub-Collection',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  if (col.subCollections.isEmpty)
                    Text(
                      'No sub-collections yet.',
                      style: TextStyle(
                        fontSize: 11,
                        color: scheme.onSurfaceVariant.withValues(alpha: .75),
                      ),
                    )
                  else
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: col.subCollections.asMap().entries.map((entry) {
                        final subIdx = entry.key;
                        final sub = entry.value;
                        final displaySubCount =
                            (sub.count != null && sub.count!.isNotEmpty)
                                ? sub.count!
                                : '${sub.productsCount} items';
                        return InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: () {
                            _showAddEditSubCollectionDialog(
                              parentContext: context,
                              existingSub: sub,
                              onDelete: () {
                                final updatedSubs =
                                    List<SubCollectionModel>.from(
                                        col.subCollections);
                                updatedSubs.removeAt(subIdx);
                                context.read<CollectionBloc>().add(
                                      UpdateCollectionEvent(col.copyWith(
                                          subCollections: updatedSubs)),
                                    );
                              },
                              onSave: (updatedSub) {
                                final updatedSubs =
                                    List<SubCollectionModel>.from(
                                        col.subCollections);
                                updatedSubs[subIdx] = updatedSub;
                                context.read<CollectionBloc>().add(
                                      UpdateCollectionEvent(col.copyWith(
                                          subCollections: updatedSubs)),
                                    );
                              },
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(
                              color: scheme.onSurface.withValues(alpha: .05),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                  color: theme.dividerColor
                                      .withValues(alpha: .18)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '${sub.name} · $displaySubCount',
                                  style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600),
                                ),
                                if (sub.id != null) ...[
                                  const SizedBox(width: 4),
                                  InkWell(
                                    onTap: () {
                                      _showManageProductsDialog(
                                        parentContext: context,
                                        targetTitle:
                                            '${col.name} > ${sub.name}',
                                        collectionId: sub.id!,
                                      );
                                    },
                                    child: const Icon(
                                      Icons.playlist_add_check_rounded,
                                      size: 14,
                                      color: Color(0xFF10B981),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        );
                      }).toList(),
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
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: TextButton(
                      onPressed: () {
                        _showManageProductsDialog(
                          parentContext: context,
                          targetTitle: col.name,
                          collectionId: col.id,
                        );
                      },
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      child: const Text(
                        'Manage products',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  tooltip: 'Edit Collection',
                  visualDensity: VisualDensity.compact,
                  onPressed: () =>
                      _showAddEditCollectionModal(existingCollection: col),
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline,
                      size: 18, color: Color(0xFFEF4444)),
                  tooltip: 'Delete Collection',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _confirmDeleteCollection(col),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CollectionMetaPill extends StatelessWidget {
  final IconData icon;
  final String label;
  const _CollectionMetaPill({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: scheme.onSurface.withValues(alpha: .05),
        borderRadius: BorderRadius.circular(7),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: scheme.onSurfaceVariant),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: scheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
