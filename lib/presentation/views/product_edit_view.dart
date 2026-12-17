import 'package:flutter/material.dart';
import 'dart:math';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:flutter_quill_delta_from_html/flutter_quill_delta_from_html.dart';
import 'package:go_router/go_router.dart';
import 'package:vsc_quill_delta_to_html/vsc_quill_delta_to_html.dart'
    hide TableRow;
import '../../core/network/api_client.dart';
import '../../core/utils/image_upload_helper.dart';
import '../../data/repositories/bhandar_repository.dart';
import '../../logic/categories/category_bloc.dart';
import '../../logic/categories/category_state.dart';
import '../../logic/collections/collection_bloc.dart';
import '../../logic/products/product_bloc.dart';
import '../../logic/products/product_event.dart';
import '../../logic/products/product_state.dart';
import '../../logic/theme/theme_bloc.dart';
import '../../logic/theme/theme_state.dart';
import '../../models/category_model.dart';
import '../../models/product_model.dart';
import '../widgets/image_preview.dart';

class _VariantEditRow {
  final String id;
  final TextEditingController title;
  final TextEditingController sku;
  final TextEditingController price;
  final TextEditingController costPrice;
  final TextEditingController mrp;
  final TextEditingController packSize;
  final TextEditingController packSizeUnit;
  final TextEditingController productWeight;
  final TextEditingController initialStock;
  final TextEditingController length;
  final TextEditingController width;
  final TextEditingController height;
  final TextEditingController shippingChargeOverride;
  final TextEditingController codChargeOverride;
  final TextEditingController gstPercentage;
  final TextEditingController packQuantity;
  final TextEditingController minimumPartialPaymentPercentage;
  final String weightUnit;
  final String dimensionUnit;
  String paymentMethod;
  bool isPrepaidAllowed;
  bool isPartialPaymentAllowed;
  bool isDefault;
  bool isActive;
  bool freeShipping;

  _VariantEditRow({
    this.id = '',
    required this.title,
    required this.sku,
    required this.price,
    TextEditingController? costPrice,
    required this.mrp,
    required this.packSize,
    required this.packSizeUnit,
    required this.productWeight,
    required this.initialStock,
    required this.length,
    required this.width,
    required this.height,
    required this.shippingChargeOverride,
    required this.codChargeOverride,
    TextEditingController? gstPercentage,
    TextEditingController? packQuantity,
    TextEditingController? minimumPartialPaymentPercentage,
    this.weightUnit = 'g',
    this.dimensionUnit = 'cm',
    this.paymentMethod = 'BOTH',
    this.isPrepaidAllowed = true,
    this.isPartialPaymentAllowed = true,
    this.isDefault = false,
    this.isActive = true,
    this.freeShipping = false,
  })  : costPrice = costPrice ?? TextEditingController(),
        gstPercentage = gstPercentage ?? TextEditingController(text: '0'),
        packQuantity = packQuantity ?? TextEditingController(text: '1'),
        minimumPartialPaymentPercentage = minimumPartialPaymentPercentage ??
            TextEditingController(text: '10');

  factory _VariantEditRow.fromModel(ProductVariant v) {
    final dimensionScale = switch (v.dimensionUnit) {
      'mm' => 0.1,
      'm' => 100.0,
      _ => 1.0,
    };
    String dimensionText(num? value) =>
        value == null ? '' : (value * dimensionScale).toString();
    return _VariantEditRow(
      id: v.id,
      title: TextEditingController(text: v.title),
      sku: TextEditingController(text: v.sku ?? ''),
      price: TextEditingController(text: v.price.toString()),
      costPrice: TextEditingController(text: v.costPrice?.toString() ?? ''),
      mrp: TextEditingController(text: v.mrp.toString()),
      packSize: TextEditingController(text: v.packSize?.toString() ?? ''),
      packSizeUnit: TextEditingController(text: v.packSizeUnit ?? ''),
      productWeight: TextEditingController(
          text: ((v.productWeightUnit ?? 'kg') == 'kg'
                      ? v.productWeight == null
                          ? null
                          : v.productWeight! * 1000
                      : v.productWeight)
                  ?.toString() ??
              ''),
      initialStock: TextEditingController(text: v.inventoryQuantity.toString()),
      length: TextEditingController(text: dimensionText(v.length)),
      width: TextEditingController(text: dimensionText(v.width)),
      height: TextEditingController(text: dimensionText(v.height)),
      shippingChargeOverride: TextEditingController(
          text: v.shippingChargeOverride?.toString() ?? ''),
      codChargeOverride:
          TextEditingController(text: v.codChargeOverride?.toString() ?? ''),
      gstPercentage:
          TextEditingController(text: v.gstPercentage?.toString() ?? '0'),
      packQuantity:
          TextEditingController(text: (v.packQuantity ?? 1).toString()),
      minimumPartialPaymentPercentage: TextEditingController(
          text: (v.minimumPartialPaymentPercentage ?? 10).toString()),
      weightUnit: 'g',
      dimensionUnit: 'cm',
      paymentMethod: const ['ONLINE', 'COD', 'BOTH'].contains(v.paymentMethod)
          ? v.paymentMethod!
          : 'BOTH',
      isPrepaidAllowed: v.isPrepaidAllowed ?? true,
      isPartialPaymentAllowed: v.isPartialPaymentAllowed ?? true,
      isDefault: v.isDefault,
      isActive: v.isActive,
      freeShipping: v.freeShipping,
    );
  }

  void dispose() {
    title.dispose();
    sku.dispose();
    price.dispose();
    costPrice.dispose();
    mrp.dispose();
    packSize.dispose();
    packSizeUnit.dispose();
    productWeight.dispose();
    initialStock.dispose();
    length.dispose();
    width.dispose();
    height.dispose();
    shippingChargeOverride.dispose();
    codChargeOverride.dispose();
    gstPercentage.dispose();
    packQuantity.dispose();
    minimumPartialPaymentPercentage.dispose();
  }
}

class ProductEditView extends StatefulWidget {
  final String? productId;
  final ProductModel? initialProduct;

  const ProductEditView({
    super.key,
    this.productId,
    this.initialProduct,
  });

  @override
  State<ProductEditView> createState() => _ProductEditViewState();
}

class _ProductEditViewState extends State<ProductEditView> {
  final _formKey = GlobalKey<FormState>();

  late TextEditingController _titleController;
  late TextEditingController _slugController;
  bool _slugEdited = false;

  String _slugFromTitle(String title) {
    final slug = title.toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    if (slug.isEmpty) return title.trim().isEmpty ? '' : 'product';
    return slug.length <= 100
        ? slug
        : slug.substring(0, 100).replaceAll(RegExp(r'-+$'), '');
  }
  late TextEditingController _brandController;
  late TextEditingController _hsnCodeController;
  late TextEditingController _technicalNameController;
  late TextEditingController _descController;
  late final quill.QuillController _richDescriptionController;
  late final TextEditingController _htmlDescriptionController;
  late TextEditingController _tagsController;
  late final TextEditingController _tagInputController;
  late TextEditingController _newImageUrlController;

  late String _selectedStatus;
  String? _selectedCategory;
  late List<String> _assignedCollections;
  bool _isFeatured = false;
  bool _isHtmlDescriptionMode = false;

  late List<String> _images;
  late List<_VariantEditRow> _variants;
  bool _isSaving = false;
  bool _isUploadingImage = false;
  bool _initialized = false;
  bool _hasVersionConflict = false;
  ProductModel? _remoteProduct;
  final _pendingAdjustments =
      <String, ({int delta, String reason, String id})>{};

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController();
    _slugController = TextEditingController();
    _brandController = TextEditingController();
    _hsnCodeController = TextEditingController();
    _technicalNameController = TextEditingController();
    _descController = TextEditingController();
    _richDescriptionController = quill.QuillController.basic();
    _htmlDescriptionController = TextEditingController();
    _tagsController = TextEditingController();
    _tagInputController = TextEditingController();
    _newImageUrlController = TextEditingController();

    _selectedStatus = 'draft';
    _assignedCollections = [];
    _images = [];
    _variants = [
      _VariantEditRow(
        title: TextEditingController(),
        sku: TextEditingController(text: ''),
        price: TextEditingController(),
        mrp: TextEditingController(),
        packSize: TextEditingController(),
        packSizeUnit: TextEditingController(),
        productWeight: TextEditingController(),
        initialStock: TextEditingController(text: '0'),
        length: TextEditingController(),
        width: TextEditingController(),
        height: TextEditingController(),
        shippingChargeOverride: TextEditingController(),
        codChargeOverride: TextEditingController(),
        isDefault: true,
      ),
    ];

