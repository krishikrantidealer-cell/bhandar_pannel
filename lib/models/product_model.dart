import 'category_model.dart';

class ProductVariant {
  final String id;
  final String title;
  final double price;
  final double mrp;
  final int inventoryQuantity;
  final String? sku;
  final String? weight;
  final double? packSize;
  final String? packSizeUnit;
  final int? packQuantity;
  final double? productWeight;
  final String? productWeightUnit;
  final double? length;
  final double? width;
  final double? height;
  final String? dimensionUnit;
  final double? pricePerBaseUnit;
  final double? costPrice;
  final double? gstPercentage;
  final int displayOrder;
  final bool isDefault;
  final bool isActive;
  final String? paymentMethod;
  final bool? isPrepaidAllowed;
  final bool? isPartialPaymentAllowed;
  final double? minimumPartialPaymentPercentage;
  final double? codCharge;
  final bool freeShipping;
  final double? shippingChargeOverride;
  final double? codChargeOverride;

  ProductVariant({
    required this.id,
    required this.title,
    required this.price,
    required this.mrp,
    this.inventoryQuantity = 0,
    this.sku,
    this.weight,
    this.packSize,
    this.packSizeUnit,
    this.packQuantity,
    this.productWeight,
    this.productWeightUnit,
    this.length,
    this.width,
    this.height,
    this.dimensionUnit,
    this.pricePerBaseUnit,
    this.costPrice,
    this.gstPercentage,
    this.displayOrder = 0,
    this.isDefault = false,
    this.isActive = true,
    this.paymentMethod,
    this.isPrepaidAllowed,
    this.isPartialPaymentAllowed,
    this.minimumPartialPaymentPercentage,
    this.codCharge,
    this.freeShipping = false,
    this.shippingChargeOverride,
    this.codChargeOverride,
  });

  double get discountPercent => mrp > price && mrp > 0
      ? (((mrp - price) / mrp) * 100).floorToDouble().clamp(0.0, 100.0)
      : 0.0;

  factory ProductVariant.fromJson(Map<String, dynamic> json) {
    int parsedStock = 0;
    final rawStock = json['inventoryQuantity'] ??
        json['inventory_quantity'] ??
        json['stock'];
    if (rawStock is num) {
      parsedStock = rawStock.toInt();
    } else if (rawStock != null) {
      parsedStock = int.tryParse(rawStock.toString()) ?? 0;
    }

    double parsedPrice = 0.0;
    final rawPrice = json['displayRate'] ?? json['price'];
    if (rawPrice is num) {
      parsedPrice = rawPrice.toDouble();
    } else if (rawPrice != null) {
      parsedPrice = double.tryParse(rawPrice.toString()) ?? 0.0;
    }

    double parsedMrp = parsedPrice;
    final rawMrp = json['printedMrp'] ??
        json['mrp'] ??
        json['compareAtPrice'] ??
        json['compare_at_price'];
    if (rawMrp is num) {
      parsedMrp = rawMrp.toDouble();
    } else if (rawMrp != null) {
      parsedMrp = double.tryParse(rawMrp.toString()) ?? parsedPrice;
    }

    return ProductVariant(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      title:
          (json['label'] ?? json['title'] ?? json['option'] ?? '').toString(),
      price: parsedPrice,
      mrp: parsedMrp >= parsedPrice ? parsedMrp : parsedPrice,
      inventoryQuantity: parsedStock,
      sku: json['sku']?.toString(),
      weight: json['weight']?.toString(),
      packSize: _doubleOrNull(json['packSize']),
      packSizeUnit: json['packSizeUnit']?.toString(),
      packQuantity: _intOrNull(json['packQuantity']),
      productWeight: _doubleOrNull(json['productWeight']),
      productWeightUnit: json['productWeightUnit']?.toString(),
      length: _doubleOrNull((json['dimensions'] as Map?)?['length']),
      width: _doubleOrNull((json['dimensions'] as Map?)?['width']),
      height: _doubleOrNull((json['dimensions'] as Map?)?['height']),
      dimensionUnit: (json['dimensions'] as Map?)?['unit']?.toString(),
      pricePerBaseUnit: _doubleOrNull(json['pricePerBaseUnit']),
      costPrice: _doubleOrNull(json['costPrice']),
      gstPercentage: _doubleOrNull(json['gstPercentage']),
      displayOrder: _intOrNull(json['displayOrder']) ?? 0,
      isDefault: json['isDefault'] == true,
      isActive: json['isActive'] == true,
      paymentMethod: json['paymentMethod']?.toString(),
      isPrepaidAllowed: json['isPrepaidAllowed'] as bool?,
      isPartialPaymentAllowed: json['isPartialPaymentAllowed'] as bool?,
      minimumPartialPaymentPercentage:
          _doubleOrNull(json['minimumPartialPaymentPercentage']),
      codCharge: _doubleOrNull(json['codCharge']),
      freeShipping: json['freeShipping'] == true,
      shippingChargeOverride: _doubleOrNull(json['shippingChargeOverride']),
      codChargeOverride: _doubleOrNull(json['codChargeOverride']),
    );
  }

