import 'dart:async';
import 'package:flutter/material.dart';
import '../../../../config/app_theme.dart';
import '../../../../models/ticket_model.dart';
import '../../../../services/chat_service.dart';
import '../../../../services/ticket_service.dart';
import '../../../../utils/persian_utils.dart';
import '../../../../widgets/shimmer_loading.dart';
import '../../../../widgets/vista_ui.dart';
import '../../../support_chat/data/models/ticket_message.dart';
import '../../../support_chat/presentation/widgets/chat_widgets.dart';
import '../widgets/ticket_timeline_widget.dart';

class TicketChatScreen extends StatefulWidget {
  final String ticketId;
  final String ticketTitle;

  const TicketChatScreen({
    super.key,
    required this.ticketId,
    this.ticketTitle = '',
  });

  @override
  State<TicketChatScreen> createState() => _TicketChatScreenState();
}

class _TicketChatScreenState extends State<TicketChatScreen> {
  final ChatService _chatService = ChatService();
  final TicketService _ticketService = TicketService();
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  TicketModel? _ticket;
  List<TicketMessage> _messages = [];
  String _lastFingerprint = '';
  bool _isLoadingMessages = true;
  bool _isLoadingTicket = true;
  bool _isSending = false;
  bool _isUploading = false;
  bool _isPolling = false;
  Timer? _pollTimer;

