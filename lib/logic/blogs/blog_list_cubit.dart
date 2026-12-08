import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/repositories/bhandar_repository.dart';
import '../../models/blog_model.dart';

class BlogListState {
  final String? status;
  final List<BlogModel> blogs;
  final int page, pages, total;
  final bool loading;
  final String? error;

  const BlogListState({
    this.status,
    this.blogs = const [],
    this.page = 1,
    this.pages = 0,
    this.total = 0,
    this.loading = true,
    this.error,
  });
}

class BlogListCubit extends Cubit<BlogListState> {
  BlogListCubit(this._repository) : super(const BlogListState());

  final BhandarRepository _repository;
  int _generation = 0;
  String? _status;

  Future<void> filter(String? status, {required String search}) {
    _status = status;
    return load(search: search);
  }

  Future<void> load({int page = 1, String search = ''}) async {
    if (isClosed) return;
    final generation = ++_generation;
    final status = _status;
    final previous = state;
    emit(BlogListState(
        status: status,
        blogs: previous.blogs,
        page: page,
        pages: previous.pages,
        total: previous.total));
    try {
      var result = await _repository.getAdminBlogs(
          page: page, search: search, status: status);
      if (isClosed || generation != _generation) return;
      final lastPage = result.pages < 1 ? 1 : result.pages;
      if (page > lastPage) {
        page = lastPage;
        result = await _repository.getAdminBlogs(
            page: page, search: search, status: status);
        if (isClosed || generation != _generation) return;
      }
      emit(BlogListState(
          status: status,
          blogs: List.unmodifiable(result.blogs),
          page: page,
          pages: result.pages,
          total: result.total,
          loading: false));
    } catch (error) {
      if (isClosed || generation != _generation) return;
      emit(BlogListState(
          status: status,
          blogs: previous.blogs,
          page: page,
          pages: previous.pages,
          total: previous.total,
          loading: false,
          error: error.toString()));
    }
  }
}
