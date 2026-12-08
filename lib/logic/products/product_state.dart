import 'package:equatable/equatable.dart';
import '../../models/product_model.dart';
import '../../models/category_model.dart';

enum ProductStatus { initial, loading, success, failure }

class ProductState extends Equatable {
  final ProductStatus status;
  final List<ProductModel> allProducts;
  final String? selectedCategory;
  final String? selectedSubCategory;
  final String? selectedCategoryId;
  final String? selectedCollectionId;
  final String statusFilter;
  final String availabilityFilter;
  final bool? featuredFilter;
  final bool includeDeleted;
  final String sort;
  final String searchQuery;
  final int page;
  final int limit;
  final int total;
  final int pages;
  final String? errorMessage;

  const ProductState({
    this.status = ProductStatus.initial,
    this.allProducts = const [],
    this.selectedCategory,
    this.selectedSubCategory,
    this.selectedCategoryId,
    this.selectedCollectionId,
    this.statusFilter = 'ALL',
    this.availabilityFilter = '',
    this.featuredFilter,
    this.includeDeleted = false,
    this.sort = 'newest',
    this.searchQuery = '',
    this.page = 1,
    this.limit = 25,
    this.total = 0,
    this.pages = 1,
    this.errorMessage,
  });

  bool get isLoading => status == ProductStatus.loading;
  List<ProductModel> get products => allProducts;

  List<ProductModel> getFilteredProducts(List<CategoryModel> categories) {
    return allProducts.where((p) {
      final catName = p.resolveCategoryName(categories);

      final matchesCategory = selectedCategory == null ||
          selectedCategory!.isEmpty ||
          catName.toLowerCase() == selectedCategory!.toLowerCase() ||
          categories.any((category) =>
              category.name.trim().toLowerCase() ==
                  selectedCategory!.toLowerCase() &&
              category.subCategories.any((child) => child.id == p.categoryId)) ||
          p.category.toLowerCase() == selectedCategory!.toLowerCase() ||
          p.categoryIds.any((cid) {
            final c = categories
                .where((cat) => cat.id == cid || cat.slug == cid)
                .firstOrNull;
            return c != null &&
                c.name.toLowerCase() == selectedCategory!.toLowerCase();
          });

      final matchesSearch = searchQuery.isEmpty ||
          p.title.toLowerCase().contains(searchQuery.toLowerCase()) ||
          catName.toLowerCase().contains(searchQuery.toLowerCase()) ||
          p.brand.toLowerCase().contains(searchQuery.toLowerCase()) ||
          p.technicalName.toLowerCase().contains(searchQuery.toLowerCase()) ||
          (p.sku != null &&
              p.sku!.toLowerCase().contains(searchQuery.toLowerCase()));

      return matchesCategory && matchesSearch;
    }).toList();
  }

  List<ProductModel> get filteredProducts => getFilteredProducts(const []);

  ProductState copyWith({
    ProductStatus? status,
    List<ProductModel>? allProducts,
    String? selectedCategory,
    bool clearCategory = false,
    String? selectedSubCategory,
    bool clearSubCategory = false,
    String? selectedCategoryId,
    bool clearCategoryId = false,
    String? selectedCollectionId,
    bool clearCollectionId = false,
    String? statusFilter,
    String? availabilityFilter,
    bool clearAvailabilityFilter = false,
    bool? featuredFilter,
    bool clearFeaturedFilter = false,
    bool? includeDeleted,
    String? sort,
    String? searchQuery,
    int? page,
    int? limit,
    int? total,
    int? pages,
    String? errorMessage,
    bool clearError = false,
  }) {
    return ProductState(
      status: status ?? this.status,
      allProducts: allProducts ?? this.allProducts,
      selectedCategory:
          clearCategory ? null : (selectedCategory ?? this.selectedCategory),
      selectedSubCategory: clearSubCategory
          ? null
          : (selectedSubCategory ?? this.selectedSubCategory),
      selectedCategoryId: clearCategoryId
          ? null
          : (selectedCategoryId ?? this.selectedCategoryId),
      selectedCollectionId: clearCollectionId
          ? null
          : (selectedCollectionId ?? this.selectedCollectionId),
      statusFilter: statusFilter ?? this.statusFilter,
      availabilityFilter: clearAvailabilityFilter
          ? ''
          : (availabilityFilter ?? this.availabilityFilter),
      featuredFilter: clearFeaturedFilter
          ? null
          : (featuredFilter ?? this.featuredFilter),
      includeDeleted: includeDeleted ?? this.includeDeleted,
      sort: sort ?? this.sort,
      searchQuery: searchQuery ?? this.searchQuery,
      page: page ?? this.page,
      limit: limit ?? this.limit,
      total: total ?? this.total,
      pages: pages ?? this.pages,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [
        status,
        allProducts,
        selectedCategory,
        selectedSubCategory,
        selectedCategoryId,
        selectedCollectionId,
        statusFilter,
        availabilityFilter,
        featuredFilter,
        includeDeleted,
        sort,
        searchQuery,
        page,
        limit,
        total,
        pages,
        errorMessage,
      ];
}
