import 'package:flutter_bloc/flutter_bloc.dart';
import '../../data/repositories/bhandar_repository.dart';
import '../../models/banner_model.dart';
import 'banner_event.dart';
import 'banner_state.dart';

class BannerBloc extends Bloc<BannerEvent, BannerState> {
  final BhandarRepository repository;
  int _loadGeneration = 0;
  final Set<String> _pendingToggles = {};

  BannerBloc({required this.repository}) : super(const BannerState()) {
    on<LoadBanners>(_onLoadBanners);
    on<ToggleBannerStatusEvent>(_onToggleBannerStatus);
    on<AddBannerEvent>(_onAddBanner);
    on<UpdateBannerEvent>(_onUpdateBanner);
    on<DeleteBannerEvent>(_onDeleteBanner);

    add(const LoadBanners());
  }

  Future<void> _onLoadBanners(LoadBanners event, Emitter<BannerState> emit) =>
      _refresh(emit);

  Future<void> _refresh(Emitter<BannerState> emit,
      {bool afterWrite = false}) async {
    if (emit.isDone) return;
    final generation = ++_loadGeneration;
    if (state.banners.isEmpty && !afterWrite) {
      emit(state.copyWith(status: BannerStateStatus.loading, clearError: true));
    }
    try {
      final banners = await repository.getBanners();
      if (emit.isDone || generation != _loadGeneration) return;
      emit(state.copyWith(
          status: BannerStateStatus.success,
          banners: List.unmodifiable(banners),
          clearError: true));
    } catch (error) {
      if (emit.isDone || generation != _loadGeneration) return;
      _fail(
          emit,
          afterWrite
              ? 'Banner change saved. The list could not refresh. Reload to check the latest banners.'
              : error.toString());
    }
  }

  void _fail(Emitter<BannerState> emit, String message) {
    if (!emit.isDone) {
      emit(state.copyWith(
          status: BannerStateStatus.failure, errorMessage: message));
    }
  }

  Future<void> _save(
      Emitter<BannerState> emit, Future<BannerModel> Function() action) async {
    try {
      final saved = await action();
      if (emit.isDone) return;
      final rows = state.banners;
      final exists = rows.any((banner) => banner.id == saved.id);
      emit(state.copyWith(
          status: BannerStateStatus.success,
          banners: List.unmodifiable(exists
              ? rows.map((banner) => banner.id == saved.id ? saved : banner)
              : [saved, ...rows]),
          clearError: true));
      await _refresh(emit, afterWrite: true);
    } catch (error) {
      _fail(emit, error.toString());
    }
  }

  Future<void> _onToggleBannerStatus(
      ToggleBannerStatusEvent event, Emitter<BannerState> emit) async {
    final banner =
        state.banners.where((row) => row.id == event.bannerId).firstOrNull;
    if (banner == null || !_pendingToggles.add(event.bannerId)) return;
    try {
      await _save(
          emit,
          () => repository
              .updateBanner(banner.id, {'isActive': !banner.isActive}));
    } finally {
      _pendingToggles.remove(event.bannerId);
    }
  }

  Future<void> _onAddBanner(AddBannerEvent event, Emitter<BannerState> emit) =>
      _save(emit, () => repository.addBanner(event.data));

  Future<void> _onUpdateBanner(
          UpdateBannerEvent event, Emitter<BannerState> emit) =>
      _save(emit, () => repository.updateBanner(event.id, event.data));

  Future<void> _onDeleteBanner(
      DeleteBannerEvent event, Emitter<BannerState> emit) async {
    try {
      await repository.deleteBanner(event.bannerId);
      if (emit.isDone) return;
      emit(state.copyWith(
          status: BannerStateStatus.success,
          banners: List.unmodifiable(
              state.banners.where((banner) => banner.id != event.bannerId)),
          clearError: true));
      await _refresh(emit, afterWrite: true);
    } catch (error) {
      _fail(emit, error.toString());
    }
  }
}
