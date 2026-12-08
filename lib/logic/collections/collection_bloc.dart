import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/repositories/bhandar_repository.dart';
import 'collection_event.dart';
import 'collection_state.dart';

class CollectionBloc extends Bloc<CollectionEvent, CollectionState> {
  final BhandarRepository repository;
  int _loadGeneration = 0;

  CollectionBloc({required this.repository}) : super(const CollectionState()) {
    on<LoadCollections>(_onLoadCollections);
    on<AddCollectionEvent>(_onAddCollection);
    on<UpdateCollectionEvent>(_onUpdateCollection);
    on<DeleteCollectionEvent>(_onDeleteCollection);

    add(const LoadCollections());
  }

  Future<void> _onLoadCollections(
    LoadCollections event,
    Emitter<CollectionState> emit,
  ) =>
      _refresh(emit);

  Future<void> _refresh(Emitter<CollectionState> emit) async {
    if (emit.isDone) return;
    final generation = ++_loadGeneration;
    if (state.collections.isEmpty) {
      emit(state.copyWith(status: CollectionStatus.loading, clearError: true));
    }
    try {
      final rows = await repository.getCollections();
      if (emit.isDone || generation != _loadGeneration) return;
      emit(state.copyWith(
          status: CollectionStatus.success,
          collections: List.unmodifiable(rows),
          clearError: true));
    } catch (error) {
      if (emit.isDone || generation != _loadGeneration) return;
      _emitFailure(emit, error);
    }
  }

  void _emitFailure(Emitter<CollectionState> emit, Object error) {
    if (emit.isDone) return;
    emit(state.copyWith(
        status: CollectionStatus.failure, errorMessage: error.toString()));
  }

  Future<void> _onAddCollection(
    AddCollectionEvent event,
    Emitter<CollectionState> emit,
  ) async {
    try {
      await repository.addCollection(event.collection.toJson());
      await _refresh(emit);
    } catch (error) {
      _emitFailure(emit, error);
    }
  }

  Future<void> _onUpdateCollection(
    UpdateCollectionEvent event,
    Emitter<CollectionState> emit,
  ) async {
    try {
      await repository.updateCollection(
          event.collection.id, event.collection.toJson());
      await _refresh(emit);
    } catch (error) {
      _emitFailure(emit, error);
    }
  }

  Future<void> _onDeleteCollection(
    DeleteCollectionEvent event,
    Emitter<CollectionState> emit,
  ) async {
    try {
      await repository.deleteCollection(event.collectionId);
      await _refresh(emit);
    } catch (error) {
      _emitFailure(emit, error);
    }
  }
}
