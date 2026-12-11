import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/network/api_client.dart';
import 'package:file_selector/file_selector.dart';
import '../../logic/categories/category_bloc.dart';
import '../../logic/categories/category_event.dart';
import '../../logic/categories/category_state.dart';
import '../../logic/products/product_bloc.dart';
import '../../logic/products/product_event.dart';
import '../../logic/products/product_state.dart';
import '../../models/product_model.dart';
import '../../logic/theme/theme_bloc.dart';
import '../../logic/theme/theme_state.dart';
import '../../models/category_model.dart';
import '../../core/utils/app_toast.dart';
import '../../core/utils/image_upload_helper.dart';
import '../widgets/image_preview.dart';
import '../widgets/shimmer_loading.dart';

class _CategorySummary extends StatelessWidget {
  const _CategorySummary({required this.categories});

  final List<CategoryModel> categories;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final subcategories = categories.fold<int>(
        0, (sum, category) => sum + category.subCategories.length);
    final products = categories.fold<int>(
        0, (sum, category) => sum + category.productsCount);
    CategoryModel? top;
    for (final category in categories) {
      if (category.productsCount > (top?.productsCount ?? 0) ||
          (top != null &&
              category.productsCount == top.productsCount &&
              category.name.toLowerCase().compareTo(top.name.toLowerCase()) <
                  0)) {
        top = category;
      }
    }
    final metrics = [
      (
        Icons.category_outlined,
        'Total Categories',
        '${categories.length}',
        const Color(0xFF16834B),
      ),
      (
        Icons.account_tree_outlined,
        'Total Sub-categories',
        '$subcategories',
        const Color(0xFF3567C8),
      ),
      (
        Icons.inventory_2_outlined,
        'Categorized Products',
        '$products',
        const Color(0xFF7552BD),
      ),
      (
        Icons.emoji_events_outlined,
        'Top Category',
        top?.name ?? '—',
        const Color(0xFFB65F13),
      ),
    ];

    return LayoutBuilder(builder: (context, constraints) {
      final columns = constraints.maxWidth >= 840
          ? 4
          : constraints.maxWidth >= 420
              ? 2
              : 1;
      const gap = 10.0;
      final rows = <Widget>[];
      for (var i = 0; i < metrics.length; i += columns) {
        final slice = metrics.skip(i).take(columns).toList();
        if (rows.isNotEmpty) rows.add(const SizedBox(height: gap));
        rows.add(IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: List.generate(columns, (j) {
              if (j >= slice.length) return const Expanded(child: SizedBox());
              final (icon, label, value, color) = slice[j];
              final fg = isDark ? Color.lerp(color, Colors.white, .32)! : color;
              return Expanded(
                child: Padding(
                  padding: EdgeInsets.only(left: j == 0 ? 0 : gap),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Color.alphaBlend(
                            color.withValues(alpha: isDark ? .10 : .05),
                            scheme.surface,
                          ),
                          scheme.surface,
                        ],
                      ),
                      border: Border.all(
                        color: color.withValues(alpha: isDark ? .24 : .18),
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: isDark ? .18 : .11),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: color.withValues(alpha: .25),
                            ),
                          ),
                          child: Icon(icon, color: fg, size: 18),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w600,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                value,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: scheme.onSurface,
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
      return Column(children: rows);
    });
  }
}

class CategoriesView extends StatefulWidget {
  final bool isEmbedded;
  const CategoriesView({super.key, this.isEmbedded = false});

