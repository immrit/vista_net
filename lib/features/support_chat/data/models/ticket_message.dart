class TicketMessage {
  final String id;
  final String ticketId;
  final String senderId;
  final String content;
  final String type; // 'text', 'image', 'voice', 'file'
  final DateTime createdAt;
  final bool isAdmin;
  final String? mediaUrl;
  final Map<String, dynamic>? metadata;

  TicketMessage({
    required this.id,
    required this.ticketId,
    required this.senderId,
    required this.content,
    required this.type,
    required this.createdAt,
    required this.isAdmin,
    this.mediaUrl,
    this.metadata,
  });

  factory TicketMessage.fromJson(Map<String, dynamic> json) {
    final bool isAdmin = json.containsKey('is_admin')
        ? (json['is_admin'] ?? false)
        : !(json['is_from_user'] ?? true);
    return TicketMessage(
      id: (json['id'] ?? '').toString(),
      ticketId: (json['ticket_id'] ?? '').toString(),
      senderId: (json['sender_id'] ?? '').toString(),
      content: (json['content'] ?? json['message'] ?? '').toString(),
      type: (json['type'] ?? 'text').toString(),
      createdAt:
          DateTime.tryParse((json['created_at'] ?? '').toString()) ??
          DateTime.now(),
      isAdmin: isAdmin,
      mediaUrl: json['media_url']?.toString(),
      metadata: json['metadata'] is Map<String, dynamic>
          ? json['metadata'] as Map<String, dynamic>
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'ticket_id': ticketId,
      'sender_id': senderId,
      'content': content,
      'type': type,
      'created_at': createdAt.toIso8601String(),
      'is_admin': isAdmin,
      'media_url': mediaUrl,
      'metadata': metadata,
    };
  }
}