  Map<String, dynamic> toJson() => {
        if (RegExp(r'^[0-9a-fA-F]{24}$').hasMatch(id)) '_id': id,
        'label': title,
        if (sku != null && sku!.isNotEmpty) 'sku': sku,
        if (packSize != null) 'packSize': packSize,
        if (packSizeUnit != null) 'packSizeUnit': packSizeUnit,
        if (packQuantity != null) 'packQuantity': packQuantity,
        if (productWeight != null) 'productWeight': productWeight,
        if (productWeightUnit != null) 'productWeightUnit': productWeightUnit,
        if (length != null && width != null && height != null)
          'dimensions': {
            'length': length,
            'width': width,
            'height': height,
            if (dimensionUnit != null) 'unit': dimensionUnit,
          },
        'displayRate': price,
        'printedMrp': mrp,
        if (gstPercentage != null) 'gstPercentage': gstPercentage,
        'stock': inventoryQuantity,
        if (pricePerBaseUnit != null) 'pricePerBaseUnit': pricePerBaseUnit,
        if (costPrice != null) 'costPrice': costPrice,
        'displayOrder': displayOrder,
        'isDefault': isDefault,
        'isActive': isActive,
        if (paymentMethod != null) 'paymentMethod': paymentMethod,
        if (isPrepaidAllowed != null) 'isPrepaidAllowed': isPrepaidAllowed,
        if (isPartialPaymentAllowed != null)
          'isPartialPaymentAllowed': isPartialPaymentAllowed,
        if (minimumPartialPaymentPercentage != null)
          'minimumPartialPaymentPercentage': minimumPartialPaymentPercentage,
        if (codCharge != null) 'codCharge': codCharge,
        'freeShipping': freeShipping,
        if (shippingChargeOverride != null)
          'shippingChargeOverride': shippingChargeOverride,
        if (codChargeOverride != null) 'codChargeOverride': codChargeOverride,
      };
}

double? _doubleOrNull(dynamic value) {
  if (value is num) return value.toDouble();
  if (value == null) return null;
  return double.tryParse(value.toString());
}

int? _intOrNull(dynamic value) {
  if (value is num) return value.toInt();
  if (value == null) return null;
  return int.tryParse(value.toString());
}

class ProductModel {
  static ProductModel? fromRouteExtra(Object? extra, String productId) {
    if (extra is ProductModel) return extra.id == productId ? extra : null;
    if (extra is! Map<String, dynamic>) return null;
    if ((extra['_id'] ?? extra['id'])?.toString() != productId) return null;
    try {
      return ProductModel.fromJson(extra);
    } on TypeError {
      return null;
    } on FormatException {
      return null;
    }
  }

