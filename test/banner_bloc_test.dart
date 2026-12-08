import 'package:bhandar_pannel/core/network/api_client.dart';
import 'package:bhandar_pannel/data/repositories/bhandar_repository.dart';
import 'package:bhandar_pannel/logic/banners/banner_bloc.dart';
import 'package:bhandar_pannel/logic/banners/banner_event.dart';
import 'package:bhandar_pannel/logic/banners/banner_state.dart';
import 'package:bhandar_pannel/models/banner_model.dart';
import 'package:bhandar_pannel/services/bhandar_api_service.dart';
import 'package:flutter_test/flutter_test.dart';

class _BannerRepository extends BhandarRepository {
  _BannerRepository()
      : super(
            apiService: BhandarApiService(
                apiClient: ApiClient(baseUrl: 'http://localhost')));

  final banner = BannerModel.fromJson({
    '_id': 'banner-1',
    'title': 'Existing',
    'type': 'HOME',
    'isActive': true
  });
  bool saved = false;

  @override
  Future<List<BannerModel>> getBanners() async {
    if (saved) throw StateError('Refresh unavailable');
    return [banner];
  }

  @override
  Future<BannerModel> updateBanner(String id, Map<String, dynamic> data) async {
    expect(id, 'banner-1');
    expect(data, {'isActive': false});
    saved = true;
    return banner.copyWith(isActive: false);
  }
}

void main() {
  test('refresh failure does not undo a confirmed banner toggle', () async {
    final bloc = BannerBloc(repository: _BannerRepository());
    addTearDown(bloc.close);
    await bloc.stream.firstWhere((s) => s.status == BannerStateStatus.success);
    final failedRefresh =
        bloc.stream.firstWhere((s) => s.status == BannerStateStatus.failure);
    bloc.add(const ToggleBannerStatusEvent('banner-1'));
    final state = await failedRefresh;
    expect(state.banners.single.isActive, isFalse);
    expect(state.errorMessage, contains('Banner change saved'));
  });
}
