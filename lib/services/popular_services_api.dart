import '../models/service_model.dart';
import 'api_client.dart';

class PopularServicesApi {
  final ApiClient _api = ApiClient();

  Future<List<Service>> getPopularServices({int limit = 6}) async {
    try {
      final res = await _api.get('services/popular', auth: false);
      final list = (res['services'] as List?) ?? [];
      return list
          .take(limit)
          .map((item) => Service.fromJson(item as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return [];
    }
  }

  Future<void> addPopularService(String serviceId, {int sortOrder = 0}) async {
    await _api.post('admin/services/$serviceId/popular', body: {'popular': true});
  }

  Future<void> removePopularService(String serviceId) async {
    await _api.post('admin/services/$serviceId/popular', body: {'popular': false});
  }
}
