import 'dart:typed_data';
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
    String type = 'text',
    String? mediaUrl,
    List<String>? attachments,
    bool isAdmin = false,
  }) async {
    final path = isAdmin
        ? 'admin/tickets/$ticketId/messages'
        : 'tickets/$ticketId/messages';
    try {
      await _api.post(
        path,
        body: {
          'message': message,
          'type': type,
          if (mediaUrl != null && mediaUrl.isNotEmpty) 'media_url': mediaUrl,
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

  Future<String> uploadChatAttachment({
    required Uint8List bytes,
    required String fileName,
    required String contentType,
    required String folder,
  }) {
    return _api.presignAndUpload(
      bytes: bytes,
      fileName: fileName,
      contentType: contentType,
      folder: folder,
    );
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

  Future<List<Map<String, dynamic>>> getAdminSupportConversations() async {
    try {
      final res = await _api.get('admin/support/conversations');
      return ((res['conversations'] as List?) ?? [])
          .cast<Map<String, dynamic>>();
    } catch (e) {
      throw Exception('خطا در دریافت لیست گفتگوهای پشتیبانی: $e');
    }
  }

  Future<List<Map<String, dynamic>>> getAdminSupportMessages(
    String userId,
  ) async {
    try {
      final res = await _api.get('admin/support/conversations/$userId/messages');
      return ((res['messages'] as List?) ?? []).cast<Map<String, dynamic>>();
    } catch (e) {
      throw Exception('خطا در دریافت پیام‌های کاربر: $e');
    }
  }

  Future<void> replyAdminSupport(
    String userId,
    String message, {
    List<String>? attachments,
  }) async {
    try {
      await _api.post(
        'admin/support/conversations/$userId/reply',
        body: {'message': message, 'attachments': attachments ?? []},
      );
    } catch (e) {
      throw Exception('خطا در ارسال پاسخ پشتیبانی: $e');
    }
  }

  Future<void> markAdminSupportRead(String userId) async {
    try {
      await _api.post('admin/support/conversations/$userId/read');
    } catch (_) {}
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
