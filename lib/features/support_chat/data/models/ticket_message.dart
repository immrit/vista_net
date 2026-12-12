class TicketMessage {
  final String id;
  final String ticketId;
  final String senderId;
  final String content;
  final String type; // 'text', 'image', 'voice', 'file'
  final DateTime createdAt;
  final bool isFromUser;
  final String? mediaUrl;
  final List<String> attachments;
  final Map<String, dynamic>? metadata;

  const TicketMessage({
    required this.id,
    required this.ticketId,
    required this.senderId,
    required this.content,
    required this.type,
    required this.createdAt,
    required this.isFromUser,
    this.mediaUrl,
    this.attachments = const [],
    this.metadata,
  });

  bool get isAdmin => !isFromUser;

  /// All unique non-empty media and attachment URLs attached to this message.
  List<String> get allAttachmentUrls {
    final urls = <String>[];
    if (mediaUrl != null && mediaUrl!.trim().isNotEmpty) {
      urls.add(mediaUrl!.trim());
    }
    for (final item in attachments) {
      final trimmed = item.trim();
      if (trimmed.isNotEmpty && !urls.contains(trimmed)) {
        urls.add(trimmed);
      }
    }
    return urls;
  }

  factory TicketMessage.fromJson(Map<String, dynamic> json) {
    final bool isFromUser = json.containsKey('is_from_user')
        ? (json['is_from_user'] == true)
        : !(json['is_admin'] == true);

    final rawAttachments = json['attachments'];
    final parsedAttachments = <String>[];
    if (rawAttachments is List) {
      for (final item in rawAttachments) {
        if (item is String && item.trim().isNotEmpty) {
          parsedAttachments.add(item.trim());
        } else if (item is Map && item['url'] != null) {
          final url = item['url'].toString().trim();
          if (url.isNotEmpty) parsedAttachments.add(url);
        }
      }
    }

    return TicketMessage(
      id: (json['id'] ?? '').toString(),
      ticketId: (json['ticket_id'] ?? '').toString(),
      senderId: (json['sender_id'] ?? json['user_id'] ?? '').toString(),
      content: (json['message'] ?? json['content'] ?? '').toString(),
      type: (json['type'] ?? 'text').toString(),
      createdAt:
          DateTime.tryParse((json['created_at'] ?? '').toString()) ??
          DateTime.now(),
      isFromUser: isFromUser,
      mediaUrl: json['media_url']?.toString(),
      attachments: parsedAttachments,
      metadata: json['metadata'] is Map<String, dynamic>
          ? json['metadata'] as Map<String, dynamic>
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'ticket_id': ticketId,
      'sender_id': senderId,
      'message': content,
      'type': type,
      'created_at': createdAt.toIso8601String(),
      'is_from_user': isFromUser,
      'media_url': mediaUrl,
      'attachments': attachments,
      'metadata': metadata,
    };
  }
}
