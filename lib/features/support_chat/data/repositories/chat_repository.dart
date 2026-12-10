import 'dart:io';
import 'package:mime/mime.dart';
import '../../../../services/api_client.dart';
import '../models/ticket_message.dart';

class ChatRepository {
  final ApiClient _api = ApiClient();

  Stream<List<TicketMessage>> getMessages(String ticketId) async* {
    while (true) {
      try {
        final res = await _api.get('tickets/$ticketId/messages');
        final list = (res['messages'] as List?) ?? [];
        yield list
            .map((json) => TicketMessage.fromJson(json as Map<String, dynamic>))
            .toList();
      } catch (_) {}
      await Future.delayed(const Duration(seconds: 4));
    }
  }

  Future<void> sendMessage({
    required String ticketId,
    required String message,
    required String senderId,
    bool isAdmin = false,
  }) async {
    final path = isAdmin ? 'admin/tickets/$ticketId/messages' : 'tickets/$ticketId/messages';
    await _api.post(
      path,
      body: {'message': message, 'type': 'text'},
    );
  }

  Future<void> sendFileMessage({
    required String ticketId,
    required String senderId,
    required File file,
    required String messageType,
    String? caption,
  }) async {
    final bytes = await file.readAsBytes();
    final name = file.uri.pathSegments.last;
    final contentType = lookupMimeType(name) ?? 'application/octet-stream';
    final publicUrl = await _api.presignAndUpload(
      bytes: bytes,
      fileName: name,
      contentType: contentType,
      folder: 'chat_attachments/$ticketId',
    );

    await _api.post(
      'tickets/$ticketId/messages',
      body: {
        'message': caption ?? '',
        'type': messageType,
        'media_url': publicUrl,
      },
    );
  }
}
