import 'api_client.dart';

class ChatService {
  final ApiClient _api = ApiClient();

  Future<void> sendSupportMessage(
    String message, {
    List<String>? attachments,
  }) async {
    try {
      await _api.post(
        'support/messages',
        body: {'message': message, 'attachments': attachments ?? []},
      );
    } catch (e) {
      throw Exception('خطا در ارسال پیام پشتیبانی: $e');
    }
  }

  Future<List<Map<String, dynamic>>> getSupportMessages() async {
    try {
      final res = await _api.get('support/messages');
      return ((res['messages'] as List?) ?? []).cast<Map<String, dynamic>>();
    } catch (e) {
      throw Exception('خطا در دریافت پیام‌های پشتیبانی: $e');
    }
  }

  Future<void> sendTicketMessage(
    String ticketId,
    String message, {
    List<String>? attachments,
  }) async {
    try {
      await _api.post(
        'tickets/$ticketId/messages',
        body: {
          'message': message,
          'type': 'text',
          'attachments': attachments ?? [],
        },
      );
    } catch (e) {
      throw Exception('خطا در ارسال پیام تیکت: $e');
    }
  }

  Future<List<Map<String, dynamic>>> getTicketMessages(String ticketId) async {
    try {
      final res = await _api.get('tickets/$ticketId/messages');
      return ((res['messages'] as List?) ?? []).cast<Map<String, dynamic>>();
    } catch (e) {
      throw Exception('خطا در دریافت پیام‌های تیکت: $e');
    }
  }

  Future<void> markSupportMessagesAsRead() async {
    try {
      await _api.post('support/messages/read');
    } catch (e) {
      throw Exception('خطا در به‌روزرسانی وضعیت پیام‌ها: $e');
    }
  }

  Future<int> getUnreadSupportMessagesCount() async {
    try {
      final res = await _api.get('support/unread-count');
      return (res['count'] as num?)?.toInt() ?? 0;
    } catch (_) {
      return 0;
    }
  }

  Future<void> submitFeedback({
    required String type,
    required String subject,
    required String message,
  }) async {
    await _api.post(
      'feedback',
      body: {'type': type, 'subject': subject, 'message': message},
    );
  }
}
