import '../models/service_category_model.dart';
import '../models/service_model.dart';
import '../models/service_field_model.dart';
import 'api_client.dart';

class ServiceApi {
  final ApiClient _api = ApiClient();

  Future<List<ServiceCategory>> getActiveCategories() async {
    try {
      final res = await _api.get('categories', auth: false);
      final list = (res['categories'] as List?) ?? [];
      return list
          .map((json) => ServiceCategory.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw Exception('خطا در دریافت دسته‌بندی‌ها: $e');
    }
  }

  Future<List<Service>> getServicesByCategory(String categoryId) async {
    try {
      final res = await _api.get(
        'services',
        query: {'category_id': categoryId},
        auth: false,
      );
      final list = (res['services'] as List?) ?? [];
      return list
          .map((json) => Service.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw Exception('خطا در دریافت خدمات: $e');
    }
  }

  Future<Service> getServiceWithFields(String serviceId) async {
    try {
      final res = await _api.get('services/$serviceId', auth: false);
      final rawService = res['service'] as Map<String, dynamic>;
      final service = Service.fromJson(rawService);
      final rawFields = (rawService['fields'] as List?) ?? [];
      final fields = rawFields
          .map((json) => ServiceField.fromJson(json as Map<String, dynamic>))
          .toList();
      return service.copyWith(fields: fields);
    } catch (e) {
      throw Exception('خطا در دریافت جزئیات خدمت: $e');
    }
  }

  Future<List<Service>> searchServices(String query) async {
    try {
      final res = await _api.get('services', query: {'q': query}, auth: false);
      final list = (res['services'] as List?) ?? [];
      return list
          .map((json) => Service.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw Exception('خطا در جستجو: $e');
    }
  }

  Future<List<Service>> getAllActiveServices() async {
    try {
      final res = await _api.get('services', auth: false);
      final list = (res['services'] as List?) ?? [];
      return list
          .map((json) => Service.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw Exception('خطا در دریافت خدمات: $e');
    }
  }

  Future<List<Map<String, dynamic>>> getCategoriesWithServices() async {
    try {
      final categories = await getActiveCategories();
      final List<Map<String, dynamic>> result = [];
      for (final category in categories) {
        final services = await getServicesByCategory(category.id);
        result.add({'category': category, 'services': services});
      }
      return result;
    } catch (e) {
      throw Exception('خطا در دریافت دسته‌بندی‌ها و خدمات: $e');
    }
  }
}
