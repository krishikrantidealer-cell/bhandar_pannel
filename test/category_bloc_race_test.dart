import 'dart:async';

import 'package:bhandar_pannel/core/network/api_client.dart';
import 'package:bhandar_pannel/data/repositories/bhandar_repository.dart';
import 'package:bhandar_pannel/logic/categories/category_bloc.dart';
import 'package:bhandar_pannel/logic/categories/category_event.dart';
import 'package:bhandar_pannel/models/category_model.dart';
import 'package:bhandar_pannel/services/bhandar_api_service.dart';
import 'package:flutter_test/flutter_test.dart';

class _Repository extends BhandarRepository {
  _Repository()
      : super(
            apiService: BhandarApiService(
                apiClient: ApiClient(baseUrl: 'http://localhost')));

  final oldRequest = Completer<List<CategoryModel>>();
  final started = Completer<void>();
  final oldRow = CategoryModel.fromJson({'_id': 'one', 'name': 'Old category'});
  bool removed = false;

  @override
  Future<List<CategoryModel>> getCategories() async {
    if (removed) return [];
    started.complete();
    return oldRequest.future;
  }

  @override
  Future<void> deleteCategory(String id) async {
    expect(id, 'one');
    removed = true;
  }
}

void main() {
  test('a slow category refresh cannot bring back a deleted row', () async {
    final repository = _Repository();
    final bloc = CategoryBloc(repository: repository);
    addTearDown(() async {
      if (!repository.oldRequest.isCompleted) {
        repository.oldRequest.complete([]);
      }
      await bloc.close();
    });
    await repository.started.future;
    final refreshed = bloc.stream
        .firstWhere((state) => !state.isLoading && repository.removed);
    bloc.add(const DeleteCategoryEvent('one'));
    expect((await refreshed).categories, isEmpty);
    repository.oldRequest.complete([repository.oldRow]);
    await Future<void>.delayed(Duration.zero);
    expect(bloc.state.categories, isEmpty);
  });
}
