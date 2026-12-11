enum BannerType {
  home,
  category,
  exclusive,
  promotional,
  custom,
}

class BannerModel {
  final String id;
  final String title;
  final String? subtitle;
  final String imageUrl;
  final String? imageUrlMedium;
  final BannerType type;
  final String? placementType;
  final String? linkType;
  final String? linkValue;
  final String? externalUrl;
  final String? targetLink;
  final String? categorySlug;
  final int priority;
  final bool isActive;
  final DateTime? validUntil;

  BannerModel({
    required this.id,
    required this.title,
    this.subtitle,
    required this.imageUrl,
    this.imageUrlMedium,
    this.type = BannerType.home,
    String? placementType,
    this.linkType,
    this.linkValue,
    this.externalUrl,
    this.targetLink,
    this.categorySlug,
    this.priority = 0,
    this.isActive = true,
    this.validUntil,
  }) : placementType = (placementType ?? type.name).trim().toUpperCase();

  String get resolvedPlacement {
    final p = placementType?.trim().toUpperCase() ?? '';
    return p.isEmpty ? type.name.toUpperCase() : p;
  }

  factory BannerModel.fromJson(Map<String, dynamic> json) {
    final rawUpper = (json['type'] ?? json['bannerType'] ?? 'HOME')
        .toString()
        .trim()
        .toUpperCase()
        .replaceAll(RegExp(r'[\s-]+'), '_');
    final BannerType bType;
    if (rawUpper == 'EXCLUSIVE') {
      bType = BannerType.exclusive;
    } else if (rawUpper == 'PROMOTIONAL') {
      bType = BannerType.promotional;
    } else if (rawUpper == 'CATEGORY') {
      bType = BannerType.category;
    } else if (rawUpper == 'HOME' || rawUpper == 'HERO' || rawUpper.isEmpty) {
      bType = BannerType.home;
    } else {
      bType = BannerType.custom;
    }

    final lType = json['linkType']?.toString();
    final lVal = json['linkValue']?.toString() ??
        json['targetLink']?.toString() ??
        json['link']?.toString() ??
        json['url']?.toString();
    final catSlug = json['categorySlug']?.toString() ??
        (lType?.toLowerCase() == 'category' ? lVal : null);
    final rawOrder = json['displayOrder'] ?? json['order'] ?? json['priority'];

    return BannerModel(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      title: (json['title'] ?? json['bannerTitle'] ?? 'Banner').toString(),
      subtitle: (json['subtitle'] ?? json['description'])?.toString(),
      imageUrl: (json['imageUrl'] ??
              json['imageUrlMedium'] ??
              json['image'] ??
              json['bannerImage'] ??
              '')
          .toString(),
      imageUrlMedium: json['imageUrlMedium']?.toString(),
      type: bType,
      placementType: rawUpper.isEmpty ? 'HOME' : rawUpper,
      linkType: lType,
      linkValue: lVal,
      externalUrl: json['externalUrl']?.toString(),
      targetLink: lVal,
      categorySlug: catSlug,
      priority: rawOrder is int
          ? rawOrder
          : (int.tryParse(rawOrder?.toString() ?? '') ?? 0),
      isActive: json['isActive'] ?? json['active'] ?? true,
      validUntil: json['validUntil'] != null
          ? DateTime.tryParse(json['validUntil'])
          : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'title': title,
        'imageUrl': imageUrl,
        if (imageUrlMedium != null && imageUrlMedium!.isNotEmpty)
          'imageUrlMedium': imageUrlMedium,
        'type': resolvedPlacement,
        'linkType': (linkType == null || linkType!.trim().isEmpty)
            ? 'NONE'
            : linkType!.trim().toUpperCase(),
        'linkValue': linkValue ?? '',
        'externalUrl': externalUrl ?? '',
        'displayOrder': priority,
        'isActive': isActive,
      };

  BannerModel copyWith({
    String? id,
    String? title,
    String? subtitle,
    String? imageUrl,
    String? imageUrlMedium,
    BannerType? type,
    String? placementType,
    String? linkType,
    String? linkValue,
    String? externalUrl,
    String? targetLink,
    String? categorySlug,
    int? priority,
    bool? isActive,
    DateTime? validUntil,
  }) {
    return BannerModel(
      id: id ?? this.id,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      imageUrl: imageUrl ?? this.imageUrl,
      imageUrlMedium: imageUrlMedium ?? this.imageUrlMedium,
      type: type ?? this.type,
      placementType: placementType ??
          (type != null ? type.name.toUpperCase() : this.placementType),
      linkType: linkType ?? this.linkType,
      linkValue: linkValue ?? this.linkValue,
      externalUrl: externalUrl ?? this.externalUrl,
      targetLink: targetLink ?? this.targetLink,
      categorySlug: categorySlug ?? this.categorySlug,
      priority: priority ?? this.priority,
      isActive: isActive ?? this.isActive,
      validUntil: validUntil ?? this.validUntil,
    );
  }
}

class BannerImageUpload {
  final String imageUrl;
  final String imageUrlMedium;

  const BannerImageUpload(this.imageUrl, this.imageUrlMedium);
}