    final productState = context.read<ProductBloc>().state;
    if (productState.products.isEmpty && !productState.isLoading) {
      context.read<ProductBloc>().add(const LoadProducts());
    }
    if (widget.productId != null &&
        widget.productId!.isNotEmpty &&
        widget.productId != 'new') {
      _loadRemoteProduct(replaceForm: false);
    }
  }

  Future<void> _loadRemoteProduct({required bool replaceForm}) async {
    final id = widget.productId;
    if (id == null || id.isEmpty || id == 'new') return;
    try {
      final fresh =
          await context.read<BhandarRepository>().getAdminProductById(id);
      if (!mounted) return;
      setState(() {
        _remoteProduct = fresh;
        _hasVersionConflict = false;
        if (replaceForm) {
          _initialized = false;
          _initFromProduct(
              fresh, context.read<CategoryBloc>().state.categories);
        }
      });
    } catch (_) {
      // Keep local/bloc copy when single-product endpoint is unavailable in tests.
    }
  }

  void _initFromProduct(ProductModel p, List<CategoryModel> categories) {
    if (_initialized) return;
    _initialized = true;

    _titleController.text = p.title;
    _slugController.text = p.slug;
    _slugEdited = false;
    _brandController.text = p.brand;
    _hsnCodeController.text = p.hsnCode;
    _technicalNameController.text = p.technicalName;
    _setDescription(p.description ?? '');
    _tagsController.text = p.tags.join(', ');

    const validStatuses = ['active', 'inactive', 'draft'];
    final normalizedStatus = p.status.trim().toLowerCase();
    _selectedStatus =
        validStatuses.contains(normalizedStatus) ? normalizedStatus : 'draft';
    _isFeatured = p.isFeatured;
    _assignedCollections = List<String>.from(p.assignedCollections);

    _selectedCategory = p.categoryId;

    _images = p.images.isNotEmpty ? List<String>.from(p.images) : [];

    if (p.variants.isNotEmpty) {
      for (final v in _variants) {
        v.dispose();
      }
      _variants = p.variants.map((v) => _VariantEditRow.fromModel(v)).toList();
    }
  }

  @override
  void dispose() {
    _titleController.dispose();
    _slugController.dispose();
    _brandController.dispose();
    _hsnCodeController.dispose();
    _technicalNameController.dispose();
    _descController.dispose();
    _richDescriptionController.dispose();
    _htmlDescriptionController.dispose();
    _tagsController.dispose();
    _tagInputController.dispose();
    _newImageUrlController.dispose();
    for (final v in _variants) {
      v.dispose();
    }
    super.dispose();
  }

  bool _containsHtml(String value) =>
      RegExp(r'<[a-z][^>]*>', caseSensitive: false).hasMatch(value);

  void _setDescription(String value) {
    _descController.text = value;
    _htmlDescriptionController.text = value;
    _isHtmlDescriptionMode = _containsHtml(value);
    if (!_isHtmlDescriptionMode && value.trim().isNotEmpty) {
      _richDescriptionController.document = quill.Document()
        ..insert(0, value.trim());
    }
  }

  String _visualDescriptionAsHtml() {
    final delta = _richDescriptionController.document.toDelta().toJson();
    return QuillDeltaToHtmlConverter(
      List<Map<String, dynamic>>.from(delta),
      ConverterOptions.forEmail(),
    ).convert();
  }

  String _descriptionForSaving() {
    return (_isHtmlDescriptionMode
            ? _htmlDescriptionController.text
            : _visualDescriptionAsHtml())
        .trim();
  }

  Future<void> _toggleDescriptionEditorMode() async {
    if (_isHtmlDescriptionMode) {
      final html = _htmlDescriptionController.text.trim();
      final hasUnsupportedStructure =
          RegExp(r'<(?:table|details|iframe|style)\b', caseSensitive: false)
              .hasMatch(html);
      if (hasUnsupportedStructure) {
        final proceed = await showDialog<bool>(
          context: context,
          builder: (dialogContext) => AlertDialog(
            title: const Text('Switch to visual editor?'),
            content: const Text(
              'Tables and other advanced HTML can lose formatting in the visual editor. Keep using HTML mode to preserve them.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Stay in HTML'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                child: const Text('Switch anyway'),
              ),
            ],
          ),
        );
        if (proceed != true) return;
      }
      try {
        _richDescriptionController.document =
            quill.Document.fromDelta(HtmlToDelta().convert(html));
      } catch (_) {
        _richDescriptionController.document = quill.Document();
      }
      setState(() => _isHtmlDescriptionMode = false);
      return;
    }

    _htmlDescriptionController.text = _visualDescriptionAsHtml();
    setState(() => _isHtmlDescriptionMode = true);
  }

  Future<void> _showDescriptionMobilePreview() async {
    quill.Document previewDocument;
    try {
      previewDocument = _isHtmlDescriptionMode
          ? quill.Document.fromDelta(
              HtmlToDelta().convert(_htmlDescriptionController.text))
          : _richDescriptionController.document;
    } catch (_) {
      previewDocument = quill.Document();
    }
    final previewController = quill.QuillController(
      document: previewDocument,
      selection: const TextSelection.collapsed(offset: 0),
      readOnly: true,
    );
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Mobile description preview'),
        content: SizedBox(
          width: 320,
          height: 520,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: const Color(0xFFCBD5E1), width: 8),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Theme(
                data: ThemeData.light(),
                child: DefaultTextStyle.merge(
                  style: const TextStyle(color: Color(0xFF0F172A)),
                  child: quill.QuillEditor.basic(
                    controller: previewController,
                    config: const quill.QuillEditorConfig(),
                  ),
                ),
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Close'),
          ),
        ],
      ),
    );
    previewController.dispose();
  }

  String _newAdjustmentId() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (_) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex =
        bytes.map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-${hex.substring(12, 16)}-${hex.substring(16, 20)}-${hex.substring(20)}';
  }

  Future<void> _adjustStock(
      ProductModel? product, _VariantEditRow variant) async {
    if (product == null || !RegExp(r'^[0-9a-fA-F]{24}$').hasMatch(variant.id)) {
      return;
    }
    var deltaText = '';
    var reasonText = '';
    var saving = false;
    String? saveError;
    final repository = context.read<BhandarRepository>();
    final formKey = GlobalKey<FormState>();
    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
          builder: (context, refresh) => PopScope(
              canPop: !saving,
              child: AlertDialog(
                title: const Text('Adjust variant stock'),
                content: Form(
                  key: formKey,
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    TextFormField(
                      enabled: !saving,
                      onChanged: (value) => deltaText = value,
                      keyboardType:
                          const TextInputType.numberWithOptions(signed: true),
                      decoration: const InputDecoration(
                          labelText: 'Change quantity (use minus to remove)'),
                      validator: (value) {
                        final delta = int.tryParse(value?.trim() ?? '');
                        return delta == null ||
                                delta == 0 ||
                                delta.abs() > 1000000
                            ? 'Enter a non-zero whole number up to 1,000,000'
                            : null;
                      },
                    ),
                    TextFormField(
                      enabled: !saving,
                      onChanged: (value) => reasonText = value,
                      maxLength: 300,
                      decoration: const InputDecoration(labelText: 'Reason'),
                      validator: (value) => (value?.trim().length ?? 0) < 3
                          ? 'Enter a short reason'
                          : null,
                    ),
                    if (saveError != null)
                      Text(saveError!,
                          style: TextStyle(
                              color: Theme.of(context).colorScheme.error)),
                  ]),
                ),
                actions: [
                  TextButton(
                      onPressed: saving
                          ? null
                          : () => Navigator.pop(dialogContext, false),
                      child: const Text('Cancel')),
                  FilledButton(
                    onPressed: saving
                        ? null
                        : () async {
                            if (!formKey.currentState!.validate()) return;
                            final delta = int.parse(deltaText.trim());
                            final reason = reasonText.trim();
                            final pending = _pendingAdjustments[variant.id];
                            final id = pending != null &&
                                    pending.delta == delta &&
                                    pending.reason == reason
                                ? pending.id
                                : _newAdjustmentId();
                            _pendingAdjustments[variant.id] =
                                (delta: delta, reason: reason, id: id);
                            refresh(() {
                              saving = true;
                              saveError = null;
                            });
                            try {
                              await repository.adjustVariantStock(
                                productId: product.id,
                                variantId: variant.id,
                                adjustmentId: id,
                                delta: delta,
                                reason: reason,
                              );
                              _pendingAdjustments.remove(variant.id);
                              if (dialogContext.mounted) {
                                Navigator.pop(dialogContext, true);
                              }
                            } catch (error) {
                              if (dialogContext.mounted) {
                                refresh(() {
                                  saving = false;
                                  saveError =
                                      'Could not confirm the adjustment. $error';
                                });
                              }
                            }
                          },
                    child: Text(saving ? 'Saving…' : 'Save adjustment'),
                  ),
                ],
              ))),
    );
    if (result == true && mounted) {
      context.read<ProductBloc>().add(const LoadProducts());
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Stock updated and recorded in history.')));
    }
  }

  Future<void> _showStockHistory(
      ProductModel product, _VariantEditRow variant) async {
    final history = context.read<BhandarRepository>().getVariantStockHistory(
          productId: product.id,
          variantId: variant.id,
        );
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text('Stock history · ${variant.title.text}'),
        content: SizedBox(
          width: 520,
          height: 280,
          child: FutureBuilder<List<Map<String, dynamic>>>(
            future: history,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Text('Could not load stock history: ${snapshot.error}');
              }
              final rows = snapshot.data ?? const <Map<String, dynamic>>[];
              if (rows.isEmpty) {
                return const Text('No stock adjustments recorded yet.');
              }
              return ListView.separated(
                itemCount: rows.length,
                separatorBuilder: (_, __) => const Divider(height: 1),
                itemBuilder: (context, index) {
                  final row = rows[index];
                  final date =
                      DateTime.tryParse(row['createdAt']?.toString() ?? '')
                          ?.toLocal();
                  return ListTile(
                    dense: true,
                    title: Text(
                        '${(row['delta'] as num?)?.toInt() ?? 0} units · ${row['previousStock'] ?? 0} → ${row['newStock'] ?? 0}'),
                    subtitle: Text(
                        '${row['reason'] ?? ''}${date == null ? '' : ' · ${date.toString().substring(0, 16)}'}'),
                  );
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Close'))
        ],
      ),
    );
  }

  String? _validateOptionalCharge(String? value) {
    final raw = value?.trim() ?? '';
    if (raw.isEmpty) return null;
    final amount = double.tryParse(raw);
    if (!RegExp(r'^\d{1,7}(?:\.\d{1,2})?$').hasMatch(raw) ||
        amount == null ||
        !amount.isFinite ||
        amount < 0 ||
        amount > 1000000) {
      return 'Enter 0–1,000,000 (max 2 decimals)';
    }
    return null;
  }

  Future<void> _saveProduct(ProductModel? existingProduct) async {
    if (!_formKey.currentState!.validate()) return;

    if (_variants.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please add at least one product variant.'),
          backgroundColor: Color(0xFFEF4444),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final categoryId = _selectedCategory ?? existingProduct?.categoryId;
    if (categoryId == null ||
        !RegExp(r'^[0-9a-fA-F]{24}$').hasMatch(categoryId)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Choose a valid category before saving.')));
      return;
    }
    if (_variants.where((variant) => variant.isDefault).length != 1) {
      ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Choose exactly one default variant.')));
      return;
    }
    final openingStocks = <int, int>{};
    if (existingProduct == null) {
      for (var index = 0; index < _variants.length; index++) {
        final stock = int.tryParse(_variants[index].initialStock.text.trim());
        if (stock == null || stock < 0 || stock > 1000000) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
            content: Text(
                'Opening stock must be a whole number from 0 to 1,000,000.'),
          ));
          return;
        }
        openingStocks[index] = stock;
      }
    }
    setState(() => _isSaving = true);
    try {
      final existingVariants = {
        for (final variant
            in existingProduct?.variants ?? const <ProductVariant>[])
          variant.id: variant
      };
      final variants = <Map<String, dynamic>>[];
      for (var index = 0; index < _variants.length; index++) {
        final row = _variants[index];
        final prior = existingVariants[row.id];
        final price = double.parse(row.price.text.trim());
        final mrp = double.parse(row.mrp.text.trim());
        final packSize = double.parse(row.packSize.text.trim());
        final productWeight = double.parse(row.productWeight.text.trim());
        final length = double.tryParse(row.length.text.trim());
        final width = double.tryParse(row.width.text.trim());
        final height = double.tryParse(row.height.text.trim());
        final shippingChargeOverride =
            double.tryParse(row.shippingChargeOverride.text.trim());
        final codChargeOverride =
            double.tryParse(row.codChargeOverride.text.trim());
        final gstPercentage =
            double.tryParse(row.gstPercentage.text.trim()) ?? 0;
        final packQuantity = int.tryParse(row.packQuantity.text.trim()) ?? 1;
        final minPartialPct =
            double.tryParse(row.minimumPartialPaymentPercentage.text.trim()) ??
                10;
        final normalizedWeight = productWeight / 1000;
        variants.add({
          if (RegExp(r'^[0-9a-fA-F]{24}$').hasMatch(row.id)) '_id': row.id,
          'label': row.title.text.trim(),
          'packSize': packSize,
          'packSizeUnit': row.packSizeUnit.text.trim(),
          'packQuantity': packQuantity < 1 ? 1 : packQuantity,
          'productWeight': productWeight,
          'productWeightUnit': row.weightUnit,
          'dimensions': length == null
              ? null
              : {
                  'length': length,
                  'width': width,
                  'height': height,
                  'unit': row.dimensionUnit
                },
          'displayRate': price,
          'costPrice': double.tryParse(row.costPrice.text.trim()),
          'printedMrp': mrp,
          'gstPercentage': gstPercentage.clamp(0, 100),
          'pricePerBaseUnit': prior?.price == price &&
                  prior?.productWeight == productWeight &&
                  prior?.pricePerBaseUnit != null
              ? prior!.pricePerBaseUnit
              : normalizedWeight > 0
                  ? price / normalizedWeight
                  : price,
          'displayOrder': index,
          'isDefault': row.isDefault,
          'isActive': row.isActive,
          'freeShipping': row.freeShipping,
          'shippingChargeOverride': shippingChargeOverride,
          'codChargeOverride': codChargeOverride,
          'paymentMethod': row.paymentMethod,
          'isPrepaidAllowed':
              row.paymentMethod == 'COD' ? false : row.isPrepaidAllowed,
          'isPartialPaymentAllowed':
              row.paymentMethod == 'COD' ? false : row.isPartialPaymentAllowed,
          'minimumPartialPaymentPercentage': minPartialPct.clamp(10, 99),
          if (prior?.codCharge != null) 'codCharge': prior!.codCharge,
        });
      }
      final payload = <String, dynamic>{
        if (existingProduct?.version != null)
          'version': existingProduct!.version,
        'title': _titleController.text.trim(),
        'slug': _slugController.text.trim(),
        'description': _descriptionForSaving(),
        'brandName': _brandController.text.trim(),
        'hsnCode': _hsnCodeController.text.trim(),
        'technicalName': _technicalNameController.text.trim(),
        'status': _selectedStatus.toUpperCase(),
        'categoryId': categoryId,
        'assignedCollections': _assignedCollections,
        'tags': _tagsController.text
            .split(',')
            .map((tag) => tag.trim())
            .where((tag) => tag.isNotEmpty)
            .toSet()
            .toList(),
        'isFeatured': _isFeatured,
        'productImages': _images
            .asMap()
            .entries
            .map((entry) => {
                  'originalObjectName': entry.value,
                  'displayOrder': entry.key,
                })
            .toList(),
        'variants': variants,
      };
      final repository = context.read<BhandarRepository>();
      if (existingProduct == null) {
        final createdProduct = await repository.addProduct(payload);
        for (final entry in openingStocks.entries) {
          if (entry.value == 0 || entry.key >= createdProduct.variants.length) {
            continue;
          }
          final variant = createdProduct.variants[entry.key];
          if (!RegExp(r'^[0-9a-fA-F]{24}$').hasMatch(variant.id)) {
            throw Exception(
                'The product was created, but its new variant ID is unavailable for the opening-stock adjustment.');
          }
          await repository.adjustVariantStock(
            productId: createdProduct.id,
            variantId: variant.id,
            adjustmentId: _newAdjustmentId(),
            delta: entry.value,
            reason: 'Opening stock when product was created',
          );
        }
      } else {
        await repository.updateProduct(existingProduct.id, payload);
      }
      if (!mounted) {
        return;
      }
      context.read<ProductBloc>().add(const LoadProducts());
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(
            existingProduct == null ? 'Product created.' : 'Product updated.'),
        backgroundColor: const Color(0xFF10B981),
        behavior: SnackBarBehavior.floating,
      ));
      context.go('/products');
    } catch (error) {
      if (mounted) {
        final isConflict = error is ApiException &&
            error.statusCode == 409 &&
            error.code != 'SLUG_ALREADY_EXISTS';
        if (isConflict) {
          setState(() => _hasVersionConflict = true);
        }
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(error is ApiException
              ? error.message
              : 'Could not save product: $error'),
          backgroundColor: const Color(0xFFEF4444),
          behavior: SnackBarBehavior.floating,
          action: isConflict
              ? SnackBarAction(
                  label: 'Reload',
                  textColor: Colors.white,
                  onPressed: () => _loadRemoteProduct(replaceForm: true),
                )
              : null,
        ));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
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
                final isEditing = widget.productId != null &&
                    widget.productId!.isNotEmpty &&
                    widget.productId != 'new';
                final existingProduct = isEditing
                    ? _remoteProduct ??
                        productState.products
                            .where((p) => p.id == widget.productId)
                            .firstOrNull ??
                        widget.initialProduct
                    : null;

                if (isEditing && existingProduct != null && !_initialized) {
                  _initFromProduct(existingProduct, categoryState.categories);
                }

                return LayoutBuilder(builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 1100;
                  final spacing = constraints.maxWidth < 600 ? 12.0 : 24.0;
                  final busy = _isSaving || _isUploadingImage;
                  final theme = Theme.of(context);

                  Widget sections(List<Widget> children) => Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (var i = 0; i < children.length; i++) ...[
                            if (i > 0) SizedBox(height: spacing),
                            children[i],
                          ],
                        ],
                      );

                  final basic = _buildBasicInfoSection(themeState, isDark);
                  final description =
                      _buildDescriptionSection(themeState, isDark);
                  final variants = _buildVariantsSection(
                      themeState, isDark, existingProduct);
                  final media = _buildMediaSection(themeState, isDark);
                  final category = _buildCategorySection(
                      categoryState.categories, themeState, isDark);
                  final collections =
                      _buildCollectionsSection(themeState, isDark);

                  final primaryColor = themeState.currentPalette.primary;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: EdgeInsets.fromLTRB(
                            spacing, spacing * 0.75, spacing, 0),
                        child: Container(
                          padding: EdgeInsets.symmetric(
                              horizontal: constraints.maxWidth < 600 ? 14 : 18,
                              vertical: 14),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [
                                Color.alphaBlend(
                                  primaryColor.withValues(
                                      alpha: isDark ? .14 : .07),
                                  theme.colorScheme.surface,
                                ),
                                theme.colorScheme.surface,
                              ],
                            ),
                            border: Border.all(
                              color: primaryColor.withValues(
                                  alpha: isDark ? .26 : .18),
                            ),
                          ),
                          child: Builder(
                            builder: (context) {
                              final isCompactHeader =
                                  constraints.maxWidth < 760;
                              final titleBlock = Row(
                                children: [
                                  Container(
                                    decoration: BoxDecoration(
                                      color: theme.colorScheme.onSurface
                                          .withValues(
                                              alpha: isDark ? .08 : .05),
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(
                                        color: theme.dividerColor
                                            .withValues(alpha: .18),
                                      ),
                                    ),
                                    child: IconButton(
                                      tooltip: 'Back to products',
                                      onPressed: busy
                                          ? null
                                          : () => context.go('/products'),
                                      icon: const Icon(Icons.arrow_back_rounded,
                                          size: 18),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Wrap(
                                          spacing: 8,
                                          runSpacing: 4,
                                          crossAxisAlignment:
                                              WrapCrossAlignment.center,
                                          children: [
                                            Text(
                                              isEditing
                                                  ? 'Edit product'
                                                  : 'New product',
                                              style: const TextStyle(
                                                fontSize: 18,
                                                fontWeight: FontWeight.w800,
                                                letterSpacing: -0.3,
                                              ),
                                            ),
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                      horizontal: 8,
                                                      vertical: 3),
                                              decoration: BoxDecoration(
                                                color: primaryColor.withValues(
                                                    alpha: isDark ? .20 : .12),
                                                borderRadius:
                                                    BorderRadius.circular(20),
                                                border: Border.all(
                                                  color: primaryColor
                                                      .withValues(alpha: .35),
                                                ),
                                              ),
                                              child: Text(
                                                isEditing
                                                    ? 'EDITING'
                                                    : 'CATALOG',
                                                style: TextStyle(
                                                  fontSize: 10,
                                                  fontWeight: FontWeight.w800,
                                                  letterSpacing: 0.4,
                                                  color: isDark
                                                      ? Colors.white
                                                      : primaryColor,
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          'Configure product details, media gallery, categorization, and variants',
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: theme
                                                .colorScheme.onSurfaceVariant,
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
                                  OutlinedButton(
                                    onPressed: busy
                                        ? null
                                        : () => context.go('/products'),
                                    style: OutlinedButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 14, vertical: 11),
                                      shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(10)),
                                    ),
                                    child: const Text('Cancel',
                                        style: TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w600)),
                                  ),
                                  FilledButton.icon(
                                    onPressed: busy ||
                                            (isEditing &&
                                                existingProduct == null)
                                        ? null
                                        : () => _saveProduct(existingProduct),
                                    style: FilledButton.styleFrom(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 16, vertical: 11),
                                      shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(10)),
                                    ),
                                    icon: _isSaving
                                        ? const SizedBox.square(
                                            dimension: 16,
                                            child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: Colors.white))
                                        : const Icon(Icons.save_outlined,
                                            size: 17),
                                    label: Text(
                                      isEditing
                                          ? 'Save changes'
                                          : 'Create product',
                                      style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700),
                                    ),
                                  ),
                                ],
                              );

                              if (isCompactHeader) {
                                return Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    titleBlock,
                                    const SizedBox(height: 12),
                                    actions,
                                  ],
                                );
                              }
                              return Row(
                                crossAxisAlignment: CrossAxisAlignment.center,
                                children: [
                                  Expanded(child: titleBlock),
                                  const SizedBox(width: 16),
                                  actions,
                                ],
                              );
                            },
                          ),
                        ),
                      ),
                      Expanded(
                        child: SingleChildScrollView(
                          padding: EdgeInsets.all(spacing),
                          child: Center(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 1480),
                              child: Form(
                                key: _formKey,
                                child: FocusTraversalGroup(
                                  child: wide
                                      ? Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Expanded(
                                                flex: 7,
                                                child: sections([
                                                  basic,
                                                  description,
                                                  variants
                                                ])),
                                            SizedBox(width: spacing),
                                            Expanded(
                                                flex: 4,
                                                child: sections([
                                                  media,
                                                  category,
                                                  collections
                                                ])),
                                          ],
                                        )
                                      : sections([
                                          basic,
                                          category,
                                          media,
                                          description,
                                          variants,
                                          collections
                                        ]),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  );
                });
              },
            );
          },
        );
      },
    );
  }

  Widget _buildBasicInfoSection(ThemeState themeState, bool isDark) {
    return _buildCard(
      title: 'Product details',
      icon: Icons.info_outline_rounded,
      themeState: themeState,
      isDark: isDark,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTextField(
            controller: _titleController,
            label: 'Product Title *',
            onChanged: (value) {
              if (!_slugEdited) _slugController.text = _slugFromTitle(value);
            },
            hint: 'e.g. Organic Fungicide 500ml',
            isDark: isDark,
            validator: (val) => val == null || val.trim().isEmpty
                ? 'Product title is required'
                : null,
          ),
          const SizedBox(height: 12),
          _buildTextField(
            controller: _slugController,
            label: 'Product URL slug *',
            hint: 'Generated from product title',
            isDark: isDark,
            onChanged: (_) => _slugEdited = true,
            validator: (value) => RegExp(r'^[a-z0-9]+(?:-[a-z0-9]+)*$')
                    .hasMatch(value?.trim() ?? '')
                ? null
                : 'Use lowercase letters, numbers and hyphens',
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildTextField(
                  controller: _brandController,
                  label: 'Brand / Manufacturer',
                  hint: 'e.g. Krishi Bhandar',
                  isDark: isDark,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Status',
                        style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: isDark
                                ? const Color(0xFFCBD5E1)
                                : const Color(0xFF475569))),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: _selectedStatus,
                      dropdownColor:
                          isDark ? const Color(0xFF141A17) : Colors.white,
                      decoration: InputDecoration(
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8)),
                      ),
                      items: const [
                        DropdownMenuItem(
                            value: 'active',
                            child: Text('Active (Visible in Store)',
                                style: TextStyle(fontSize: 12.5))),
                        DropdownMenuItem(
                            value: 'draft',
                            child: Text('Draft (Hidden)',
                                style: TextStyle(fontSize: 12.5))),
                        DropdownMenuItem(
                            value: 'inactive',
                            child: Text('Inactive (Hidden)',
                                style: TextStyle(fontSize: 12.5))),
                      ],
                      onChanged: (val) {
                        if (val != null) setState(() => _selectedStatus = val);
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildTextField(
                  controller: _technicalNameController,
                  label: 'Technical Name',
                  hint: 'e.g. Azadirachtin 0.15%',
                  isDark: isDark,
                  maxLength: 200,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildTextField(
                  controller: _hsnCodeController,
                  label: 'HSN Code',
                  hint: 'e.g. 38089290',
                  isDark: isDark,
                ),
              ),
            ],
          ),
          if (_hasVersionConflict) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFEF4444).withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFEF4444)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.sync_problem_rounded,
                      size: 18, color: Color(0xFFEF4444)),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'This product was updated elsewhere. Reload the latest version before saving.',
                      style:
                          TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                    ),
                  ),
                  TextButton(
                    onPressed: () => _loadRemoteProduct(replaceForm: true),
                    child: const Text('Reload latest'),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          _buildTagsEditor(isDark),
          const SizedBox(height: 8),
          Material(
              type: MaterialType.transparency,
              child: SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                title: const Text('Featured product',
                    style:
                        TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                value: _isFeatured,
                onChanged: (value) => setState(() => _isFeatured = value),
              )),
        ],
      ),
    );
  }

  List<String> get _currentTags => _tagsController.text
      .split(',')
      .map((tag) => tag.trim())
      .where((tag) => tag.isNotEmpty)
      .toSet()
      .toList();

  void _setTags(List<String> tags) {
    final normalized =
        tags.map((tag) => tag.trim()).where((tag) => tag.isNotEmpty).toSet();
    setState(() {
      _tagsController.text = normalized.join(', ');
    });
  }

  void _addTagsFromInput() {
    final incoming = _tagInputController.text
        .split(',')
        .map((tag) => tag.trim())
        .where((tag) => tag.isNotEmpty)
        .toList();
    if (incoming.isEmpty) return;
    final updated = [..._currentTags, ...incoming];
    _tagInputController.clear();
    _setTags(updated);
  }

  void _removeTagAt(int index) {
    final tags = _currentTags;
    if (index < 0 || index >= tags.length) return;
    tags.removeAt(index);
    _setTags(tags);
  }

  Future<void> _editTagDialog(int index) async {
    final tags = _currentTags;
    if (index < 0 || index >= tags.length) return;
    final current = tags[index];
    final controller = TextEditingController(text: current);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final updatedValue = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: isDark ? const Color(0xFF141A17) : Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(
              color: isDark ? const Color(0xFF222C27) : const Color(0xFFE2E8F0),
            ),
          ),
          title: const Text(
            'Edit tag',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
          ),
          content: SizedBox(
            width: 360,
            child: TextField(
              controller: controller,
              autofocus: true,
              style: const TextStyle(fontSize: 13),
              decoration: InputDecoration(
                hintText: 'Enter tag name',
                hintStyle: TextStyle(
                  fontSize: 12.5,
                  color: isDark ? Colors.white38 : Colors.black38,
                ),
                filled: true,
                fillColor:
                    isDark ? const Color(0xFF0B0F0D) : const Color(0xFFF8FAFC),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(
                    color: isDark
                        ? const Color(0xFF222C27)
                        : const Color(0xFFE2E8F0),
                  ),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide(
                    color: isDark
                        ? const Color(0xFF222C27)
                        : const Color(0xFFE2E8F0),
                  ),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: Color(0xFF10B981)),
                ),
              ),
              onSubmitted: (value) => Navigator.of(dialogContext).pop(value),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(dialogContext).pop(controller.text),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF10B981),
                foregroundColor: Colors.white,
                elevation: 0,
              ),
              child: const Text('Update'),
            ),
          ],
        );
      },
    );
    controller.dispose();

    if (!mounted || updatedValue == null) return;
    final trimmed = updatedValue.trim();
    final next = List<String>.from(tags);
    if (trimmed.isEmpty) {
      next.removeAt(index);
    } else {
      next[index] = trimmed;
    }
    _setTags(next);
  }

  Widget _buildTagsEditor(bool isDark) {
    final tags = _currentTags;
    final borderColor =
        isDark ? const Color(0xFF222C27) : const Color(0xFFE2E8F0);
    final surfaceColor =
        isDark ? const Color(0xFF0B0F0D) : const Color(0xFFF8FAFC);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              'Search Tags',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white70 : Colors.black87,
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: const Color(0xFF10B981).withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Text(
                '${tags.length} ${tags.length == 1 ? 'tag' : 'tags'}',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF10B981),
                ),
              ),
            ),
            const Spacer(),
            if (tags.isNotEmpty)
              TextButton(
                onPressed: () => _setTags(const []),
                style: TextButton.styleFrom(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text(
                  'Clear all',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFFEF4444),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: TextField(
                controller: _tagInputController,
                style: const TextStyle(fontSize: 13),
                onSubmitted: (_) => _addTagsFromInput(),
                decoration: InputDecoration(
                  hintText: 'Add tag(s), e.g. crop-protection, organic',
                  hintStyle: TextStyle(
                    fontSize: 12.5,
                    color: isDark ? Colors.white38 : Colors.black38,
                  ),
                  filled: true,
                  fillColor: surfaceColor,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: borderColor),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide(color: borderColor),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFF10B981)),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            ElevatedButton.icon(
              onPressed: _addTagsFromInput,
              icon: const Icon(Icons.add_rounded, size: 16),
              label: const Text('Add'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF10B981),
                foregroundColor: Colors.white,
                elevation: 0,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: surfaceColor,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: borderColor),
          ),
          child: tags.isEmpty
              ? Text(
                  'No tags added yet. Type one or more comma-separated tags above and press Add.',
                  style: TextStyle(
                    fontSize: 12,
                    color: isDark ? Colors.white54 : Colors.black54,
                  ),
                )
              : Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (int i = 0; i < tags.length; i++)
                      Container(
                        decoration: BoxDecoration(
                          color:
                              isDark ? const Color(0xFF141A17) : Colors.white,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: borderColor),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Tooltip(
                              message: 'Click to edit tag',
                              child: InkWell(
                                borderRadius: const BorderRadius.horizontal(
                                  left: Radius.circular(999),
                                ),
                                onTap: () => _editTagDialog(i),
                                child: Padding(
                                  padding: const EdgeInsets.only(
                                    left: 10,
                                    right: 6,
                                    top: 6,
                                    bottom: 6,
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        tags[i],
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w600,
                                          color: isDark
                                              ? Colors.white
                                              : Colors.black87,
                                        ),
                                      ),
                                      const SizedBox(width: 5),
                                      Icon(
                                        Icons.edit_rounded,
                                        size: 12,
                                        color: isDark
                                            ? Colors.white54
                                            : Colors.black45,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            Tooltip(
                              message: 'Remove tag',
                              child: InkWell(
                                borderRadius: const BorderRadius.horizontal(
                                  right: Radius.circular(999),
                                ),
                                onTap: () => _removeTagAt(i),
                                child: Padding(
                                  padding: const EdgeInsets.only(
                                    left: 4,
                                    right: 8,
                                    top: 6,
                                    bottom: 6,
                                  ),
                                  child: Icon(
                                    Icons.close_rounded,
                                    size: 14,
                                    color: isDark
                                        ? Colors.white60
                                        : Colors.black54,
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
    );
  }

  Future<void> _uploadProductImage() async {
    final url = await ImageUploadHelper.pickAndUploadImage(
      context: context,
      folder: 'products',
      onLoadingStateChanged: (loading) {
        if (mounted) setState(() => _isUploadingImage = loading);
      },
    );
    if (mounted &&
        url != null &&
        !_images.contains(url) &&
        _images.length < 8) {
      setState(() => _images.add(url));
    }
  }

  void _addProductImageUrl() {
    final value = _newImageUrlController.text.trim();
    final uri = Uri.tryParse(value);
    if (uri == null ||
        uri.scheme != 'https' ||
        uri.host.isEmpty ||
        uri.userInfo.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter a valid HTTPS image URL.')),
      );
      return;
    }
    if (_images.contains(value) || _images.length >= 8) return;
    setState(() {
      _images.add(value);
      _newImageUrlController.clear();
    });
  }

  Widget _buildMediaSection(ThemeState themeState, bool isDark) {
    return _buildCard(
      title: 'Product media',
      icon: Icons.photo_library_rounded,
      themeState: themeState,
      isDark: isDark,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: _isSaving || _isUploadingImage || _images.length >= 8
                  ? null
                  : _uploadProductImage,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 56),
              ),
              icon: _isUploadingImage
                  ? const SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.cloud_upload_outlined),
              label: Text(_isUploadingImage ? 'Uploading…' : 'Upload image'),
            ),
          ),
          const SizedBox(height: 6),
          Text('JPEG, PNG or WebP · 8 MB per image · Up to 8 images',
              style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: _buildTextField(
                  controller: _newImageUrlController,
                  label: 'Or add an image URL',
                  hint: 'https://…',
                  isDark: isDark,
                ),
              ),
              const SizedBox(width: 8),
              TextButton(
                onPressed: _isSaving || _isUploadingImage || _images.length >= 8
                    ? null
                    : _addProductImageUrl,
                child: const Text('Add'),
              ),
            ],
          ),
          if (_images.isNotEmpty) ...[
            const SizedBox(height: 16),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: _images.asMap().entries.map((entry) {
                final idx = entry.key;
                final url = entry.value;
                final isCover = idx == 0;

                return Container(
                  width: 100,
                  decoration: BoxDecoration(
                    color: isDark
                        ? const Color(0xFF0B0F0D)
                        : const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: isCover
                          ? themeState.currentPalette.primary
                          : (isDark
                              ? const Color(0xFF222C27)
                              : const Color(0xFFCBD5E1)),
                      width: isCover ? 2 : 1,
                    ),
                  ),
                  child: Column(
                    children: [
                      ClipRRect(
                        borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(7)),
                        child: SizedBox(
                          height: 75,
                          width: double.infinity,
                          child: ImagePreview(url: url, fit: BoxFit.cover),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 4, vertical: 4),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            if (isCover)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 4, vertical: 1),
                                decoration: BoxDecoration(
                                  color: themeState.currentPalette.primary,
                                  borderRadius: BorderRadius.circular(3),
                                ),
                                child: const Text('Cover',
                                    style: TextStyle(
                                        fontSize: 8.5,
                                        fontWeight: FontWeight.w800,
                                        color: Colors.white)),
                              )
                            else
                              InkWell(
                                onTap: () {
                                  setState(() {
                                    final img = _images.removeAt(idx);
                                    _images.insert(0, img);
                                  });
                                },
                                child: Text('Make Cover',
                                    style: TextStyle(
                                        fontSize: 9,
                                        fontWeight: FontWeight.w700,
                                        color:
                                            themeState.currentPalette.primary)),
                              ),
                            InkWell(
                              onTap: () =>
                                  setState(() => _images.removeAt(idx)),
                              child: const Icon(Icons.delete_outline_rounded,
                                  size: 15, color: Color(0xFFEF4444)),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCategorySection(
      List<CategoryModel> categories, ThemeState themeState, bool isDark) {
    final validCategories = <MapEntry<String, String>>[];
    for (final category in categories) {
      if (RegExp(r'^[0-9a-fA-F]{24}$').hasMatch(category.id)) {
        validCategories.add(MapEntry(category.id, category.name));
      }
      for (final subcategory
          in category.subCategories.where((item) => item.isActive)) {
        if (RegExp(r'^[0-9a-fA-F]{24}$').hasMatch(subcategory.id)) {
          validCategories.add(MapEntry(
              subcategory.id, '${category.name} / ${subcategory.name}'));
        }
      }
    }
    final selectedCategoryIsAvailable =
        validCategories.any((entry) => entry.key == _selectedCategory);

    return _buildCard(
      title: 'Category',
      icon: Icons.category_rounded,
      themeState: themeState,
      isDark: isDark,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Category *',
              style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: isDark
                      ? const Color(0xFFCBD5E1)
                      : const Color(0xFF475569))),
          const SizedBox(height: 6),
          DropdownButtonFormField<String>(
            isExpanded: true,
            key: ValueKey('cat_${_selectedCategory}_${validCategories.length}'),
            initialValue:
                selectedCategoryIsAvailable ? _selectedCategory : null,
            dropdownColor: isDark ? const Color(0xFF141A17) : Colors.white,
            decoration: InputDecoration(
              isDense: true,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
            ),
            validator: (value) => value == null ? 'Choose a category' : null,
            items: validCategories
                .map((category) => DropdownMenuItem(
                    value: category.key,
                    child: Text(category.value,
                        style: const TextStyle(fontSize: 12.5))))
                .toList(),
            onChanged: (val) {
              setState(() {
                _selectedCategory = val;
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildCollectionsSection(ThemeState themeState, bool isDark) {
    final collectionState = context.watch<CollectionBloc>().state;
    final options = <MapEntry<String, String>>[];
    for (final collection
        in collectionState.collections.where((item) => item.isActive)) {
      if (RegExp(r'^[0-9a-fA-F]{24}$').hasMatch(collection.id)) {
        options.add(MapEntry(collection.id, collection.name));
      }
      for (final child
          in collection.subCollections.where((item) => item.isActive)) {
        final id = child.id;
        if (id != null && RegExp(r'^[0-9a-fA-F]{24}$').hasMatch(id)) {
          options.add(MapEntry(id, '${collection.name} / ${child.name}'));
        }
      }
    }

    return _buildCard(
      title: 'Collections and crops',
      icon: Icons.collections_bookmark_rounded,
      themeState: themeState,
      isDark: isDark,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DropdownButtonFormField<String>(
            isExpanded: true,
            initialValue: null,
            dropdownColor: isDark ? const Color(0xFF141A17) : Colors.white,
            decoration: InputDecoration(
                labelText: collectionState.isLoading
                    ? 'Loading collections…'
                    : 'Add a collection or crop',
                isDense: true,
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(8))),
            items: options
                .map((option) => DropdownMenuItem(
                    value: option.key,
                    child: Text(option.value,
                        style: const TextStyle(fontSize: 12.5))))
                .toList(),
            onChanged: (id) {
              if (id != null && !_assignedCollections.contains(id)) {
                setState(() => _assignedCollections.add(id));
              }
            },
          ),
          const SizedBox(height: 12),
          if (_assignedCollections.isEmpty)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color:
                    isDark ? const Color(0xFF0B0F0D) : const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(
                    color: isDark
                        ? const Color(0xFF222C27)
                        : const Color(0xFFE2E8F0)),
              ),
              child: Center(
                child: Text(
                  collectionState.collections.isEmpty
                      ? 'No collections are available. Create one first.'
                      : 'No collections assigned yet.',
                  style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
                ),
              ),
            )
          else ...[
            Text(
              'Currently Assigned (${_assignedCollections.length}):',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color:
                    isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569),
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: _assignedCollections.map((id) {
                final col = options
                        .where((option) => option.key == id)
                        .firstOrNull
                        ?.value ??
                    'Unavailable collection';
                final isSpecial = col.toLowerCase().contains('buy') ||
                    col.toLowerCase().contains('crop');
                return Chip(
                  label: Text(
                    col,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: isSpecial
                          ? const Color(0xFF8B5CF6)
                          : const Color(0xFF059669),
                    ),
                  ),
                  avatar: Icon(
                    isSpecial ? Icons.auto_awesome_rounded : Icons.eco_rounded,
                    size: 13,
                    color: isSpecial
                        ? const Color(0xFF8B5CF6)
                        : const Color(0xFF10B981),
                  ),
                  deleteIcon: const Icon(Icons.close_rounded, size: 14),
                  onDeleted: () =>
                      setState(() => _assignedCollections.remove(id)),
                  backgroundColor: isSpecial
                      ? const Color(0xFF8B5CF6).withValues(alpha: 0.12)
                      : const Color(0xFF10B981).withValues(alpha: 0.12),
                  side: BorderSide(
                    color: isSpecial
                        ? const Color(0xFF8B5CF6).withValues(alpha: 0.35)
                        : const Color(0xFF10B981).withValues(alpha: 0.35),
                    width: 0.8,
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildVariantsSection(
      ThemeState themeState, bool isDark, ProductModel? product) {
    return _buildCard(
      title: 'Variants and pricing',
      icon: Icons.tune_rounded,
      themeState: themeState,
      isDark: isDark,
      child: Column(
        children: [
          Wrap(
            spacing: 12,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text('Multi-Variant Breakdown',
                  style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: isDark
                          ? const Color(0xFFF8FAFC)
                          : const Color(0xFF0F172A))),
              ElevatedButton.icon(
                onPressed: () {
                  setState(() {
                    _variants.add(_VariantEditRow(
                      title: TextEditingController(),
                      sku: TextEditingController(text: ''),
                      price: TextEditingController(),
                      mrp: TextEditingController(),
                      packSize: TextEditingController(),
                      packSizeUnit: TextEditingController(),
                      productWeight: TextEditingController(),
                      initialStock: TextEditingController(text: '0'),
                      length: TextEditingController(),
                      width: TextEditingController(),
                      height: TextEditingController(),
                      shippingChargeOverride: TextEditingController(),
                      codChargeOverride: TextEditingController(),
                      isDefault: false,
                      isActive: true,
                    ));
                  });
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: themeState.currentPalette.primary,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(6)),
                ),
                icon: const Icon(Icons.add_rounded,
                    size: 14, color: Colors.white),
                label: const Text('Add Variant',
                    style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: Colors.white)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ..._variants.asMap().entries.map((entry) {
            final idx = entry.key;
            final v = entry.value;

            return Container(
              key: ObjectKey(v),
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isDark
                    ? const Color(0xFF0B0F0D).withValues(alpha: .75)
                    : const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: v.isDefault
                      ? themeState.currentPalette.primary.withValues(alpha: .45)
                      : (isDark
                          ? const Color(0xFF222C27)
                          : const Color(0xFFE2E8F0)),
                ),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Semantics(
                        header: true,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(
                            color: themeState.currentPalette.primary
                                .withValues(alpha: isDark ? .18 : .10),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            'Variant-${idx + 1}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                              color: isDark
                                  ? Colors.white
                                  : themeState.currentPalette.primary,
                            ),
                          ),
                        ),
                      ),
                      if (v.isDefault) ...[
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: const Color(0xFF16834B)
                                .withValues(alpha: isDark ? .20 : .12),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            'DEFAULT',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: isDark
                                  ? const Color(0xFF34D399)
                                  : const Color(0xFF16834B),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(children: [
                    Expanded(
                        flex: 3,
                        child: _buildTextField(
                            controller: v.title,
                            label: 'Variant label *',
                            hint: '1 Liter',
                            isDark: isDark,
                            validator: (value) =>
                                value == null || value.trim().isEmpty
                                    ? 'Required'
                                    : null)),
                    const SizedBox(width: 8),
                    Expanded(
                        flex: 2,
                        child: _buildTextField(
                            controller: v.sku,
                            label: 'SKU',
                            enabled: false,
                            hint: 'Generated by server',
                            isDark: isDark)),
                    const SizedBox(width: 8),
                    Expanded(
                        flex: 2,
                        child: _buildTextField(
                            controller: v.price,
                            label: 'Price (₹) *',
                            hint: '0.00',
                            isDark: isDark,
                            isNumber: true,
                            validator: (value) =>
                                double.tryParse(value ?? '') == null
                                    ? 'Required'
                                    : null)),
                    const SizedBox(width: 8),
                    Expanded(
                        flex: 2,
                        child: _buildTextField(
                            controller: v.mrp,
                            label: 'MRP (₹) *',
                            hint: '0.00',
                            isDark: isDark,
                            isNumber: true,
                            validator: (value) =>
                                double.tryParse(value ?? '') == null
                                    ? 'Required'
                                    : null)),
                    if (_variants.length > 1)
                      IconButton(
                          icon: const Icon(Icons.delete_outline_rounded,
                              size: 18, color: Color(0xFFEF4444)),
                          onPressed: () {
                            setState(() {
                              final removed = _variants.removeAt(idx);
                              removed.dispose();
                              if (removed.isDefault) {
                                final replacement = _variants
                                    .where((row) => row.isActive)
                                    .firstOrNull;
                                if (replacement != null) {
                                  replacement.isDefault = true;
                                }
                              }
                            });
                          }),
                  ]),
                  const SizedBox(height: 8),
                  _buildTextField(
                    controller: v.costPrice,
                    label: 'Unit cost to business (₹)',
                    hint: 'Optional',
                    isDark: isDark,
                    isNumber: true,
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) return null;
                      final cost = double.tryParse(value.trim());
                      return cost == null || !cost.isFinite || cost < 0
                          ? 'Enter a non-negative cost'
                          : null;
                    },
                  ),
                  const SizedBox(height: 8),
                  Row(children: [
                    Expanded(
                        child: _buildTextField(
                            controller: v.packSize,
                            label: 'Pack size *',
                            hint: '1',
                            isDark: isDark,
                            isNumber: true,
                            validator: (value) =>
                                double.tryParse(value ?? '') == null
                                    ? 'Required'
                                    : null)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _unitDropdown(
                        key: ObjectKey(v.packSizeUnit),
                        label: 'Pack unit *',
                        current: v.packSizeUnit.text,
                        options: const {
                          'ml': 'Millilitre (ml)',
                          'litre': 'Litre (L)',
                          'g': 'Gram (g)',
                          'kg': 'Kilogram (kg)',
                          'unit': 'Unit / piece'
                        },
                        isDark: isDark,
                        onChanged: (value) => v.packSizeUnit.text = value,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                        child: _buildTextField(
                            controller: v.productWeight,
                            label: 'Weight (${v.weightUnit}) *',
                            hint: '0',
                            isDark: isDark,
                            isNumber: true,
                            validator: (value) =>
                                double.tryParse(value ?? '') == null
                                    ? 'Required'
                                    : null)),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildTextField(
                        controller: v.initialStock,
                        label: product == null
                            ? 'Opening stock *'
                            : 'Current stock',
                        hint: '0',
                        isDark: isDark,
                        isNumber: true,
                        enabled: product == null,
                        validator: (value) {
                          if (product != null) return null;
                          final amount = int.tryParse(value?.trim() ?? '');
                          return amount != null &&
                                  amount >= 0 &&
                                  amount <= 1000000
                              ? null
                              : 'Enter 0–1,000,000';
                        },
                      ),
                    ),
                  ]),
                  const SizedBox(height: 8),
                  Row(children: [
                    Expanded(
                        child: _buildTextField(
                            controller: v.length,
                            label: 'Length (${v.dimensionUnit})',
                            hint: '0',
                            isDark: isDark,
                            isNumber: true,
                            validator: (value) => product != null &&
                                    RegExp(r'^[0-9a-fA-F]{24}$').hasMatch(v.id) &&
                                    [v.length, v.width, v.height]
                                        .every((field) => field.text.trim().isEmpty)
                                ? null
                                : _validateDimension(value))),
                    const SizedBox(width: 8),
                    Expanded(
                        child: _buildTextField(
                            controller: v.width,
                            label: 'Width (${v.dimensionUnit})',
                            hint: '0',
                            isDark: isDark,
                            isNumber: true,
                            validator: (value) => product != null &&
                                    RegExp(r'^[0-9a-fA-F]{24}$').hasMatch(v.id) &&
                                    [v.length, v.width, v.height]
                                        .every((field) => field.text.trim().isEmpty)
                                ? null
                                : _validateDimension(value))),
                    const SizedBox(width: 8),
                    Expanded(
                        child: _buildTextField(
                            controller: v.height,
                            label: 'Height (${v.dimensionUnit})',
                            hint: '0',
                            isDark: isDark,
                            isNumber: true,
                            validator: (value) => product != null &&
                                    RegExp(r'^[0-9a-fA-F]{24}$').hasMatch(v.id) &&
                                    [v.length, v.width, v.height]
                                        .every((field) => field.text.trim().isEmpty)
                                ? null
                                : _validateDimension(value))),
                  ]),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Customer delivery pricing',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: isDark
                            ? const Color(0xFFF8FAFC)
                            : const Color(0xFF0F172A),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Blank uses the global policy/provider quote. 0 explicitly waives the charge. Free-shipping eligibility follows the global mixed-cart strategy and takes precedence over a positive shipping override when waived.',
                      style: TextStyle(fontSize: 11),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 12,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      SizedBox(
                        width: 240,
                        child: _buildTextField(
                          controller: v.shippingChargeOverride,
                          label: 'Shipping charge override (₹)',
                          hint: 'Blank = global; 0 = free',
                          isDark: isDark,
                          isNumber: true,
                          decimal: true,
                          validator: _validateOptionalCharge,
                        ),
                      ),
                      SizedBox(
                        width: 240,
                        child: _buildTextField(
                          controller: v.codChargeOverride,
                          label: 'COD surcharge override (₹)',
                          hint: 'Blank = global; 0 = free',
                          isDark: isDark,
                          isNumber: true,
                          decimal: true,
                          validator: _validateOptionalCharge,
                        ),
                      ),
                      SizedBox(
                        width: 130,
                        child: _buildTextField(
                          controller: v.gstPercentage,
                          label: 'GST %',
                          hint: '0–100',
                          isDark: isDark,
                          isNumber: true,
                          decimal: true,
                          validator: (val) {
                            final t = val?.trim() ?? '';
                            if (t.isEmpty) return null;
                            final n = double.tryParse(t);
                            if (n == null || n < 0 || n > 100) {
                              return '0–100';
                            }
                            return null;
                          },
                        ),
                      ),
                      SizedBox(
                        width: 110,
                        child: _buildTextField(
                          controller: v.packQuantity,
                          label: 'Pack qty',
                          hint: '1',
                          isDark: isDark,
                          isNumber: true,
                          validator: (val) {
                            final n = int.tryParse(val?.trim() ?? '');
                            if (n == null || n < 1) return '>= 1';
                            return null;
                          },
                        ),
                      ),
                      SizedBox(
                        width: 170,
                        child: DropdownButtonFormField<String>(
                          isExpanded: true,
                          initialValue: v.paymentMethod,
                          decoration: const InputDecoration(
                            labelText: 'Payment method',
                            isDense: true,
                          ),
                          items: const [
                            DropdownMenuItem(
                                value: 'BOTH', child: Text('Online + COD')),
                            DropdownMenuItem(
                                value: 'ONLINE', child: Text('Online only')),
                            DropdownMenuItem(
                                value: 'COD', child: Text('COD only')),
                          ],
                          onChanged: (val) {
                            if (val == null) return;
                            setState(() {
                              v.paymentMethod = val;
                              if (val == 'COD') {
                                v.isPrepaidAllowed = false;
                                v.isPartialPaymentAllowed = false;
                              } else if (!v.isPrepaidAllowed &&
                                  !v.isPartialPaymentAllowed) {
                                v.isPrepaidAllowed = true;
                              }
                            });
                          },
                        ),
                      ),
                      if (v.paymentMethod != 'COD') ...[
                        SizedBox(
                          width: 175,
                          child: Material(
                            type: MaterialType.transparency,
                            child: CheckboxListTile(
                              contentPadding: EdgeInsets.zero,
                              dense: true,
                              controlAffinity: ListTileControlAffinity.leading,
                              title: const Text('Prepaid allowed'),
                              value: v.isPrepaidAllowed,
                              onChanged: (val) {
                                if (val != null) {
                                  setState(() => v.isPrepaidAllowed = val);
                                }
                              },
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 185,
                          child: Material(
                            type: MaterialType.transparency,
                            child: CheckboxListTile(
                              contentPadding: EdgeInsets.zero,
                              dense: true,
                              controlAffinity: ListTileControlAffinity.leading,
                              title: const Text('Partial allowed'),
                              value: v.isPartialPaymentAllowed,
                              onChanged: (val) {
                                if (val != null) {
                                  setState(
                                      () => v.isPartialPaymentAllowed = val);
                                }
                              },
                            ),
                          ),
                        ),
                        if (v.isPartialPaymentAllowed)
                          SizedBox(
                            width: 140,
                            child: _buildTextField(
                              controller: v.minimumPartialPaymentPercentage,
                              label: 'Min partial %',
                              hint: '10–99',
                              isDark: isDark,
                              isNumber: true,
                              decimal: true,
                              validator: (val) {
                                final n = double.tryParse(val?.trim() ?? '');
                                if (n == null || n < 10 || n > 99) {
                                  return '10–99';
                                }
                                return null;
                              },
                            ),
                          ),
                      ],
                      SizedBox(
                        width: 240,
                        child: Material(
                          type: MaterialType.transparency,
                          child: CheckboxListTile(
                            contentPadding: EdgeInsets.zero,
                            dense: true,
                            controlAffinity: ListTileControlAffinity.leading,
                            title: const Text('Free shipping eligible'),
                            value: v.freeShipping,
                            onChanged: (value) {
                              if (value != null) {
                                setState(() => v.freeShipping = value);
                              }
                            },
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                      spacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Row(mainAxisSize: MainAxisSize.min, children: [
                          Checkbox(
                              value: v.isActive,
                              onChanged: (value) {
                                if (value == null) return;
                                setState(() {
                                  v.isActive = value;
                                  if (!value && v.isDefault) {
                                    v.isDefault = false;
                                    final replacement = _variants
                                        .where(
                                            (row) => row != v && row.isActive)
                                        .firstOrNull;
                                    if (replacement != null) {
                                      replacement.isDefault = true;
                                    }
                                  } else if (value &&
                                      !_variants.any((row) =>
                                          row.isActive && row.isDefault)) {
                                    v.isDefault = true;
                                  }
                                });
                              }),
                          const Text('Active'),
                        ]),
                        Row(mainAxisSize: MainAxisSize.min, children: [
                          Checkbox(
                              value: v.isDefault,
                              onChanged: !v.isActive
                                  ? null
                                  : (value) {
                                      if (value == true) {
                                        setState(() {
                                          for (final row in _variants) {
                                            row.isDefault = false;
                                          }
                                          v.isDefault = true;
                                        });
                                      }
                                    }),
                          const Text('Default'),
                        ]),
                        if (product != null &&
                            RegExp(r'^[0-9a-fA-F]{24}$').hasMatch(v.id)) ...[
                          Text(
                              'Stock: ${product.variants.where((item) => item.id == v.id).firstOrNull?.inventoryQuantity ?? 0}'),
                          TextButton(
                              onPressed: () => _adjustStock(product, v),
                              child: const Text('Adjust stock')),
                          TextButton(
                              onPressed: () => _showStockHistory(product, v),
                              child: const Text('History')),
                        ] else
                          const Text(
                              'Opening stock is recorded after creation.'),
                      ]),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildDescriptionSection(ThemeState themeState, bool isDark) {
    return _buildCard(
      title: 'Product description',
      icon: Icons.description_rounded,
      themeState: themeState,
      isDark: isDark,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 4,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              const Text(
                'Description',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
              ),
              TextButton.icon(
                onPressed: _showDescriptionMobilePreview,
                icon: const Icon(Icons.phone_android_rounded, size: 16),
                label: const Text('Mobile Preview'),
              ),
              TextButton.icon(
                onPressed: _toggleDescriptionEditorMode,
                icon: Icon(_isHtmlDescriptionMode
                    ? Icons.edit_note_rounded
                    : Icons.code_rounded),
                label: Text(
                    _isHtmlDescriptionMode ? 'Visual Editor' : 'HTML Editor'),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            'Add product features, benefits, application instructions, and specifications.',
            style: TextStyle(
              fontSize: 11.5,
              color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            height: 360,
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF0B0F0D) : Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color:
                    isDark ? const Color(0xFF222C27) : const Color(0xFFE2E8F0),
              ),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Column(
                children: [
                  if (!_isHtmlDescriptionMode) ...[
                    quill.QuillSimpleToolbar(
                      controller: _richDescriptionController,
                      config: const quill.QuillSimpleToolbarConfig(
                        showFontFamily: false,
                        showFontSize: false,
                        showInlineCode: false,
                        showSubscript: false,
                        showSuperscript: false,
                        showCodeBlock: false,
                        showSearchButton: false,
                        showColorButton: false,
                        showBackgroundColorButton: false,
                        showListCheck: false,
                        showUndo: true,
                        showRedo: true,
                        showBoldButton: true,
                        showItalicButton: true,
                        showUnderLineButton: true,
                        showStrikeThrough: true,
                        showListNumbers: true,
                        showListBullets: true,
                        showIndent: true,
                        showAlignmentButtons: true,
                        showLink: true,
                        showQuote: true,
                        showClearFormat: true,
                      ),
                    ),
                    Divider(
                      height: 1,
                      color: isDark
                          ? const Color(0xFF222C27)
                          : const Color(0xFFE2E8F0),
                    ),
                  ],
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: _isHtmlDescriptionMode
                          ? TextField(
                              controller: _htmlDescriptionController,
                              expands: true,
                              maxLines: null,
                              minLines: null,
                              keyboardType: TextInputType.multiline,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontFamily: 'monospace',
                                color: isDark
                                    ? const Color(0xFFF1F5F9)
                                    : const Color(0xFF0F172A),
                              ),
                              decoration: const InputDecoration(
                                border: InputBorder.none,
                                hintText:
                                    'Write compatible HTML, for example: <p>Product benefit</p><ul><li>Detail</li></ul>',
                              ),
                            )
                          : quill.QuillEditor.basic(
                              controller: _richDescriptionController,
                              config: const quill.QuillEditorConfig(
                                placeholder:
                                    'Provide a detailed description of the product features, benefits, and specifications...',
                              ),
                            ),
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

  Widget _buildCard({
    required String title,
    required IconData icon,
    required ThemeState themeState,
    required bool isDark,
    required Widget child,
  }) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final primary = themeState.currentPalette.primary;
    return Container(
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: theme.dividerColor.withValues(alpha: isDark ? .20 : .16),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? .18 : .03),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: primary.withValues(alpha: isDark ? .18 : .10),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: primary.withValues(alpha: .25),
                    ),
                  ),
                  child: Icon(
                    icon,
                    size: 18,
                    color: isDark ? const Color(0xFF34D399) : primary,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.2,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Divider(
              height: 1,
              color: theme.dividerColor.withValues(alpha: .14),
            ),
            const SizedBox(height: 16),
            child,
          ],
        ),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required String hint,
    required bool isDark,
    bool isNumber = false,
    bool decimal = false,
    bool enabled = true,
    ValueChanged<String>? onChanged,
    int maxLines = 1,
    int? maxLength,
    String? Function(String?)? validator,
  }) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569),
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: controller,
          onChanged: onChanged,
          enabled: enabled,
          keyboardType: isNumber
              ? TextInputType.numberWithOptions(decimal: decimal)
              : TextInputType.text,
          maxLines: maxLines,
          maxLength: maxLength,
          validator: validator,
          style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color:
                  isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A)),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
            isDense: true,
            filled: true,
            fillColor:
                isDark ? const Color(0xFF0B0F0D) : const Color(0xFFF8FAFC),
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(
                color: theme.dividerColor.withValues(alpha: .25),
              ),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
              borderSide: BorderSide(
                color:
                    isDark ? const Color(0xFF222C27) : const Color(0xFFE2E8F0),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

String? _validateDimension(String? value) {
  final number = double.tryParse(value?.trim() ?? '');
  return number != null && number.isFinite && number > 0
      ? null
      : 'Enter a positive measurement in cm';
}

Widget _unitDropdown({
  required Key key,
  required String label,
  required String current,
  required Map<String, String> options,
  required bool isDark,
  required ValueChanged<String> onChanged,
}) {
  final choices = {...options};
  if (current.isNotEmpty && !choices.containsKey(current)) {
    choices[current] = current;
  }
  return Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w700,
          color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569),
        ),
      ),
      const SizedBox(height: 6),
      DropdownButtonFormField<String>(
        key: key,
        initialValue: current.isEmpty ? null : current,
        isExpanded: true,
        dropdownColor: isDark ? const Color(0xFF141A17) : Colors.white,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: isDark ? const Color(0xFFF8FAFC) : const Color(0xFF0F172A),
        ),
        hint: const Text(
          'Select unit',
          style: TextStyle(fontSize: 12, color: Color(0xFF94A3B8)),
        ),
        decoration: InputDecoration(
          isDense: true,
          filled: true,
          fillColor: isDark ? const Color(0xFF0B0F0D) : const Color(0xFFF8FAFC),
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(10),
            borderSide: BorderSide(
              color: isDark ? const Color(0xFF222C27) : const Color(0xFFE2E8F0),
            ),
          ),
        ),
        items: choices.entries
            .map((entry) => DropdownMenuItem(
                  value: entry.key,
                  child: Text(entry.value, overflow: TextOverflow.ellipsis),
                ))
            .toList(),
        validator: (value) => value == null ? 'Required' : null,
        onChanged: (value) {
          if (value != null) onChanged(value);
        },
      ),
    ],
  );
}
