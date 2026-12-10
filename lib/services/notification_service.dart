import '../models/notification_model.dart';
import 'api_client.dart';

class NotificationService {
  final ApiClient _api = ApiClient();

  Future<List<NotificationModel>> getAllNotifications() async {
    try {
      final res = await _api.get('admin/notifications');
      final list = (res['notifications'] as List?) ?? [];
      return list
          .map((json) => NotificationModel.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw Exception('خطا در دریافت اطلاع‌رسانی‌ها: $e');
    }
  }

  Future<List<NotificationModel>> getActiveNotificationsForUsers() async {
    try {
      final res = await _api.get('notifications');
      final list = (res['notifications'] as List?) ?? [];
      return list
          .map((json) => NotificationModel.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      throw Exception('خطا در دریافت اطلاع‌رسانی‌های فعال: $e');
    }
  }

  Future<void> deleteNotification(String id) async {
    await _api.delete('admin/notifications/$id');
  }
}