  final String id;
  final String slug;
  final String title;
  final String? description;
  final String hsnCode;
  final String technicalName;
  final int? version;
  final bool isDeleted;
  final DateTime? deletedAt;
  final String category;
  final String? categoryId;
  final List<String> categoryIds;
  final String? subCategory;
  final String? productType;
  final List<String> tags;
  final List<String> assignedCollections;
  final List<String> collectionIds;
  final List<String> subCollectionIds;
  final String brand;
  final String status;
  final bool buy1get1;
  final List<String> images;
  final List<ProductVariant> variants;
  final double price;
  final double mrp;
  final int stock;
  final bool inStock;
  final bool isPublished;
  final bool isFeatured;
  final double rating;
  final int reviewsCount;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  ProductModel({
    required this.id,
    this.slug = '',
    required this.title,
    this.description,
    this.hsnCode = '',
    this.technicalName = '',
    this.version,
    this.isDeleted = false,
    this.deletedAt,
    required this.category,
    this.categoryId,
    this.categoryIds = const [],
    this.subCategory,
    this.productType,
    this.tags = const [],
    this.assignedCollections = const [],
    this.collectionIds = const [],
    this.subCollectionIds = const [],
    this.brand = '',
    this.status = '',
    this.buy1get1 = false,
    this.images = const [],
    this.variants = const [],
    required this.price,
    required this.mrp,
    this.stock = 0,
    this.inStock = false,
    this.isPublished = false,
    this.isFeatured = false,
    this.rating = 0,
    this.reviewsCount = 0,
    this.createdAt,
    this.updatedAt,
  });

  String get vendor => brand;
  String? get sku => variants.isNotEmpty &&
          variants.first.sku != null &&
          variants.first.sku!.isNotEmpty
      ? variants.first.sku
      : null;
  String get optionTitle =>
      variants.isNotEmpty ? variants.first.title : 'Default';
  String get mainImage => images.isNotEmpty ? images.first : '';
  double get discountPercent =>
      mrp > price && mrp > 0 ? ((mrp - price) / mrp) * 100 : 0.0;
  List<String> get collections => assignedCollections;

  /// Resolves all distinct Category models associated with this product
  List<CategoryModel> resolveAllCategories(List<CategoryModel> categories) {
    final allIds = <String>[
      if (categoryId != null && categoryId!.isNotEmpty) categoryId!,
      ...categoryIds,
      if (category.isNotEmpty &&
          RegExp(r'^[0-9a-fA-F]{24}$').hasMatch(category))
        category,
    ];

    final matched = <CategoryModel>[];
    for (final id in allIds) {
      final found =
          categories.where((c) => c.id == id || c.slug == id).firstOrNull;
      if (found != null && !matched.contains(found)) {
        matched.add(found);
      }
    }

    if (matched.isEmpty &&
        category.isNotEmpty &&
        !RegExp(r'^[0-9a-fA-F]{24}$').hasMatch(category)) {
      final foundByName = categories
          .where((c) => c.name.toLowerCase() == category.toLowerCase())
          .firstOrNull;
      if (foundByName != null) matched.add(foundByName);
    }
    return matched;
  }

  /// Resolves all human-readable category names
  List<String> resolveAllCategoryNames(List<CategoryModel> categories) {
    final cats = resolveAllCategories(categories);
    final names = cats.map((c) => c.name).toList();
    if (names.isEmpty) {
      if (category.isNotEmpty &&
          !RegExp(r'^[0-9a-fA-F]{24}$').hasMatch(category) &&
          category != 'General') {
        names.add(category);
      } else {
        names.add('General');
      }
    }
    return names;
  }

