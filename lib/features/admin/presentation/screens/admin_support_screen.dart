import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../config/app_theme.dart';
import '../../../../services/chat_service.dart';
import '../../../../utils/persian_utils.dart';
import '../../../support_chat/data/models/ticket_message.dart';
import '../../../support_chat/presentation/widgets/chat_widgets.dart';

class AdminSupportScreen extends StatefulWidget {
  const AdminSupportScreen({super.key});

  @override
  State<AdminSupportScreen> createState() => _AdminSupportScreenState();
}

class _AdminSupportScreenState extends State<AdminSupportScreen> {
  final ChatService _chatService = ChatService();
  List<Map<String, dynamic>> _conversations = [];
  bool _loading = true;
  String? _error;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    _loadConversations();
    _pollTimer = Timer.periodic(const Duration(seconds: 6), (_) {
      _loadConversations(silent: true);
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadConversations({bool silent = false}) async {
    if (!silent && mounted) {
      setState(() {
        _loading = _conversations.isEmpty;
        _error = null;
      });
    }
    try {
      final list = await _chatService.getAdminSupportConversations();
      if (mounted) {
        setState(() {
          _conversations = list;
          _loading = false;
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _loading = false;
          if (!silent) _error = '$e';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('پشتیبانی آنلاین کاربران'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'بروزرسانی',
            onPressed: _loadConversations,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null && _conversations.isEmpty
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      _error!,
                      textAlign: TextAlign.center,
                      style: TextStyle(color: AppTheme.textPrimary(context)),
                    ),
                    const SizedBox(height: 12),
                    ElevatedButton.icon(
                      onPressed: _loadConversations,
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('تلاش مجدد'),
                    ),
                  ],
                ),
              ),
            )
          : _conversations.isEmpty
          ? Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.forum_outlined,
                    size: 64,
                    color: AppTheme.textSecondary(context).withValues(alpha: 0.5),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'هیچ گفتگوی پشتیبانی ثبت نشده است',
                    style: TextStyle(color: AppTheme.textSecondary(context)),
                  ),
                ],
              ),
            )
          : RefreshIndicator(
              onRefresh: _loadConversations,
              child: ListView.separated(
                padding: const EdgeInsets.all(16),
                itemCount: _conversations.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final c = _conversations[index];
                  final userId = (c['user_id'] ?? '').toString();
                  final name = (c['user_full_name'] ?? 'کاربر').toString();
                  final phone = (c['user_phone'] ?? '').toString();
                  final lastMsg = (c['last_message'] ?? '').toString();
                  final unread = (c['unread_count'] as num?)?.toInt() ?? 0;
                  final lastAt = DateTime.tryParse(
                    (c['last_at'] ?? '').toString(),
                  );

                  return Material(
                    color: AppTheme.surfaceCard(context),
                    borderRadius: BorderRadius.circular(16),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      onTap: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => AdminSupportChatScreen(
                              userId: userId,
                              userName: name,
                              userPhone: phone,
                            ),
                          ),
                        );
                        _loadConversations(silent: true);
                      },
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: AppTheme.borderSubtle(context),
                          ),
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 23,
                              backgroundColor: AppTheme.snappPrimary.withValues(
                                alpha: 0.14,
                              ),
                              child: const Icon(
                                Icons.person_rounded,
                                color: AppTheme.snappPrimary,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: AppTheme.textPrimary(context),
                                          ),
                                        ),
                                      ),
                                      if (lastAt != null)
                                        Text(
                                          PersianUtils.formatRelativeOrJalali(
                                            lastAt,
                                          ),
                                          style: TextStyle(
                                            fontSize: 11,
                                            color: AppTheme.textSecondary(
                                              context,
                                            ),
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 3),
                                  Directionality(
                                    textDirection: TextDirection.ltr,
                                    child: Text(
                                      phone,
                                      style: TextStyle(
                                        fontSize: 11.5,
                                        fontFamily: 'monospace',
                                        color: AppTheme.textSecondary(context),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    lastMsg.isEmpty ? 'پیوست' : lastMsg,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: AppTheme.textSecondary(context),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (unread > 0) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: AppTheme.snappPrimary,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  PersianUtils.toPersianDigits('$unread'),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
    );
  }
}

class AdminSupportChatScreen extends StatefulWidget {
  final String userId;
  final String userName;
  final String userPhone;

  const AdminSupportChatScreen({
    super.key,
    required this.userId,
    required this.userName,
    required this.userPhone,
  });

  @override
  State<AdminSupportChatScreen> createState() => _AdminSupportChatScreenState();
}

class _AdminSupportChatScreenState extends State<AdminSupportChatScreen> {
  final ChatService _chatService = ChatService();
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  List<TicketMessage> _messages = [];
  String _lastFingerprint = '';
  bool _loading = true;
  bool _sending = false;
  bool _uploading = false;
  bool _isPolling = false;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    _loadMessages(initial: true);
    _chatService.markAdminSupportRead(widget.userId);
    _pollTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      _loadMessages(silent: true);
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadMessages({
    bool silent = false,
    bool initial = false,
    bool forceScroll = false,
  }) async {
    if (_isPolling) return;
    _isPolling = true;
    try {
      final raw = await _chatService.getAdminSupportMessages(widget.userId);
      if (!mounted) return;
      final parsed = raw.map((m) => TicketMessage.fromJson(m)).toList();
      final nextFingerprint = ChatScrollHelper.fingerprint(parsed);
      final hasChanges = nextFingerprint != _lastFingerprint;
      final shouldScroll =
          forceScroll ||
          initial ||
          (hasChanges && ChatScrollHelper.isNearBottom(_scrollController));

      if (hasChanges || _loading) {
        _lastFingerprint = nextFingerprint;
        setState(() {
          _messages = parsed;
          _loading = false;
        });
        if (parsed.any((m) => m.isFromUser)) {
          _chatService.markAdminSupportRead(widget.userId);
        }
        if (shouldScroll) {
          ChatScrollHelper.scrollToBottom(_scrollController, animated: !initial);
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        if (!silent) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('خطا در دریافت پیام‌ها: $e')),
          );
        }
      }
    } finally {
      _isPolling = false;
    }
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _sending || _uploading) return;

    setState(() => _sending = true);
    try {
      await _chatService.replyAdminSupport(widget.userId, text);
      _messageController.clear();
      await _loadMessages(silent: true, forceScroll: true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('خطا در ارسال پاسخ: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _sendAttachment(
    Future<PickedChatFile?> Function(BuildContext) picker,
  ) async {
    if (_sending || _uploading) return;
    final picked = await picker(context);
    if (picked == null || !mounted) return;

    setState(() => _uploading = true);
    try {
      final url = await _chatService.uploadChatAttachment(
        bytes: picked.bytes,
        fileName: picked.fileName,
        contentType: picked.contentType,
        folder: 'support_attachments/${widget.userId}',
      );
      final caption = _messageController.text.trim();
      await _chatService.replyAdminSupport(
        widget.userId,
        caption,
        attachments: [url],
      );
      if (caption.isNotEmpty) {
        _messageController.clear();
      }
      await _loadMessages(silent: true, forceScroll: true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('خطا در ارسال پیوست: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.userName,
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (widget.userPhone.isNotEmpty)
              Directionality(
                textDirection: TextDirection.ltr,
                child: Text(
                  widget.userPhone,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontFamily: 'monospace',
                  ),
                ),
              ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => _loadMessages(forceScroll: true),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _messages.isEmpty
                ? Center(
                    child: Text(
                      'پیامی وجود ندارد',
                      style: TextStyle(color: AppTheme.textSecondary(context)),
                    ),
                  )
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.all(16),
                    itemCount: _messages.length,
                    itemBuilder: (context, index) {
                      final message = _messages[index];
                      return ChatBubble(
                        message: message,
                        isMe: !message.isFromUser,
                        timeText: PersianUtils.formatJalaliDateTime(
                          message.createdAt,
                        ),
                      );
                    },
                  ),
          ),
          ChatComposer(
            controller: _messageController,
            isSending: _sending,
            isUploading: _uploading,
            onSend: _sendMessage,
            onPickGallery: () =>
                _sendAttachment(ChatAttachmentHelper.pickFromGallery),
            onPickCamera: () =>
                _sendAttachment(ChatAttachmentHelper.pickFromCamera),
            onPickFile: () =>
                _sendAttachment(ChatAttachmentHelper.pickDocumentOrFile),
          ),
        ],
      ),
    );
  }
}
