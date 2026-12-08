import 'package:equatable/equatable.dart';
import '../../models/product_model.dart';

abstract class ProductEvent extends Equatable {
  const ProductEvent();

  @override
  List<Object?> get props => [];
}

class LoadProducts extends ProductEvent {
  const LoadProducts();
}

class LoadProductsPage extends ProductEvent {
  final int? page;
  final int? limit;
  final String? search;
  final String? categoryId;
  final bool clearCategoryId;
  final String? categoryName;
  final bool clearCategoryName;
  final String? collectionId;
  final bool clearCollectionId;
  final String? statusFilter;
  final String? availabilityFilter;
  final bool clearAvailabilityFilter;
  final bool? featuredFilter;
  final bool clearFeaturedFilter;
  final bool? includeDeleted;
  final String? sort;

  const LoadProductsPage({
    this.page,
    this.limit,
    this.search,
    this.categoryId,
    this.clearCategoryId = false,
    this.categoryName,
    this.clearCategoryName = false,
    this.collectionId,
    this.clearCollectionId = false,
    this.statusFilter,
    this.availabilityFilter,
    this.clearAvailabilityFilter = false,
    this.featuredFilter,
    this.clearFeaturedFilter = false,
    this.includeDeleted,
    this.sort,
  });

  @override
  List<Object?> get props => [
        page,
        limit,
        search,
        categoryId,
        clearCategoryId,
        categoryName,
        clearCategoryName,
        collectionId,
        clearCollectionId,
        statusFilter,
        availabilityFilter,
        clearAvailabilityFilter,
        featuredFilter,
        clearFeaturedFilter,
        includeDeleted,
        sort,
      ];
}

class SearchProducts extends ProductEvent {
  final String query;
  const SearchProducts(this.query);

  @override
  List<Object?> get props => [query];
}

class FilterProductsByCategory extends ProductEvent {
  final String? category;
  const FilterProductsByCategory(this.category);

  @override
  List<Object?> get props => [category];
}

class FilterProductsBySubCategory extends ProductEvent {
  final String? subCategory;
  const FilterProductsBySubCategory(this.subCategory);

  @override
  List<Object?> get props => [subCategory];
}

class AddProductEvent extends ProductEvent {
  final ProductModel product;
  const AddProductEvent(this.product);

  @override
  List<Object?> get props => [product];
}

class UpdateProductEvent extends ProductEvent {
  final ProductModel product;
  const UpdateProductEvent(this.product);

  @override
  List<Object?> get props => [product];
}

class DeleteProductEvent extends ProductEvent {
  final String productId;
  const DeleteProductEvent(this.productId);

  @override
  List<Object?> get props => [productId];
}

class RestoreProductEvent extends ProductEvent {
  final String productId;
  const RestoreProductEvent(this.productId);

  @override
  List<Object?> get props => [productId];
}