  @override
  void initState() {
    super.initState();
    _loadTicketDetails();
    _loadMessages(initial: true);
    _pollTimer = Timer.periodic(const Duration(seconds: 4), (_) {
      _loadMessages(silent: true);
      _loadTicketDetails();
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  bool get _isChatClosed {
    final s = (_ticket?.rawStatus ?? '').toLowerCase();
    return s == 'cancelled' || s == 'rejected' || s == 'closed';
  }

  Future<void> _loadTicketDetails() async {
    try {
      final ticket = await _ticketService.getTicketById(widget.ticketId);
      if (mounted) {
        setState(() {
          _ticket = ticket;
          _isLoadingTicket = false;
        });
      }
    } catch (_) {
      if (mounted && _isLoadingTicket) {
        setState(() => _isLoadingTicket = false);
      }
    }
  }

  Future<void> _loadMessages({
    bool silent = false,
    bool initial = false,
    bool forceScroll = false,
  }) async {
    if (_isPolling) return;
    _isPolling = true;
    try {
      final raw = await _chatService.getTicketMessages(widget.ticketId);
      if (!mounted) return;

      final parsed = raw.map((m) => TicketMessage.fromJson(m)).toList();
      final nextFingerprint = ChatScrollHelper.fingerprint(parsed);
      final hasChanges = nextFingerprint != _lastFingerprint;
      final shouldScroll =
          forceScroll ||
          initial ||
          (hasChanges && ChatScrollHelper.isNearBottom(_scrollController));

      if (hasChanges || _isLoadingMessages) {
        _lastFingerprint = nextFingerprint;
        setState(() {
          _messages = parsed;
          _isLoadingMessages = false;
        });
        if (shouldScroll) {
          ChatScrollHelper.scrollToBottom(_scrollController, animated: !initial);
        }
      }
    } catch (e) {
      if (!mounted) return;
      if (_isLoadingMessages) {
        setState(() => _isLoadingMessages = false);
      }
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
    final text = _messageController.text.trim();
    if (text.isEmpty || _isSending || _isUploading || _isChatClosed) return;

    setState(() => _isSending = true);
    try {
      await _chatService.sendTicketMessage(widget.ticketId, text);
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
      if (mounted) setState(() => _isSending = false);
    }
  }

  Future<void> _sendAttachment(
    Future<PickedChatFile?> Function(BuildContext) picker,
  ) async {
    if (_isSending || _isUploading || _isChatClosed) return;
    final picked = await picker(context);
    if (picked == null || !mounted) return;

    setState(() => _isUploading = true);
    try {
      final url = await _chatService.uploadChatAttachment(
        bytes: picked.bytes,
        fileName: picked.fileName,
        contentType: picked.contentType,
        folder: 'chat_attachments/${widget.ticketId}',
      );
      final caption = _messageController.text.trim();
      await _chatService.sendTicketMessage(
        widget.ticketId,
        caption.isNotEmpty
            ? caption
            : (picked.isImage ? 'تصویر ارسال شد' : 'فایل: ${picked.fileName}'),
        type: picked.isImage ? 'image' : 'file',
        mediaUrl: url,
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
      if (mounted) setState(() => _isUploading = false);
    }
  }

  Future<void> _confirmCancelTicket() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('لغو درخواست'),
        content: const Text('آیا از لغو این درخواست مطمئن هستید؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('انصراف'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('لغو درخواست'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await _ticketService.cancelTicket(widget.ticketId);
      await _loadTicketDetails();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('درخواست با موفقیت لغو شد'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('خطا در لغو درخواست: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final statusName = _ticket?.rawStatus ?? 'open';
    final statusColor = _ticket != null
        ? _getStatusColor(_ticket!.status)
        : AppTheme.snappPrimary;
    final statusText = _ticket != null ? _ticket!.getStatusText() : '';
    final code = PersianUtils.toPersianDigits(
      _ticket?.displayCode ??
          widget.ticketId.substring(
            0,
            widget.ticketId.length < 8 ? widget.ticketId.length : 8,
          ),
    );

    return Scaffold(
      backgroundColor: AppTheme.surfaceCard(context),
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'تیکت #$code',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (statusText.isNotEmpty)
              Text(
                statusText,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.white.withValues(alpha: 0.85),
                ),
              ),
          ],
        ),
        backgroundColor: statusColor,
        elevation: 0,
        actions: [
          if (_ticket?.canCancel == true)
            IconButton(
              icon: const Icon(Icons.cancel_outlined, color: Colors.white),
              tooltip: 'لغو درخواست',
              onPressed: _confirmCancelTicket,
            ),
          IconButton(
            icon: const Icon(Icons.info_outline_rounded, color: Colors.white),
            tooltip: 'جزئیات تیکت',
            onPressed: _showTicketInfo,
          ),
        ],
      ),
      body: Column(
        children: [
          TicketTimelineWidget(currentStatus: statusName),
          _buildTicketInfoHeader(statusColor, statusText),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Theme.of(context).scaffoldBackgroundColor,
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
                  _isLoadingMessages
                      ? ListView.separated(
                          padding: const EdgeInsets.all(16),
                          itemCount: 6,
                          separatorBuilder: (context, index) =>
                              const SizedBox(height: 16),
                          itemBuilder: (context, index) {
                            final isMe = index % 2 == 0;
                            return Align(
                              alignment: isMe
                                  ? AlignmentDirectional.centerStart
                                  : AlignmentDirectional.centerEnd,
                              child: ShimmerLoading.rectangular(
                                height: 60,
                                width: 200,
                                shapeBorder: RoundedRectangleBorder(
                                  borderRadius: BorderRadiusDirectional.only(
                                    topStart: const Radius.circular(16),
                                    topEnd: const Radius.circular(16),
                                    bottomStart: Radius.circular(isMe ? 4 : 16),
                                    bottomEnd: Radius.circular(isMe ? 16 : 4),
                                  ),
                                ),
                              ),
                            );
                          },
                        )
                      : _buildMessagesList(),
                ],
              ),
            ),
          ),
          ChatComposer(
            controller: _messageController,
            isSending: _isSending,
            isUploading: _isUploading,
            enabled: !_isChatClosed,
            disabledMessage: 'امکان ارسال پیام برای تیکت $statusText وجود ندارد',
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

  Widget _buildTicketInfoHeader(Color statusColor, String statusText) {
    if (_isLoadingTicket && _ticket == null) {
      return const SizedBox(height: 3, child: LinearProgressIndicator());
    }

    final title = _ticket?.title ?? widget.ticketTitle;
    final description = _ticket?.description ?? 'در حال بارگذاری جزئیات...';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surfaceCard(context),
        border: Border(
          bottom: BorderSide(color: AppTheme.borderSubtle(context)),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: statusColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              _ticket != null
                  ? _getStatusIcon(_ticket!.status)
                  : Icons.confirmation_number_rounded,
              color: statusColor,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppTheme.textSecondary(context),
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          if (statusText.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: statusColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                statusText,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMessagesList() {
    if (_messages.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.chat_bubble_outline_rounded,
              size: 64,
              color: AppTheme.textSecondary(context).withValues(alpha: 0.5),
            ),
            const SizedBox(height: 16),
            Text(
              'هنوز پیامی ارسال نشده است',
              style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                color: AppTheme.textSecondary(context),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'اولین پیام خود را ارسال کنید',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: AppTheme.textSecondary(context).withValues(alpha: 0.7),
              ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.all(16),
      itemCount: _messages.length,
      itemBuilder: (context, index) {
        final message = _messages[index];
        return ChatBubble(
          message: message,
          isMe: message.isFromUser,
          timeText: PersianUtils.formatJalaliDateTime(message.createdAt),
        );
      },
    );
  }

  void _showTicketInfo() {
    if (_ticket == null) return;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.surfaceCard(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: AppTheme.borderSubtle(ctx),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Text(
                'جزئیات تیکت',
                style: Theme.of(
                  ctx,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              _buildDetailRow(ctx, Icons.title, 'عنوان', _ticket!.title),
              _buildDetailRow(
                ctx,
                Icons.description,
                'توضیحات',
                _ticket!.description,
              ),
              _buildDetailRow(
                ctx,
                Icons.category,
                'سرویس',
                _ticket!.serviceTitle,
              ),
              if (_ticket!.response != null && _ticket!.response!.isNotEmpty)
                _buildDetailRow(
                  ctx,
                  Icons.reply,
                  'پاسخ کارشناس',
                  _ticket!.response!,
                ),
              _buildDetailRow(
                ctx,
                Icons.calendar_today,
                'تاریخ ثبت',
                PersianUtils.formatJalaliDateTime(_ticket!.createdAt),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(
    BuildContext context,
    IconData icon,
    String label,
    String value,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: AppTheme.textSecondary(context)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    color: AppTheme.textSecondary(context),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    fontWeight: FontWeight.w500,
                    color: AppTheme.textPrimary(context),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _getStatusColor(TicketStatus status) {
    switch (status) {
      case TicketStatus.pending:
        return Colors.blue;
      case TicketStatus.processing:
        return Colors.orange;
      case TicketStatus.completed:
        return Colors.green;
      case TicketStatus.cancelled:
        return Colors.grey;
      case TicketStatus.rejected:
        return Colors.red;
    }
  }

  IconData _getStatusIcon(TicketStatus status) {
    switch (status) {
      case TicketStatus.pending:
        return Icons.mark_email_unread;
      case TicketStatus.processing:
        return Icons.timelapse;
      case TicketStatus.completed:
        return Icons.check_circle;
      case TicketStatus.cancelled:
        return Icons.cancel;
      case TicketStatus.rejected:
        return Icons.error;
    }
  }
}
