import 'package:bhandar_pannel/models/product_model.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/repositories/bhandar_repository.dart';
import 'product_event.dart';
import 'product_state.dart';

class ProductBloc extends Bloc<ProductEvent, ProductState> {
  final BhandarRepository repository;
  int _requestId = 0;

  ProductBloc({required this.repository}) : super(const ProductState()) {
    on<LoadProducts>(_onLoadProducts);
    on<LoadProductsPage>(_onLoadProductsPage);
    on<SearchProducts>(_onSearchProducts);
    on<FilterProductsByCategory>(_onFilterProductsByCategory);
    on<FilterProductsBySubCategory>(_onFilterProductsBySubCategory);
    on<AddProductEvent>(_onAddProduct);
    on<UpdateProductEvent>(_onUpdateProduct);
    on<DeleteProductEvent>(_onDeleteProduct);
    on<RestoreProductEvent>(_onRestoreProduct);

    add(const LoadProducts());
  }

  Future<void> _fetchPage(
      ProductState nextState, Emitter<ProductState> emit) async {
    final requestId = ++_requestId;
    emit(nextState.copyWith(status: ProductStatus.loading, clearError: true));
    try {
      Future<({int limit, int page, int pages, List<ProductModel> products, int total})> loadPage(int page) => repository.getAdminProductsPage(
            page: page,
            limit: nextState.limit,
            categoryId: nextState.selectedCategoryId,
            collectionId: nextState.selectedCollectionId,
            status: nextState.statusFilter,
            availability: nextState.availabilityFilter.isEmpty
                ? null
                : nextState.availabilityFilter,
            featured: nextState.featuredFilter,
            includeDeleted: nextState.includeDeleted,
            search: nextState.searchQuery,
            sort: nextState.sort,
          );
      var result = await loadPage(nextState.page);
      if (requestId != _requestId || emit.isDone) return;
      final lastPage = result.pages < 1 ? 1 : result.pages;
      if (nextState.page > lastPage) {
        result = await loadPage(lastPage);
        if (requestId != _requestId || emit.isDone) return;
      }
      emit(nextState.copyWith(
        status: ProductStatus.success,
        allProducts: result.products,
        page: result.page,
        limit: result.limit,
        total: result.total,
        pages: result.pages,
        clearError: true,
      ));
    } catch (e) {
      if (requestId != _requestId || emit.isDone) return;
      emit(nextState.copyWith(
        status: ProductStatus.failure,
        errorMessage: e.toString(),
      ));
    }
  }

  Future<void> _onLoadProducts(
      LoadProducts event, Emitter<ProductState> emit) async {
    await _fetchPage(state, emit);
  }

  Future<void> _onLoadProductsPage(
      LoadProductsPage event, Emitter<ProductState> emit) async {
    final nextState = state.copyWith(
      page: event.page ?? 1,
      limit: event.limit ?? state.limit,
      searchQuery: event.search ?? state.searchQuery,
      selectedCategoryId: event.categoryId,
      clearCategoryId: event.clearCategoryId,
      selectedCategory: event.categoryName,
      clearCategory: event.clearCategoryName,
      selectedCollectionId: event.collectionId,
      clearCollectionId: event.clearCollectionId,
      statusFilter: event.statusFilter ?? state.statusFilter,
      availabilityFilter: event.availabilityFilter,
      clearAvailabilityFilter: event.clearAvailabilityFilter,
      featuredFilter: event.featuredFilter,
      clearFeaturedFilter: event.clearFeaturedFilter,
      includeDeleted: event.includeDeleted ?? state.includeDeleted,
      sort: event.sort ?? state.sort,
      clearSubCategory: event.clearCategoryId || event.clearCategoryName,
    );
    await _fetchPage(nextState, emit);
  }

  Future<void> _onSearchProducts(
      SearchProducts event, Emitter<ProductState> emit) async {
    await _fetchPage(
      state.copyWith(searchQuery: event.query, page: 1),
      emit,
    );
  }

  Future<void> _onFilterProductsByCategory(
      FilterProductsByCategory event, Emitter<ProductState> emit) async {
    if (event.category == null || event.category!.isEmpty) {
      await _fetchPage(
        state.copyWith(
            clearCategory: true,
            clearCategoryId: true,
            clearSubCategory: true,
            page: 1),
        emit,
      );
    } else {
      await _fetchPage(
        state.copyWith(
            selectedCategory: event.category, clearSubCategory: true, page: 1),
        emit,
      );
    }
  }

  void _onFilterProductsBySubCategory(
      FilterProductsBySubCategory event, Emitter<ProductState> emit) {
    if (event.subCategory == null || event.subCategory!.isEmpty) {
      emit(state.copyWith(clearSubCategory: true));
    } else {
      emit(state.copyWith(selectedSubCategory: event.subCategory));
    }
  }

  Future<void> _onAddProduct(
      AddProductEvent event, Emitter<ProductState> emit) async {
    try {
      await repository.addProduct(event.product.toJson());
      if (!emit.isDone) await _fetchPage(state, emit);
    } catch (error) {
      emit(state.copyWith(
          status: ProductStatus.failure, errorMessage: error.toString()));
    }
  }

  Future<void> _onUpdateProduct(
      UpdateProductEvent event, Emitter<ProductState> emit) async {
    try {
      await repository.updateProduct(event.product.id, event.product.toJson());
      if (!emit.isDone) await _fetchPage(state, emit);
    } catch (error) {
      emit(state.copyWith(
          status: ProductStatus.failure, errorMessage: error.toString()));
    }
  }

  Future<void> _onDeleteProduct(
      DeleteProductEvent event, Emitter<ProductState> emit) async {
    try {
      await repository.deleteProduct(event.productId);
      await _fetchPage(state, emit);
    } catch (error) {
      emit(state.copyWith(
          status: ProductStatus.failure, errorMessage: error.toString()));
    }
  }

  Future<void> _onRestoreProduct(
      RestoreProductEvent event, Emitter<ProductState> emit) async {
    try {
      await repository.restoreProduct(event.productId);
      await _fetchPage(state, emit);
    } catch (error) {
      emit(state.copyWith(
          status: ProductStatus.failure, errorMessage: error.toString()));
    }
  }
}
