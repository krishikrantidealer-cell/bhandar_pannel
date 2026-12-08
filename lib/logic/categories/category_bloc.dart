import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/repositories/bhandar_repository.dart';
import 'category_event.dart';
import 'category_state.dart';

class CategoryBloc extends Bloc<CategoryEvent, CategoryState> {
  final BhandarRepository repository;
  int _loadGeneration = 0;

  CategoryBloc({required this.repository}) : super(const CategoryState()) {
    on<LoadCategories>(_onLoadCategories);
    on<AddCategoryEvent>(_onAddCategory);
    on<UpdateCategoryEvent>(_onUpdateCategory);
    on<DeleteCategoryEvent>(_onDeleteCategory);

    add(const LoadCategories());
  }

  Future<void> _onLoadCategories(
    LoadCategories event,
    Emitter<CategoryState> emit,
  ) =>
      _refresh(emit);

  Future<void> _refresh(Emitter<CategoryState> emit) async {
    if (emit.isDone) return;
    final generation = ++_loadGeneration;
    if (state.categories.isEmpty) {
      emit(state.copyWith(status: CategoryStatus.loading, clearError: true));
    }
    try {
      final rows = await repository.getCategories();
      if (emit.isDone || generation != _loadGeneration) return;
      emit(state.copyWith(
          status: CategoryStatus.success,
          categories: List.unmodifiable(rows),
          clearError: true));
    } catch (error) {
      if (emit.isDone || generation != _loadGeneration) return;
      _emitFailure(emit, error);
    }
  }

  void _emitFailure(Emitter<CategoryState> emit, Object error) {
    if (emit.isDone) return;
    emit(state.copyWith(
        status: CategoryStatus.failure, errorMessage: error.toString()));
  }

  Future<void> _onAddCategory(
    AddCategoryEvent event,
    Emitter<CategoryState> emit,
  ) async {
    try {
      await repository.addCategory(event.category.toJson());
      await _refresh(emit);
    } catch (error) {
      _emitFailure(emit, error);
    }
  }

  Future<void> _onUpdateCategory(
    UpdateCategoryEvent event,
    Emitter<CategoryState> emit,
  ) async {
    try {
      await repository.updateCategory(
          event.category.id, event.category.toJson());
      await _refresh(emit);
    } catch (error) {
      _emitFailure(emit, error);
    }
  }

  Future<void> _onDeleteCategory(
    DeleteCategoryEvent event,
    Emitter<CategoryState> emit,
  ) async {
    try {
      await repository.deleteCategory(event.categoryId);
      await _refresh(emit);
    } catch (error) {
      _emitFailure(emit, error);
    }
  }
}