  /// Resolves the primary category model from category & categoryIds
  CategoryModel? resolvePrimaryCategory(List<CategoryModel> categories) {
    final matchedCats = resolveAllCategories(categories);
    if (matchedCats.isEmpty) return null;

    // Prioritize main parent categories
    const topParents = [
      'fungicides',
      'insecticides',
      'herbicides',
      'pgrs',
      'plant-growth-regulators',
      'fertilizers',
      'bio products',
      'bio-pesticides',
      'seeds',
      'micronutrients',
      'antibiotics',
      'organic fertilizers'
    ];
    for (final cat in matchedCats) {
      if (topParents.contains(cat.slug.toLowerCase()) ||
          topParents.contains(cat.name.toLowerCase())) {
        return cat;
      }
    }

    return matchedCats.first;
  }

  /// Resolves the actual human-readable Category name (e.g. "Fungicides")
  String resolveCategoryName(List<CategoryModel> categories) {
    final primary = resolvePrimaryCategory(categories);
    if (primary != null) return primary.name;
    if (category.isNotEmpty &&
        !RegExp(r'^[0-9a-fA-F]{24}$').hasMatch(category) &&
        category != 'General') {
      return category;
    }
    return 'General';
  }

  factory ProductModel.fromJson(Map<String, dynamic> json) {
    List<String> imgList = [];
    final rawImages = json['productImages'] ?? json['images'];
    if (rawImages is List) {
      final ordered = [...rawImages.whereType<Map>()]..sort((a, b) =>
          (_intOrNull(a['displayOrder']) ?? 0)
              .compareTo(_intOrNull(b['displayOrder']) ?? 0));
      for (var img in rawImages.where((item) => item is! Map)) {
        if (img is String) {
          if (img.isNotEmpty) imgList.add(img);
        }
      }
      for (final img in ordered) {
        final url = img['originalObjectName'] ??
            img['midObjectName'] ??
            img['lowObjectName'] ??
            img['original'] ??
            img['medium'] ??
            img['low'] ??
            img['src'] ??
            img['url'];
        if (url != null && url.toString().isNotEmpty)
          imgList.add(url.toString());
      }
    } else if (json['image'] != null) {
      if (json['image'] is String && json['image'].toString().isNotEmpty) {
        imgList.add(json['image'].toString());
      } else if (json['image'] is Map) {
        final url = json['image']['original'] ??
            json['image']['medium'] ??
            json['image']['src'] ??
            json['image']['url'];
        if (url != null && url.toString().isNotEmpty) {
          imgList.add(url.toString());
        }
      }
    }

    List<ProductVariant> varList = [];
    if (json['variants'] != null && json['variants'] is List) {
      varList = (json['variants'] as List)
          .whereType<Map>()
          .map((v) => ProductVariant.fromJson(Map<String, dynamic>.from(v)))
          .toList();
    }

    double basePrice = 0.0;
    if (json['price'] != null) {
      basePrice = (json['price'] is num)
          ? (json['price'] as num).toDouble()
          : double.tryParse(json['price'].toString()) ?? 0.0;
    } else if (varList.isNotEmpty) {
      basePrice = varList.first.price;
    }

    double baseMrp = basePrice;
    if (json['mrp'] != null || json['compareAtPrice'] != null) {
      final raw = json['mrp'] ?? json['compareAtPrice'];
      baseMrp = (raw is num)
          ? raw.toDouble()
          : double.tryParse(raw.toString()) ?? basePrice;
    } else if (varList.isNotEmpty && varList.first.mrp > 0) {
      baseMrp = varList.first.mrp;
    }

    int totalStock = 0;
    final rawStock = json['stock'] ?? json['inventoryQuantity'];
    if (rawStock is num) {
      totalStock = rawStock.toInt();
    } else if (rawStock != null) {
      totalStock = int.tryParse(rawStock.toString()) ?? 0;
    }
    if (totalStock == 0 && varList.isNotEmpty) {
      totalStock = varList.fold(0, (sum, v) => sum + v.inventoryQuantity);
    }

    String? rawCatId;
    String catName = 'General';

    if (json['category'] != null) {
      if (json['category'] is Map) {
        catName = json['category']['name']?.toString() ??
            json['category']['title']?.toString() ??
            'General';
        rawCatId = json['category']['_id']?.toString() ??
            json['category']['id']?.toString();
      } else {
        catName = json['category'].toString();
      }
    }

    if (json['categoryId'] != null) {
      if (json['categoryId'] is Map) {
        catName = json['categoryId']['name']?.toString() ??
            json['categoryId']['title']?.toString() ??
            catName;
        rawCatId = json['categoryId']['_id']?.toString() ??
            json['categoryId']['id']?.toString() ??
            rawCatId;
      } else {
        rawCatId ??= json['categoryId'].toString();
        if (catName == 'General') catName = json['categoryId'].toString();
      }
    }

    final List<String> catIdsList = [];
    if (json['categoryIds'] != null &&
        json['categoryIds'] is List &&
        (json['categoryIds'] as List).isNotEmpty) {
      for (final item in json['categoryIds'] as List) {
        if (item is Map) {
          final cid = item['_id'] ?? item['id'];
          if (cid != null) catIdsList.add(cid.toString());
          catName =
              item['name']?.toString() ?? item['title']?.toString() ?? catName;
        } else if (item != null) {
          catIdsList.add(item.toString());
        }
      }
    }
    if (rawCatId != null && !catIdsList.contains(rawCatId)) {
      catIdsList.add(rawCatId);
    }

    if (catName == 'General' &&
        json['productType'] != null &&
        json['productType'].toString().isNotEmpty) {
      catName = json['productType'].toString();
    }

    final List<String> tagList = [];
    if (json['tags'] != null && json['tags'] is List) {
      for (final t in json['tags']) {
        if (t != null && t.toString().isNotEmpty) {
          tagList.add(t.toString());
        }
      }
    }

    final List<String> collectionList = [];
    final rawCollections = json['assignedCollections'] ??
        json['collections'] ??
        json['assigned_collections'];
    if (rawCollections != null && rawCollections is List) {
      for (final c in rawCollections) {
        if (c != null && c.toString().isNotEmpty) {
          collectionList.add(c.toString());
        }
      }
    }

    final List<String> colIdsList = [];
    final rawColIds =
        json['collectionIds'] ?? json['collection_ids'] ?? json['collectionId'];
    if (rawColIds is List) {
      for (final c in rawColIds) {
        if (c != null && c.toString().isNotEmpty) colIdsList.add(c.toString());
      }
    } else if (rawColIds != null && rawColIds.toString().isNotEmpty) {
      colIdsList.add(rawColIds.toString());
    }

    final List<String> subColIdsList = [];
    final rawSubColIds = json['subCollectionIds'] ??
        json['sub_collection_ids'] ??
        json['subCollectionId'];
    if (rawSubColIds is List) {
      for (final s in rawSubColIds) {
        if (s != null && s.toString().isNotEmpty)
          subColIdsList.add(s.toString());
      }
    } else if (rawSubColIds != null && rawSubColIds.toString().isNotEmpty) {
      subColIdsList.add(rawSubColIds.toString());
    }

    String? resolvedSubCat = json['subCategory']?.toString() ??
        json['subcategory']?.toString() ??
        json['subCategoryId']?.toString() ??
        json['sub_category']?.toString();

    final pType = json['productType']?.toString();
    if (resolvedSubCat == null &&
        pType != null &&
        pType.isNotEmpty &&
        pType.toLowerCase() != catName.toLowerCase()) {
      resolvedSubCat = pType;
    }

    final productStatus = (json['status']?.toString() ?? '').toLowerCase();
    final activeStock = varList
        .where((variant) => variant.isActive)
        .fold<int>(0, (sum, variant) => sum + variant.inventoryQuantity);

    return ProductModel(
      id: (json['_id'] ?? json['id'] ?? json['handle'] ?? '').toString(),
      slug: (json['slug'] ?? json['handle'] ?? '').toString(),
      title: (json['title'] ?? json['name'] ?? 'Untitled Product').toString(),
      description: json['description']?.toString() ??
          json['bodyHtml']?.toString() ??
          json['body_html']?.toString(),
      hsnCode: (json['hsnCode'] ?? '').toString(),
      technicalName: (json['technicalName'] ?? '').toString(),
      version: _intOrNull(json['version']),
      isDeleted: json['isDeleted'] == true,
      deletedAt: json['deletedAt'] != null
          ? DateTime.tryParse(json['deletedAt'].toString())
          : null,
      category: catName,
      categoryId: rawCatId,
      categoryIds: catIdsList,
      subCategory: resolvedSubCat,
      productType: pType,
      tags: tagList,
      assignedCollections: collectionList,
      collectionIds: colIdsList,
      subCollectionIds: subColIdsList,
      brand: (json['brandName'] ?? json['vendor'] ?? json['brand'] ?? '')
          .toString(),
      status: productStatus,
      buy1get1: json['buy1get1'] == true,
      images: imgList,
      variants: varList,
      price: basePrice,
      mrp: baseMrp >= basePrice ? baseMrp : basePrice,
      stock: activeStock,
      inStock: activeStock > 0,
      isPublished: productStatus == 'active',
      isFeatured: json['isFeatured'] == true,
      rating: (json['averageRating'] is num)
          ? (json['averageRating'] as num).toDouble()
          : 0,
      reviewsCount: (json['totalReviews'] is num)
          ? (json['totalReviews'] as num).toInt()
          : 0,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'title': title,
        'description': description ?? '',
        'brandName': brand,
        'hsnCode': hsnCode,
        'technicalName': technicalName,
        'status': status.toUpperCase(),
        if (categoryId != null && categoryId!.isNotEmpty)
          'categoryId': categoryId,
        'assignedCollections': assignedCollections,
        'tags': tags,
        'isFeatured': isFeatured,
        'productImages': images
            .asMap()
            .entries
            .map((entry) => {
                  'originalObjectName': entry.value,
                  'midObjectName': entry.value,
                  'lowObjectName': entry.value,
                  'displayOrder': entry.key,
                })
            .toList(),
        'variants': variants.map((v) => v.toJson()).toList(),
      };

  ProductModel copyWith({
    String? id,
    String? title,
    String? description,
    String? category,
    String? categoryId,
    List<String>? categoryIds,
    String? subCategory,
    String? productType,
    List<String>? tags,
    List<String>? assignedCollections,
    List<String>? collectionIds,
    List<String>? subCollectionIds,
    String? brand,
    String? status,
    bool? buy1get1,
    List<String>? images,
    List<ProductVariant>? variants,
    double? price,
    double? mrp,
    int? stock,
    bool? inStock,
    bool? isPublished,
    bool? isFeatured,
  }) {
    return ProductModel(
      id: id ?? this.id,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      categoryId: categoryId ?? this.categoryId,
      categoryIds: categoryIds ?? this.categoryIds,
      subCategory: subCategory ?? this.subCategory,
      productType: productType ?? this.productType,
      tags: tags ?? this.tags,
      assignedCollections: assignedCollections ?? this.assignedCollections,
      collectionIds: collectionIds ?? this.collectionIds,
      subCollectionIds: subCollectionIds ?? this.subCollectionIds,
      brand: brand ?? this.brand,
      status: status ?? this.status,
      buy1get1: buy1get1 ?? this.buy1get1,
      images: images ?? this.images,
      variants: variants ?? this.variants,
      price: price ?? this.price,
      mrp: mrp ?? this.mrp,
      stock: stock ?? this.stock,
      inStock: inStock ?? this.inStock,
      isPublished: isPublished ?? this.isPublished,
      isFeatured: isFeatured ?? this.isFeatured,
      rating: rating,
      reviewsCount: reviewsCount,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
