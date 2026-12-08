class CategorySubcategoryModel {
  final String id;
  final String name;
  final String slug;
  final int displayOrder;
  final bool isActive;

  const CategorySubcategoryModel(
      {required this.id,
      required this.name,
      this.slug = '',
      this.displayOrder = 0,
      this.isActive = true});

  factory CategorySubcategoryModel.fromJson(Map<String, dynamic> json) =>
      CategorySubcategoryModel(
        id: (json['_id'] ?? json['id'] ?? '').toString(),
        name: (json['name'] ?? '').toString(),
        slug: (json['slug'] ?? '').toString(),
        displayOrder: int.tryParse((json['displayOrder'] ?? 0).toString()) ?? 0,
        isActive: json['isActive'] != false,
      );

  Map<String, dynamic> toJson() => {
        if (RegExp(r'^[0-9a-fA-F]{24}$').hasMatch(id)) '_id': id,
        'name': name,
        if (slug.isNotEmpty) 'slug': slug,
        'displayOrder': displayOrder,
        'isActive': isActive,
      };
}

class CategoryModel {
  final String id;
  final String name;
  final String slug;
  final String? title;
  final String? description;
  final String? bannerImage;
  final String? mainImage;
  final String? cataloguePdf;
  final List<CategorySubcategoryModel> subCategories;
  final int productsCount;
  final int displayOrder;
  final bool isActive;
  final int? version;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  CategoryModel({
    required this.id,
    required this.name,
    required this.slug,
    this.title,
    this.description,
    this.bannerImage,
    this.mainImage,
    this.cataloguePdf,
    this.subCategories = const [],
    this.productsCount = 0,
    this.displayOrder = 0,
    this.isActive = true,
    this.version,
    this.createdAt,
    this.updatedAt,
  });

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    final catName = (json['name'] ?? json['title'] ?? '').toString().trim();

    // Safe extraction of bannerImage
    String? bannerImg;
    if (json['bannerImage'] != null &&
        json['bannerImage'].toString().trim().isNotEmpty) {
      bannerImg = json['bannerImage'].toString().trim();
    } else if (json['image'] is Map && json['image']['src'] != null) {
      bannerImg = json['image']['src'].toString().trim();
    } else if (json['image'] != null &&
        json['image'].toString().trim().isNotEmpty) {
      bannerImg = json['image'].toString().trim();
    } else if (json['imageUrl'] != null &&
        json['imageUrl'].toString().trim().isNotEmpty) {
      bannerImg = json['imageUrl'].toString().trim();
    }

    final slug = (json['slug'] ??
            json['handle'] ??
            catName.toLowerCase().replaceAll(' ', '-'))
        .toString()
        .trim();

    // Safe extraction of mainImage
    String? mainImg;
    if (json['mainImage'] != null &&
        json['mainImage'].toString().trim().isNotEmpty) {
      mainImg = json['mainImage'].toString().trim();
    } else if (json['iconImage'] != null &&
        json['iconImage'].toString().trim().isNotEmpty) {
      mainImg = json['iconImage'].toString().trim();
    } else if (json['icon'] != null &&
        json['icon'].toString().trim().isNotEmpty) {
      mainImg = json['icon'].toString().trim();
    }

    final subCategories = (json['subCategories'] as List? ?? const [])
        .whereType<Map>()
        .map((item) =>
            CategorySubcategoryModel.fromJson(Map<String, dynamic>.from(item)))
        .toList();

    return CategoryModel(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      name: catName,
      slug: slug,
      title: json['title'] ?? json['bannerTitle'],
      description: json['description'],
      bannerImage: bannerImg,
      mainImage: mainImg,
      cataloguePdf: json['cataloguePdf'],
      subCategories: subCategories,
      productsCount: int.tryParse(
              (json['productsCount'] ?? json['products_count'] ?? 0)
                  .toString()) ??
          0,
      displayOrder: int.tryParse((json['displayOrder'] ?? 0).toString()) ?? 0,
      isActive: json['isActive'] != false,
      version: json['version'] != null
          ? int.tryParse(json['version'].toString())
          : null,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString())
          : null,
      updatedAt: json['updatedAt'] != null
          ? DateTime.tryParse(json['updatedAt'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        if (version != null) 'version': version,
        'name': name,
        'slug': slug,
        'bannerTitle': title ?? name,
        'description': description ?? '',
        'bannerImage': bannerImage ?? '',
        'mainImage': mainImage ?? '',
        'cataloguePdf': cataloguePdf ?? '',
        'displayOrder': displayOrder,
        'isActive': isActive,
        'subCategories': subCategories.map((item) => item.toJson()).toList(),
      };

  CategoryModel copyWith({
    String? id,
    String? name,
    String? slug,
    String? title,
    String? description,
    String? bannerImage,
    String? mainImage,
    String? cataloguePdf,
    List<CategorySubcategoryModel>? subCategories,
    int? productsCount,
    int? displayOrder,
    bool? isActive,
    int? version,
  }) {
    return CategoryModel(
      id: id ?? this.id,
      name: name ?? this.name,
      slug: slug ?? this.slug,
      title: title ?? this.title,
      description: description ?? this.description,
      bannerImage: bannerImage ?? this.bannerImage,
      mainImage: mainImage ?? this.mainImage,
      cataloguePdf: cataloguePdf ?? this.cataloguePdf,
      subCategories: subCategories ?? this.subCategories,
      productsCount: productsCount ?? this.productsCount,
      displayOrder: displayOrder ?? this.displayOrder,
      isActive: isActive ?? this.isActive,
      version: version ?? this.version,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }
}