  @override
  State<CategoriesView> createState() => _CategoriesViewState();
}

class _CategoriesViewState extends State<CategoriesView>
    with AutomaticKeepAliveClientMixin {
  final TextEditingController _searchController = TextEditingController();
  String _statusFilter = '';
  String? _selectedCategoryId;

  @override
  bool get wantKeepAlive => true;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _showAddEditCategoryModal({CategoryModel? existingCategory}) {
    final nameController =
        TextEditingController(text: existingCategory?.name ?? '');
    final slugController =
        TextEditingController(text: existingCategory?.slug ?? '');
    final titleController =
        TextEditingController(text: existingCategory?.title ?? '');
    final descController =
        TextEditingController(text: existingCategory?.description ?? '');
    final bannerController =
        TextEditingController(text: existingCategory?.bannerImage ?? '');
    final mainController =
        TextEditingController(text: existingCategory?.mainImage ?? '');
    var cataloguePdf = existingCategory?.cataloguePdf ?? '';
    XFile? selectedPdf;
    var pickingPdf = false;
    final orderController =
        TextEditingController(text: '${existingCategory?.displayOrder ?? 0}');
    bool isActive = existingCategory?.isActive ?? true;
    final children = [...?existingCategory?.subCategories];
    final bloc = context.read<CategoryBloc>();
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
          final mainUrl = mainController.text.trim();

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
                    existingCategory == null
                        ? Icons.category_rounded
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
                        existingCategory == null
                            ? 'Add New Category'
                            : 'Edit Category',
                        style: const TextStyle(
                            fontSize: 17, fontWeight: FontWeight.w700),
                      ),
                      Text(
                        'Update category banner, icon, and catalogue',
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
              width: 580,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Live Banner Previews Row
                    Row(
                      children: [
                        // Category Main Banner Preview
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Main Image Preview',
                                  style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600)),
                              const SizedBox(height: 6),
                              Container(
                                height: 110,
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
                                child: mainUrl.isNotEmpty
                                    ? ImagePreview(
                                        url: mainUrl,
                                        width: double.infinity,
                                        height: 110,
                                        fit: BoxFit.cover,
                                        enableEnlarge: true,
                                      )
                                    : Center(
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Icon(Icons.image_outlined,
                                                size: 28,
                                                color: isDark
                                                    ? const Color(0xFF475569)
                                                    : const Color(0xFF94A3B8)),
                                            const SizedBox(height: 4),
                                            Text(
                                              'No Main Image',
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

                        // Banner Image Preview
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Banner Image Preview',
                                  style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600)),
                              const SizedBox(height: 6),
                              Container(
                                height: 110,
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
                                        height: 110,
                                        fit: BoxFit.cover,
                                        enableEnlarge: true,
                                      )
                                    : Center(
                                        child: Column(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Icon(Icons.image_outlined,
                                                size: 28,
                                                color: isDark
                                                    ? const Color(0xFF475569)
                                                    : const Color(0xFF94A3B8)),
                                            const SizedBox(height: 4),
                                            Text(
                                              'No Banner Image',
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
                    const SizedBox(height: 14),

                    const SizedBox(height: 14),

                    Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: TextField(
                            controller: nameController,
                            style: const TextStyle(fontSize: 13.5),
                            decoration: InputDecoration(
                              labelText: 'Category Name *',
                              hintText: 'e.g. Fungicides',
                              isDense: true,
                              filled: true,
                              fillColor: isDark
                                  ? const Color(0xFF0B0F0D)
                                  : const Color(0xFFF8FAFC),
                              border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8)),
                            ),
                            onChanged: (val) {
                              if (existingCategory == null) {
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
                              hintText: 'fungicides',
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
                      controller: mainController,
                      style: const TextStyle(fontSize: 13.5),
                      onChanged: (_) => setModalState(() {}),
                      decoration: InputDecoration(
                        labelText: 'Main Category Image URL (Google Bucket)',
                        hintText:
                            'https://storage.googleapis.com/... or paste image URL',
                        prefixIcon: const Icon(Icons.image_outlined, size: 18),
                        suffixIcon: IconButton(
                          tooltip:
                              'Upload main image to Krishi Bhandar Google Bucket',
                          icon: const Icon(Icons.cloud_upload_outlined,
                              color: Color(0xFF3B82F6), size: 20),
                          onPressed: () async {
                            final url =
                                await ImageUploadHelper.pickAndUploadImage(
                              context: modalCtx,
                              folder: 'category-main',
                            );
                            if (url != null && modalCtx.mounted) {
                              setModalState(() {
                                mainController.text = url;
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
                      controller: bannerController,
                      style: const TextStyle(fontSize: 13.5),
                      onChanged: (_) => setModalState(() {}),
                      decoration: InputDecoration(
                        labelText: 'Banner Image URL (Google Bucket)',
                        hintText:
                            'https://storage.googleapis.com/... or paste banner URL',
                        prefixIcon:
                            const Icon(Icons.panorama_outlined, size: 18),
                        suffixIcon: IconButton(
                          tooltip:
                              'Upload banner image to Krishi Bhandar Google Bucket',
                          icon: const Icon(Icons.cloud_upload_outlined,
                              color: Color(0xFF3B82F6), size: 20),
                          onPressed: () async {
                            final url =
                                await ImageUploadHelper.pickAndUploadImage(
                              context: modalCtx,
                              folder: 'category-banner',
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
                      controller: titleController,
                      style: const TextStyle(fontSize: 13.5),
                      decoration: InputDecoration(
                        labelText: 'Banner / Header Title (Optional)',
                        hintText: 'Crop Disease Protection Solutions',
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

                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: const Icon(Icons.picture_as_pdf_outlined),
                      title: const Text('Catalogue PDF (optional)'),
                      subtitle: Text(selectedPdf?.name ??
                          (cataloguePdf.isEmpty
                              ? 'PDF only · Up to 10 MB'
                              : 'Catalogue attached')),
                      trailing: OutlinedButton.icon(
                        icon: const Icon(Icons.upload_file_outlined),
                        label: Text(
                            selectedPdf != null || cataloguePdf.isNotEmpty
                                ? 'Replace'
                                : 'Choose PDF'),
                        onPressed: saving || pickingPdf
                            ? null
                            : () async {
                                setModalState(() {
                                  pickingPdf = true;
                                  saveError = null;
                                });
                                try {
                                  final file =
                                      await openFile(acceptedTypeGroups: [
                                    const XTypeGroup(
                                      label: 'PDF documents',
                                      extensions: ['pdf'],
                                      mimeTypes: ['application/pdf'],
                                      uniformTypeIdentifiers: ['com.adobe.pdf'],
                                    ),
                                  ]);
                                  if (file == null || !modalCtx.mounted) return;
                                  final bytes = await file.length();
                                  if (bytes <= 0 ||
                                      bytes > 10 * 1024 * 1024 ||
                                      !file.name
                                          .toLowerCase()
                                          .endsWith('.pdf')) {
                                    throw const FormatException(
                                        'Choose a PDF file up to 10 MB.');
                                  }
                                  if (modalCtx.mounted) {
                                    setModalState(() => selectedPdf = file);
                                  }
                                } catch (error) {
                                  if (modalCtx.mounted) {
                                    setModalState(
                                        () => saveError = error.toString());
                                  }
                                } finally {
                                  if (modalCtx.mounted) {
                                    setModalState(() => pickingPdf = false);
                                  }
                                }
                              },
                      ),
                    ),
                    if (selectedPdf != null || cataloguePdf.isNotEmpty)
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: TextButton(
                          onPressed: saving || pickingPdf
                              ? null
                              : () => setModalState(() {
                                    selectedPdf = null;
                                    cataloguePdf = '';
                                  }),
                          child: const Text('Remove PDF'),
                        ),
                      ),
                    const SizedBox(height: 12),

                    TextField(
                      controller: descController,
                      maxLines: 2,
                      style: const TextStyle(fontSize: 13.5),
                      decoration: InputDecoration(
                        labelText: 'Description (Optional)',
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
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: orderController,
                            keyboardType: TextInputType.number,
                            style: const TextStyle(fontSize: 13.5),
                            decoration: InputDecoration(
                              labelText: 'Display order',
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
                        const SizedBox(width: 12),
                        Expanded(
                          child: SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            dense: true,
                            title: const Text('Active in store',
                                style: TextStyle(fontSize: 12)),
                            value: isActive,
                            onChanged: (value) =>
                                setModalState(() => isActive = value),
                          ),
                        ),
                      ],
                    ),
                    const Divider(),
                    Row(children: [
                      const Expanded(child: Text('Subcategories')),
                      TextButton.icon(
                        onPressed: saving
                            ? null
                            : () async {
                                final child = await _editSubcategory(modalCtx);
                                if (modalCtx.mounted && child != null) {
                                  setModalState(() => children.add(child));
                                }
                              },
                        icon: const Icon(Icons.add),
                        label: const Text('Add'),
                      ),
                    ]),
                    for (final (index, child) in children.indexed)
                      ListTile(
                        dense: true,
                        title: Text(child.name),
                        subtitle: Text(
                            '${child.isActive ? 'Active' : 'Inactive'} · Order ${child.displayOrder}'),
                        onTap: saving
                            ? null
                            : () async {
                                final updated =
                                    await _editSubcategory(modalCtx, child);
                                if (modalCtx.mounted && updated != null) {
                                  setModalState(
                                      () => children[index] = updated);
                                }
                              },
                        trailing: IconButton(
                          tooltip: 'Remove subcategory',
                          onPressed: saving
                              ? null
                              : () =>
                                  setModalState(() => children.removeAt(index)),
                          icon: const Icon(Icons.remove_circle_outline),
                        ),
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
                  onPressed: saving || pickingPdf
                      ? null
                      : () => Navigator.of(ctx).pop(),
                  child: const Text('Cancel')),
              ElevatedButton.icon(
                icon: const Icon(Icons.check_circle_outline_rounded, size: 18),
                onPressed: saving || pickingPdf
                    ? null
                    : () async {
                        final name = nameController.text.trim();
                        final slug = slugController.text.trim();
                        if (name.isEmpty) return;
                        final displayOrder =
                            int.tryParse(orderController.text.trim());
                        if (displayOrder == null || displayOrder < 0) {
                          AppToast.show(
                            modalCtx,
                            message:
                                'Display order must be a non-negative whole number.',
                            isError: true,
                          );
                          return;
                        }

                        final category = CategoryModel(
                          id: existingCategory?.id ?? '',
                          name: name,
                          slug: slug.isNotEmpty ? slug : name.toLowerCase(),
                          title: titleController.text.trim(),
                          description: descController.text.trim(),
                          bannerImage: bannerController.text.trim(),
                          mainImage: mainController.text.trim(),
                          cataloguePdf: cataloguePdf,
                          displayOrder: displayOrder,
                          isActive: isActive,
                          version: existingCategory?.version,
                          subCategories: children,
                        );
                        setModalState(() {
                          saving = true;
                          saveError = null;
                        });
                        try {
                          final file = selectedPdf;
                          if (file != null) {
                            cataloguePdf = await bloc.repository.uploadImage(
                              bytes: await file.readAsBytes(),
                              filename: file.name,
                              folder: 'category-catalogue',
                            );
                            selectedPdf = null;
                          }
                          final payload = category
                              .copyWith(cataloguePdf: cataloguePdf)
                              .toJson();
                          if (existingCategory == null) {
                            await bloc.repository.addCategory(payload);
                          } else {
                            await bloc.repository
                                .updateCategory(category.id, payload);
                          }
                          if (!bloc.isClosed) bloc.add(const LoadCategories());
                          if (ctx.mounted) Navigator.of(ctx).pop();
                        } catch (error) {
                          final apiError = error is ApiException ? error : null;
                          final versionConflict = apiError?.statusCode == 409 &&
                              (apiError?.code == 'CATEGORY_VERSION_CONFLICT' ||
                                  apiError?.code == 'VERSION_CONFLICT');
                          if (versionConflict && !bloc.isClosed) {
                            bloc.add(const LoadCategories());
                          }
                          final conflictMessage = switch (apiError?.code) {
                            'SLUG_CONFLICT' =>
                              'This category or one of its subcategories already uses this slug. Choose a unique slug.',
                            'CATEGORY_VERSION_CONFLICT' ||
                            'VERSION_CONFLICT' =>
                              'This category changed elsewhere. Latest data has been reloaded; close and reopen it before saving again.',
                            'SUBCATEGORY_IN_USE' =>
                              'This subcategory is used by products and cannot be removed.',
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
                label: Text(existingCategory == null
                    ? 'Create Category'
                    : 'Save Changes'),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<CategorySubcategoryModel?> _editSubcategory(BuildContext context,
      [CategorySubcategoryModel? existing]) {
    var name = existing?.name ?? '';
    var slug = existing?.slug ?? '';
    var order = '${existing?.displayOrder ?? 0}';
    var active = existing?.isActive ?? true;
    return showDialog<CategorySubcategoryModel>(
      context: context,
      builder: (ctx) => StatefulBuilder(builder: (ctx, refresh) {
        final displayOrder = int.tryParse(order);
        return AlertDialog(
          title:
              Text(existing == null ? 'Add Subcategory' : 'Edit Subcategory'),
          content: SizedBox(
            width: 360,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              TextFormField(
                  initialValue: name,
                  decoration: const InputDecoration(labelText: 'Name'),
                  onChanged: (value) => refresh(() => name = value)),
              TextFormField(
                  initialValue: slug,
                  decoration: const InputDecoration(labelText: 'Slug'),
                  onChanged: (value) => slug = value),
              TextFormField(
                  initialValue: order,
                  decoration: const InputDecoration(labelText: 'Display order'),
                  keyboardType: TextInputType.number,
                  onChanged: (value) => refresh(() => order = value)),
              SwitchListTile(
                  title: const Text('Active in store'),
                  value: active,
                  onChanged: (value) => refresh(() => active = value)),
            ]),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Cancel')),
            FilledButton(
              onPressed: name.trim().isEmpty ||
                      displayOrder == null ||
                      displayOrder < 0
                  ? null
                  : () {
                      Navigator.pop(
                          ctx,
                          CategorySubcategoryModel(
                              id: existing?.id ?? '',
                              name: name.trim(),
                              slug: slug.trim(),
                              displayOrder: displayOrder,
                              isActive: active));
                    },
              child: const Text('Apply'),
            ),
          ],
        );
      }),
    );
  }

  void _showManageCategoryProductsDialog({
    required BuildContext parentContext,
    required CategoryModel category,
  }) {
    final categoryBloc = parentContext.read<CategoryBloc>();
    final productBloc = parentContext.read<ProductBloc>();
    Future<List<ProductModel>> loadCatalog() async {
      final products = <String, ProductModel>{};
      var page = 1;
      while (true) {
        final result = await productBloc.repository.getAdminProductsPage(
          page: page,
          limit: 100,
          status: 'ALL',
          includeDeleted: false,
          sort: 'newest',
        );
        for (final product in result.products) {
          products[product.id] = product;
        }
        if (page >= result.pages && products.length == result.total) {
          return products.values.toList(growable: false);
        }
        if (page >= result.pages || result.products.isEmpty) {
          throw StateError('The catalog changed while loading.');
        }
        page++;
      }
    }

    final catalog = loadCatalog();
    showDialog(
      context: parentContext,
      barrierDismissible: false,
      builder: (dialogCtx) {
        return FutureBuilder<List<ProductModel>>(
          future: catalog,
          builder: (ctx, snapshot) {
            if (!snapshot.hasData) {
              return AlertDialog(
                title: Text('Manage Products: ${category.name}'),
                content: snapshot.hasError
                    ? const Text(
                        'Could not load the product catalog. Close and try again.')
                    : const LinearProgressIndicator(),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.of(dialogCtx).pop(),
                    child: const Text('Close'),
                  ),
                ],
              );
            }
            final allProducts = snapshot.requireData;
            return _CategoryProductSelectionDialog(
              category: category,
              allProducts: allProducts,
              onSave: (selectedIds) async {
                var failed = 0;
                for (final p in allProducts) {
                  if (!selectedIds.contains(p.id) ||
                      p.categoryId == category.id) {
                    continue;
                  }
                  try {
                    await categoryBloc.repository
                        .updateProduct(p.id, {'categoryId': category.id});
                  } catch (_) {
                    failed++;
                  }
                }
                if (!categoryBloc.isClosed) {
                  categoryBloc.add(const LoadCategories());
                }
                if (!productBloc.isClosed) {
                  productBloc.add(const LoadProducts());
                }
                return failed;
              },
            );
          },
        );
      },
    );
  }

  void _confirmDeleteCategory(CategoryModel cat) {
    final inUse = cat.productsCount > 0;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(inUse ? 'Category In Use' : 'Delete Category?'),
        content: Text(
          inUse
              ? '"${cat.name}" has ${cat.productsCount} product(s) assigned to it or its sub-categories. Reassign those products to another category first, or mark "${cat.name}" as inactive instead.'
              : 'Are you sure you want to delete "${cat.name}"?',
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(inUse ? 'Close' : 'Cancel')),
          if (!inUse)
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFEF4444)),
              onPressed: () {
                context.read<CategoryBloc>().add(DeleteCategoryEvent(cat.id));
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
        return BlocBuilder<CategoryBloc, CategoryState>(
          builder: (context, categoryState) {
            return BlocBuilder<ProductBloc, ProductState>(
              builder: (context, productState) {
                final categories = categoryState.categories;
                final query = _searchController.text.trim().toLowerCase();
                final filtered = categories.where((c) {
                  final matchesQuery = query.isEmpty ||
                      c.name.toLowerCase().contains(query) ||
                      c.slug.toLowerCase().contains(query) ||
                      c.subCategories
                          .any((s) => s.name.toLowerCase().contains(query));
                  final matchesStatus = _statusFilter.isEmpty ||
                      (_statusFilter == 'active' && c.isActive) ||
                      (_statusFilter == 'inactive' && !c.isActive);
                  return matchesQuery && matchesStatus;
                }).toList();

                final selectedCat = _selectedCategoryId == null
                    ? null
                    : categories
                        .where((c) => c.id == _selectedCategoryId)
                        .cast<CategoryModel?>()
                        .firstWhere((_) => true, orElse: () => null);

                return LayoutBuilder(
                  builder: (context, constraints) {
                    final width = constraints.maxWidth;
                    final isMobile = width < 700;
                    final showSplitPanel = width >= 960 && selectedCat != null;

                    return SingleChildScrollView(
                      padding: EdgeInsets.all(
                          widget.isEmbedded ? (isMobile ? 12 : 16) : 20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildHeader(
                            context: context,
                            isMobile: isMobile,
                            isDark: isDark,
                            primary: themeState.currentPalette.primary,
                            totalCategories: categories.length,
                          ),
                          const SizedBox(height: 14),
                          if (categoryState.status == CategoryStatus.failure)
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
                                        categoryState.errorMessage ??
                                            'Could not load categories.',
                                        style: const TextStyle(
                                            color: Color(0xFFEF4444)))),
                                TextButton(
                                    onPressed: () => context
                                        .read<CategoryBloc>()
                                        .add(const LoadCategories()),
                                    child: const Text('Retry')),
                              ]),
                            ),
                          if (categories.isNotEmpty ||
                              categoryState.status ==
                                  CategoryStatus.success) ...[
                            _CategorySummary(categories: categories),
                            const SizedBox(height: 14),
                          ],
                          _buildFilterToolbar(
                            context: context,
                            isMobile: isMobile,
                            isDark: isDark,
                            scheme: scheme,
                            filteredCount: filtered.length,
                            totalCount: categories.length,
                          ),
                          const SizedBox(height: 14),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                flex: showSplitPanel ? 3 : 1,
                                child: LayoutBuilder(
                                    builder: (context, gridConstraints) {
                                  const gap = 12.0;
                                  final columns =
                                      ((gridConstraints.maxWidth + gap) / 300)
                                          .floor()
                                          .clamp(1, showSplitPanel ? 2 : 4);
                                  final cardWidth = (gridConstraints.maxWidth -
                                          gap * (columns - 1)) /
                                      columns;
                                  if (!categoryState.isLoading &&
                                      filtered.isEmpty) {
                                    return Container(
                                      padding: const EdgeInsets.symmetric(
                                          vertical: 42, horizontal: 16),
                                      decoration: BoxDecoration(
                                        color: scheme.surface,
                                        borderRadius: BorderRadius.circular(14),
                                        border: Border.all(
                                          color: theme.dividerColor
                                              .withValues(alpha: .16),
                                        ),
                                      ),
                                      child: Center(
                                        child: Text(
                                          categoryState.status ==
                                                  CategoryStatus.failure
                                              ? 'Category directory unavailable.'
                                              : categories.isEmpty
                                                  ? 'No categories yet.'
                                                  : 'No categories match your filters.',
                                          style: TextStyle(
                                              color: scheme.onSurfaceVariant),
                                        ),
                                      ),
                                    );
                                  }
                                  if (categoryState.isLoading) {
                                    return Wrap(
                                      spacing: gap,
                                      runSpacing: gap,
                                      children: [
                                        for (var i = 0; i < columns * 2; i++)
                                          SizedBox(
                                            width: cardWidth,
                                            child: CategoryCardSkeleton(
                                              borderRadius:
                                                  themeState.borderRadius,
                                            ),
                                          ),
                                      ],
                                    );
                                  }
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
                                          final category = slice[j];
                                          return Expanded(
                                            child: Padding(
                                              padding: EdgeInsets.only(
                                                  left: j == 0 ? 0 : gap),
                                              child: _CategoryDirectoryCard(
                                                category: category,
                                                selected: _selectedCategoryId ==
                                                        category.id &&
                                                    width >= 960,
                                                onTap: () {
                                                  if (width < 960) {
                                                    _showMobileCategoryDetails(
                                                      category: category,
                                                      allProducts: productState
                                                          .allProducts,
                                                    );
                                                  } else {
                                                    setState(() {
                                                      _selectedCategoryId =
                                                          _selectedCategoryId ==
                                                                  category.id
                                                              ? null
                                                              : category.id;
                                                    });
                                                  }
                                                },
                                                onManage: () =>
                                                    _showManageCategoryProductsDialog(
                                                  parentContext: context,
                                                  category: category,
                                                ),
                                                onEdit: () =>
                                                    _showAddEditCategoryModal(
                                                  existingCategory: category,
                                                ),
                                                onDelete: () =>
                                                    _confirmDeleteCategory(
                                                        category),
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
                                }),
                              ),
                              if (showSplitPanel) ...[
                                const SizedBox(width: 16),
                                Expanded(
                                  flex: 2,
                                  child: _CategoryDetailsPanel(
                                    category: selectedCat,
                                    allProducts: productState.allProducts,
                                    onClose: () => setState(
                                        () => _selectedCategoryId = null),
                                    onManage: () =>
                                        _showManageCategoryProductsDialog(
                                      parentContext: context,
                                      category: selectedCat,
                                    ),
                                    onEdit: () => _showAddEditCategoryModal(
                                      existingCategory: selectedCat,
                                    ),
                                    onDelete: () =>
                                        _confirmDeleteCategory(selectedCat),
                                  ),
                                ),
                              ],
                            ],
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

  Widget _buildHeader({
    required BuildContext context,
    required bool isMobile,
    required bool isDark,
    required Color primary,
    required int totalCategories,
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
          child: Icon(Icons.category_rounded, size: 20, color: primary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Categories',
                style: TextStyle(
                  fontSize: isMobile ? 16 : 18,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.3,
                  color: scheme.onSurface,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '$totalCategories categories · Organize products, sub-categories & storefront visibility',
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
      onPressed: () => _showAddEditCategoryModal(),
      style: FilledButton.styleFrom(
        backgroundColor: primary,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      icon: const Icon(Icons.add_rounded, size: 18),
      label: const Text(
        'Add category',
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

  Widget _buildFilterToolbar({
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

    final searchField = TextField(
      controller: _searchController,
      style: TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w500,
        color: scheme.onSurface,
      ),
      onChanged: (_) => setState(() {}),
      decoration: inputDec(
        hint: 'Search category or sub-category...',
        icon: Icons.search_rounded,
        suffix: _searchController.text.isEmpty
            ? null
            : IconButton(
                tooltip: 'Clear search',
                icon: const Icon(Icons.close_rounded, size: 16),
                onPressed: () => setState(() => _searchController.clear()),
              ),
      ),
    );

    final statusDropdown = DropdownButtonFormField<String>(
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
        DropdownMenuItem(value: 'inactive', child: Text('Inactive Only')),
      ],
      onChanged: (v) {
        if (v != null) setState(() => _statusFilter = v);
      },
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
            child: searchField,
          ),
          SizedBox(
            width: isMobile ? double.infinity : 185,
            child: statusDropdown,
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

  void _showMobileCategoryDetails({
    required CategoryModel category,
    required List<ProductModel> allProducts,
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => DraggableScrollableSheet(
        initialChildSize: 0.72,
        minChildSize: 0.45,
        maxChildSize: 0.92,
        builder: (_, scrollController) => Container(
          decoration: BoxDecoration(
            color: Theme.of(ctx).colorScheme.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: SingleChildScrollView(
            controller: scrollController,
            padding: const EdgeInsets.all(16),
            child: _CategoryDetailsPanel(
              category: category,
              allProducts: allProducts,
              onClose: () => Navigator.of(ctx).pop(),
              onManage: () {
                Navigator.of(ctx).pop();
                _showManageCategoryProductsDialog(
                  parentContext: context,
                  category: category,
                );
              },
              onEdit: () {
                Navigator.of(ctx).pop();
                _showAddEditCategoryModal(existingCategory: category);
              },
              onDelete: () {
                Navigator.of(ctx).pop();
                _confirmDeleteCategory(category);
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _CategoryDirectoryCard extends StatefulWidget {
  const _CategoryDirectoryCard({
    required this.category,
    required this.selected,
    required this.onTap,
    required this.onManage,
    required this.onEdit,
    required this.onDelete,
  });

  final CategoryModel category;
  final bool selected;
  final VoidCallback onTap;
  final VoidCallback onManage;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  @override
  State<_CategoryDirectoryCard> createState() => _CategoryDirectoryCardState();
}

class _CategoryDirectoryCardState extends State<_CategoryDirectoryCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final category = widget.category;
    final bannerUrl = category.bannerImage?.trim() ?? '';
    final mainUrl = category.mainImage?.trim() ?? '';
    final primaryImage = mainUrl.isNotEmpty ? mainUrl : bannerUrl;
    final description = category.description?.trim() ?? '';
    final hasPdf = category.cataloguePdf?.isNotEmpty ?? false;
    final activeColor =
        category.isActive ? const Color(0xFF16834B) : colors.onSurfaceVariant;
    final highlight = _hovered || widget.selected;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: SystemMouseCursors.click,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        decoration: BoxDecoration(
          color: colors.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: widget.selected
                ? colors.primary.withValues(alpha: .7)
                : highlight
                    ? colors.primary.withValues(alpha: .38)
                    : theme.dividerColor.withValues(alpha: .18),
            width: widget.selected ? 1.5 : 1,
          ),
          boxShadow: [
            if (highlight)
              BoxShadow(
                color: colors.primary.withValues(alpha: isDark ? .14 : .08),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(13),
          child: Material(
            type: MaterialType.transparency,
            child: InkWell(
              onTap: widget.onTap,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                width: 84,
                                height: 84,
                                decoration: BoxDecoration(
                                  color: primaryImage.isEmpty
                                      ? colors.primary
                                          .withValues(alpha: isDark ? .10 : .05)
                                      : colors.onSurface.withValues(
                                          alpha: isDark ? .05 : .03),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: theme.dividerColor
                                        .withValues(alpha: .18),
                                  ),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: primaryImage.isEmpty
                                    ? Center(
                                        child: Icon(
                                          Icons.category_outlined,
                                          size: 28,
                                          color: colors.primary
                                              .withValues(alpha: .7),
                                        ),
                                      )
                                    : ImagePreview(
                                        url: primaryImage,
                                        width: 84,
                                        height: 84,
                                        fit: BoxFit.cover,
                                        borderRadius: 0,
                                        enableEnlarge: false,
                                        title: category.name,
                                      ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 8, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: activeColor.withValues(
                                                alpha: isDark ? .16 : .10),
                                            borderRadius:
                                                BorderRadius.circular(20),
                                            border: Border.all(
                                              color: activeColor.withValues(
                                                  alpha: .35),
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Container(
                                                width: 6,
                                                height: 6,
                                                decoration: BoxDecoration(
                                                  color: isDark &&
                                                          category.isActive
                                                      ? const Color(0xFF34D399)
                                                      : activeColor,
                                                  shape: BoxShape.circle,
                                                ),
                                              ),
                                              const SizedBox(width: 5),
                                              Text(
                                                category.isActive
                                                    ? 'Active'
                                                    : 'Inactive',
                                                style: TextStyle(
                                                  fontSize: 10.5,
                                                  fontWeight: FontWeight.w700,
                                                  color: isDark &&
                                                          category.isActive
                                                      ? const Color(0xFF34D399)
                                                      : activeColor,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const Spacer(),
                                        if (hasPdf)
                                          Tooltip(
                                            message: 'Catalogue PDF attached',
                                            child: Container(
                                              padding: const EdgeInsets.all(4),
                                              decoration: BoxDecoration(
                                                color: colors.onSurface
                                                    .withValues(alpha: .06),
                                                borderRadius:
                                                    BorderRadius.circular(7),
                                                border: Border.all(
                                                  color: theme.dividerColor
                                                      .withValues(alpha: .2),
                                                ),
                                              ),
                                              child: Icon(
                                                Icons.picture_as_pdf_outlined,
                                                size: 13,
                                                color: colors.onSurfaceVariant,
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                    const SizedBox(height: 8),
                                    Row(
                                      children: [
                                        if (mainUrl.isNotEmpty &&
                                            bannerUrl.isNotEmpty)
                                          Container(
                                            width: 22,
                                            height: 22,
                                            margin:
                                                const EdgeInsets.only(right: 6),
                                            decoration: BoxDecoration(
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                              border: Border.all(
                                                color: theme.dividerColor
                                                    .withValues(alpha: .2),
                                              ),
                                            ),
                                            clipBehavior: Clip.antiAlias,
                                            child: ImagePreview(
                                              url: bannerUrl,
                                              width: 22,
                                              height: 22,
                                              fit: BoxFit.cover,
                                              borderRadius: 0,
                                              enableEnlarge: false,
                                              title: category.name,
                                            ),
                                          ),
                                        Expanded(
                                          child: Text(
                                            category.name,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 15,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '/${category.slug}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        color: colors.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            description.isEmpty
                                ? 'No description'
                                : description,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              height: 1.35,
                              color: colors.onSurfaceVariant
                                  .withValues(alpha: .85),
                            ),
                          ),
                          const Spacer(),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Flexible(
                                child: _MetaPill(
                                  icon: Icons.inventory_2_outlined,
                                  label:
                                      '${category.productsCount} ${category.productsCount == 1 ? 'product' : 'products'}',
                                ),
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: _MetaPill(
                                  icon: Icons.account_tree_outlined,
                                  label: '${category.subCategories.length} sub',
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
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    child: Row(
                      children: [
                        Expanded(
                          child: Align(
                            alignment: AlignmentDirectional.centerStart,
                            child: TextButton.icon(
                              onPressed: widget.onManage,
                              icon: const Icon(Icons.tune_rounded, size: 14),
                              label: const Text(
                                'Manage products',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              style: TextButton.styleFrom(
                                visualDensity: VisualDensity.compact,
                                padding:
                                    const EdgeInsets.symmetric(horizontal: 8),
                              ),
                            ),
                          ),
                        ),
                        IconButton(
                          onPressed: widget.onEdit,
                          tooltip: 'Edit category',
                          visualDensity: VisualDensity.compact,
                          icon: const Icon(Icons.edit_outlined, size: 18),
                        ),
                        PopupMenuButton<String>(
                          tooltip: 'More category actions',
                          padding: EdgeInsets.zero,
                          iconSize: 18,
                          onSelected: (_) => widget.onDelete(),
                          itemBuilder: (_) => const [
                            PopupMenuItem(
                              value: 'delete',
                              child: Text('Delete category'),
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
        ),
      ),
    );
  }
}

class _MetaPill extends StatelessWidget {
  final IconData icon;
  final String label;
  const _MetaPill({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: scheme.onSurface.withValues(alpha: .05),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12.5, color: scheme.onSurfaceVariant),
          const SizedBox(width: 4),
          Flexible(
              child: Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: scheme.onSurfaceVariant,
            ),
          )),
        ],
      ),
    );
  }
}

class _CategoryDetailsPanel extends StatelessWidget {
  final CategoryModel category;
  final List<ProductModel> allProducts;
  final VoidCallback onClose;
  final VoidCallback onManage;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _CategoryDetailsPanel({
    required this.category,
    required this.allProducts,
    required this.onClose,
    required this.onManage,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final banner = category.bannerImage?.trim() ?? '';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: theme.dividerColor.withValues(alpha: .18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      category.name,
                      style: const TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w800),
                    ),
                    Text(
                      '/${category.slug}',
                      style: TextStyle(
                          fontSize: 12, color: scheme.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              IconButton(
                tooltip: 'Close details',
                onPressed: onClose,
                icon: const Icon(Icons.close_rounded, size: 18),
              ),
            ],
          ),
          if (banner.isNotEmpty) ...[
            const SizedBox(height: 12),
            Center(
              child: Container(
                width: 136,
                height: 136,
                decoration: BoxDecoration(
                  color: scheme.onSurface.withValues(alpha: isDark ? .06 : .04),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: theme.dividerColor.withValues(alpha: .18),
                  ),
                ),
                clipBehavior: Clip.antiAlias,
                child: ImagePreview(
                  url: banner,
                  width: 136,
                  height: 136,
                  fit: BoxFit.cover,
                  borderRadius: 0,
                  enableEnlarge: true,
                  title: category.name,
                ),
              ),
            ),
          ],
          const SizedBox(height: 12),
          Text(
            (category.description?.trim().isNotEmpty ?? false)
                ? category.description!.trim()
                : 'No description provided.',
            style: TextStyle(fontSize: 12.5, color: scheme.onSurfaceVariant),
          ),
          const SizedBox(height: 14),
          Text(
            'Sub-categories (${category.subCategories.length})',
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          if (category.subCategories.isEmpty)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: scheme.onSurface.withValues(alpha: .04),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'No sub-categories yet. Use Edit category to add sub-categories.',
                style: TextStyle(fontSize: 12, color: scheme.onSurfaceVariant),
              ),
            )
          else
            ...category.subCategories.map((sub) {
              final subCount =
                  allProducts.where((p) => p.categoryId == sub.id).length;
              return Container(
                margin: const EdgeInsets.only(bottom: 6),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: scheme.onSurface.withValues(alpha: .04),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: theme.dividerColor.withValues(alpha: .12)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.subdirectory_arrow_right_rounded,
                        size: 16, color: scheme.primary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            sub.name,
                            style: const TextStyle(
                                fontSize: 12.5, fontWeight: FontWeight.w600),
                          ),
                          if (sub.slug.isNotEmpty)
                            Text(
                              '/${sub.slug}',
                              style: TextStyle(
                                  fontSize: 11, color: scheme.onSurfaceVariant),
                            ),
                        ],
                      ),
                    ),
                    if (allProducts.isNotEmpty)
                      Text(
                        '$subCount items',
                        style: TextStyle(
                            fontSize: 11.5, color: scheme.onSurfaceVariant),
                      ),
                  ],
                ),
              );
            }),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              FilledButton.icon(
                onPressed: onManage,
                icon: const Icon(Icons.inventory_2_outlined, size: 16),
                label: const Text('Manage products'),
              ),
              OutlinedButton.icon(
                onPressed: onEdit,
                icon: const Icon(Icons.edit_outlined, size: 16),
                label: const Text('Edit'),
              ),
              TextButton.icon(
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline,
                    size: 16, color: Color(0xFFEF4444)),
                label: const Text('Delete',
                    style: TextStyle(color: Color(0xFFEF4444))),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _CategoryProductSelectionDialog extends StatefulWidget {
  final CategoryModel category;
  final List<ProductModel> allProducts;
  final Future<int> Function(Set<String> selectedProductIds) onSave;

  const _CategoryProductSelectionDialog({
    required this.category,
    required this.allProducts,
    required this.onSave,
  });

  @override
  State<_CategoryProductSelectionDialog> createState() =>
      _CategoryProductSelectionDialogState();
}

class _CategoryProductSelectionDialogState
    extends State<_CategoryProductSelectionDialog> {
  late Set<String> _selectedProductIds;
  String _searchQuery = '';
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _selectedProductIds = {};
    for (final p in widget.allProducts) {
      final isAssigned = p.categoryId == widget.category.id;
      if (isAssigned) {
        _selectedProductIds.add(p.id);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryColor = const Color(0xFF059669);

    final filteredProducts = widget.allProducts.where((p) {
      if (_searchQuery.isEmpty) return true;
      final q = _searchQuery.toLowerCase();
      return p.title.toLowerCase().contains(q) ||
          p.brand.toLowerCase().contains(q) ||
          p.tags.any((t) => t.toLowerCase().contains(q));
    }).toList();

    final selectableIds = filteredProducts
        .where((p) => p.categoryId != widget.category.id)
        .map((p) => p.id)
        .toList();
    final allSelected = selectableIds.isNotEmpty &&
        selectableIds.every(_selectedProductIds.contains);

    return AlertDialog(
      backgroundColor: isDark ? const Color(0xFF141A17) : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      titlePadding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
      contentPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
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
              Icons.playlist_add_check_circle_rounded,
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
                  'Manage Products: ${widget.category.name}',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w700),
                ),
                Text(
                  '${_selectedProductIds.length} of ${widget.allProducts.length} products selected',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: primaryColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      content: SizedBox(
        width: 650,
        height: 480,
        child: Column(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(
                  height: 38,
                  child: TextField(
                    style: const TextStyle(fontSize: 13),
                    decoration: InputDecoration(
                      hintText: 'Search products by name, brand, or tag...',
                      prefixIcon: const Icon(Icons.search_rounded, size: 18),
                      isDense: true,
                      filled: true,
                      fillColor: isDark
                          ? const Color(0xFF0B0F0D)
                          : const Color(0xFFF8FAFC),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 8),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                        borderSide: BorderSide(
                            color: isDark
                                ? const Color(0xFF222C27)
                                : const Color(0xFFE2E8F0)),
                      ),
                    ),
                    onChanged: (val) =>
                        setState(() => _searchQuery = val.trim()),
                  ),
                ),
                TextButton(
                  onPressed: _saving || selectableIds.isEmpty
                      ? null
                      : () => setState(() {
                            if (allSelected) {
                              _selectedProductIds.removeAll(selectableIds);
                            } else {
                              _selectedProductIds.addAll(selectableIds);
                            }
                          }),
                  child: Text(
                    allSelected ? 'Deselect Results' : 'Select Results',
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: primaryColor),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Product List
            Expanded(
              child: filteredProducts.isEmpty
                  ? Center(
                      child: Text(
                        'No matching products found.',
                        style: TextStyle(
                            color: isDark
                                ? const Color(0xFF94A3B8)
                                : const Color(0xFF64748B)),
                      ),
                    )
                  : Container(
                      decoration: BoxDecoration(
                        color: isDark
                            ? const Color(0xFF0B0F0D)
                            : const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: isDark
                              ? const Color(0xFF222C27)
                              : const Color(0xFFE2E8F0),
                        ),
                      ),
                      child: Material(
                        type: MaterialType.transparency,
                        child: ListView.separated(
                          itemCount: filteredProducts.length,
                          separatorBuilder: (ctx, idx) => Divider(
                            height: 1,
                            color: isDark
                                ? const Color(0xFF141A17)
                                : const Color(0xFFE2E8F0),
                          ),
                          itemBuilder: (ctx, idx) {
                            final prod = filteredProducts[idx];
                            final isChecked =
                                _selectedProductIds.contains(prod.id);

                            return CheckboxListTile(
                              value: isChecked,
                              activeColor: primaryColor,
                              dense: true,
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 2),
                              onChanged: _saving ||
                                      prod.categoryId == widget.category.id
                                  ? null
                                  : (val) {
                                      setState(() {
                                        if (val == true) {
                                          _selectedProductIds.add(prod.id);
                                        } else {
                                          _selectedProductIds.remove(prod.id);
                                        }
                                      });
                                    },
                              secondary: Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: isDark
                                        ? const Color(0xFF222C27)
                                        : const Color(0xFFCBD5E1),
                                  ),
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: prod.images.isNotEmpty
                                    ? ImagePreview(
                                        url: prod.images.first,
                                        fit: BoxFit.cover)
                                    : Icon(Icons.image_not_supported_outlined,
                                        size: 16,
                                        color: isDark
                                            ? const Color(0xFF475569)
                                            : const Color(0xFF94A3B8)),
                              ),
                              title: Text(
                                prod.title,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: isChecked
                                      ? FontWeight.w700
                                      : FontWeight.w500,
                                  color: isDark
                                      ? const Color(0xFFF8FAFC)
                                      : const Color(0xFF0F172A),
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: Text(
                                '${prod.brand} • ₹${prod.price.toStringAsFixed(0)}',
                                style: TextStyle(
                                  fontSize: 11,
                                  color: isDark
                                      ? const Color(0xFF94A3B8)
                                      : const Color(0xFF64748B),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton.icon(
          icon: const Icon(Icons.check_rounded, size: 18),
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryColor,
            foregroundColor: Colors.white,
          ),
          onPressed: _saving
              ? null
              : () async {
                  final messenger = ScaffoldMessenger.of(context);
                  setState(() => _saving = true);
                  final failed =
                      await widget.onSave(Set.of(_selectedProductIds));
                  if (!context.mounted) return;
                  Navigator.of(context).pop();
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text(failed == 0
                          ? 'Category assignments saved.'
                          : '$failed product updates failed. The list has been refreshed.'),
                      backgroundColor:
                          failed == 0 ? primaryColor : const Color(0xFFEF4444),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                },
          label: const Text('Assign Selected Products'),
        ),
      ],
    );
  }
}
