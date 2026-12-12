import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../config/app_theme.dart';
import '../../../../services/chat_service.dart';
import '../../../../utils/persian_utils.dart';
import '../../../../widgets/vista_ui.dart';
import '../../data/models/ticket_message.dart';
import '../widgets/chat_widgets.dart';

class SupportChatScreen extends StatefulWidget {
  const SupportChatScreen({super.key});

  @override
  State<SupportChatScreen> createState() => _SupportChatScreenState();
}

class _SupportChatScreenState extends State<SupportChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final ChatService _chatService = ChatService();

  List<TicketMessage> _messages = [];
  String _lastFingerprint = '';
  bool _isLoading = true;
  bool _isSending = false;
  bool _isUploading = false;
  bool _isPolling = false;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    _loadMessages(initial: true);
    _chatService.markSupportMessagesAsRead().catchError((_) {});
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

  TicketMessage _welcomeMessage() {
    return TicketMessage(
      id: 'welcome',
      ticketId: 'support',
      senderId: 'support',
      content:
          'سلام! خوش آمدید. سوال یا درخواست خود را بنویسید تا کارشناسان پشتیبانی پاسخ دهند.',
      type: 'text',
      createdAt: DateTime.now(),
      isFromUser: false,
    );
  }

  Future<void> _loadMessages({
    bool silent = false,
    bool initial = false,
    bool forceScroll = false,
  }) async {
    if (_isPolling) return;
    _isPolling = true;
    try {
      final rawMessages = await _chatService.getSupportMessages();
      if (!mounted) return;

      final parsed = rawMessages
          .map((m) => TicketMessage.fromJson(m))
          .toList();
      final nextFingerprint = ChatScrollHelper.fingerprint(parsed);
      final hasChanges = nextFingerprint != _lastFingerprint;
      final shouldScroll =
          forceScroll ||
          initial ||
          (hasChanges && ChatScrollHelper.isNearBottom(_scrollController));

      if (hasChanges || _isLoading) {
        _lastFingerprint = nextFingerprint;
        setState(() {
          _messages = parsed.isEmpty ? [_welcomeMessage()] : parsed;
          _isLoading = false;
        });
        if (parsed.any((m) => !m.isFromUser)) {
          _chatService.markSupportMessagesAsRead().catchError((_) {});
        }
        if (shouldScroll) {
          ChatScrollHelper.scrollToBottom(_scrollController, animated: !initial);
        }
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        if (_messages.isEmpty) {
          _messages = [_welcomeMessage()];
        }
      });
      if (!silent) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطا در دریافت پیام‌ها: $e')),
        );
      }
    } finally {
      _isPolling = false;
    }
  }

  Future<void> _sendMessage() async {
    final message = _messageController.text.trim();
    if (message.isEmpty || _isSending || _isUploading) return;

    setState(() => _isSending = true);
    try {
      await _chatService.sendSupportMessage(message);
      _messageController.clear();
      await _loadMessages(silent: true, forceScroll: true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('خطا در ارسال پیام: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }

  Future<void> _sendAttachment(
    Future<PickedChatFile?> Function(BuildContext) picker,
  ) async {
    if (_isSending || _isUploading) return;
    final picked = await picker(context);
    if (picked == null || !mounted) return;

    setState(() => _isUploading = true);
    try {
      final url = await _chatService.uploadChatAttachment(
        bytes: picked.bytes,
        fileName: picked.fileName,
        contentType: picked.contentType,
        folder: 'support_attachments',
      );
      final caption = _messageController.text.trim();
      await _chatService.sendSupportMessage(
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
      if (mounted) {
        setState(() => _isUploading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final bgColor = Theme.of(context).scaffoldBackgroundColor;

    return Scaffold(
      backgroundColor: AppTheme.snappPrimary,
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.support_agent_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'پشتیبانی آنلاین',
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'پاسخگویی سریع کارشناسان',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        backgroundColor: AppTheme.snappPrimary,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: Colors.white),
            tooltip: 'بروزرسانی',
            onPressed: () => _loadMessages(forceScroll: true),
          ),
          IconButton(
            icon: const Icon(Icons.more_vert_rounded, color: Colors.white),
            onPressed: _showOptionsDialog,
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(22),
                  topRight: Radius.circular(22),
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: VistaPatternPainter(
                        color: AppTheme.snappPrimary.withValues(alpha: 0.05),
                        spacing: 38,
                      ),
                    ),
                  ),
                  Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 11,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.surfaceCard(context),
                          border: Border(
                            bottom: BorderSide(
                              color: AppTheme.borderSubtle(context),
                            ),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 9,
                              height: 9,
                              decoration: const BoxDecoration(
                                color: AppTheme.snappPrimary,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'گفتگوی مستقیم با پشتیبانی',
                              style: Theme.of(context).textTheme.titleSmall
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                            const Spacer(),
                            Text(
                              'آنلاین',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: AppTheme.snappPrimary),
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: _isLoading
                            ? const Center(child: CircularProgressIndicator())
                            : ListView.builder(
                                controller: _scrollController,
                                padding: const EdgeInsets.all(16),
                                itemCount: _messages.length,
                                itemBuilder: (context, index) {
                                  final message = _messages[index];
                                  return ChatBubble(
                                    message: message,
                                    isMe: message.isFromUser,
                                    timeText: PersianUtils.formatRelativeOrJalali(
                                      message.createdAt,
                                    ),
                                    showAvatar: true,
                                    avatarIcon: message.isFromUser
                                        ? Icons.person_rounded
                                        : Icons.support_agent_rounded,
                                    avatarColor: message.isFromUser
                                        ? AppTheme.snappPrimary
                                        : AppTheme.accentCyan,
                                  );
                                },
                              ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          ChatComposer(
            controller: _messageController,
            isSending: _isSending,
            isUploading: _isUploading,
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

  void _showOptionsDialog() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.surfaceCard(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.symmetric(vertical: 12),
                decoration: BoxDecoration(
                  color: AppTheme.borderSubtle(ctx),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              ListTile(
                leading: const Icon(
                  Icons.refresh_rounded,
                  color: AppTheme.snappPrimary,
                ),
                title: Text(
                  'بروزرسانی پیام‌ها',
                  style: TextStyle(color: AppTheme.textPrimary(ctx)),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _loadMessages(forceScroll: true);
                },
              ),
              ListTile(
                leading: const Icon(
                  Icons.info_outline_rounded,
                  color: AppTheme.accentCyan,
                ),
                title: Text(
                  'اطلاعات چت',
                  style: TextStyle(color: AppTheme.textPrimary(ctx)),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  _showChatInfo();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showChatInfo() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('اطلاعات چت'),
        content: const Text(
          'این گفتگو مستقیم با تیم پشتیبانی ویستانت است. معمولاً در کمتر از ۵ دقیقه پاسخ می‌دهیم.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('باشه'),
          ),
        ],
      ),
    );
  }
}
