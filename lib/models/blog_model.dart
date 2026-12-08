class BlogModel {
  final Map<String, dynamic> json;
  const BlogModel(this.json);

  factory BlogModel.fromJson(Map<String, dynamic> value) =>
      BlogModel(Map<String, dynamic>.unmodifiable(value));

  String get id => (json['_id'] ?? json['id'] ?? '').toString();
  int get version => (json['__v'] is int) ? json['__v'] as int : 0;
  String get title => (json['title'] ?? '').toString();
  String get slug => (json['slug'] ?? '').toString();
  String get summary => (json['summary'] ?? '').toString();
  String get category => (json['category'] ?? '').toString();
  String get status => (json['status'] ?? 'DRAFT').toString();
  bool get isFeatured => json['isFeatured'] == true;
  String get imageUrl => json['featuredImage'] is Map
      ? (json['featuredImage']['url'] ?? '').toString()
      : '';
  String get imageAlt => json['featuredImage'] is Map
      ? (json['featuredImage']['altText'] ?? '').toString()
      : '';
  DateTime? get publishedAt =>
      DateTime.tryParse((json['publishedAt'] ?? '').toString());

  String get effectiveStatus {
    if (status == 'PUBLISHED' &&
        publishedAt != null &&
        publishedAt!.isAfter(DateTime.now())) {
      return 'SCHEDULED';
    }
    return status;
  }
}
