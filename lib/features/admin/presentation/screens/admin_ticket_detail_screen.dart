import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../config/app_theme.dart';
import '../../../../services/api_client.dart';
import '../../../../services/chat_service.dart';
import '../../../../utils/persian_utils.dart';
import '../../../support_chat/data/models/ticket_message.dart';
import '../../../support_chat/presentation/widgets/chat_widgets.dart';

class AdminTicketDetailScreen extends ConsumerStatefulWidget {
  final String ticketId;

  const AdminTicketDetailScreen({super.key, required this.ticketId});

  @override
  ConsumerState<AdminTicketDetailScreen> createState() =>
      _AdminTicketDetailScreenState();
}

class _AdminTicketDetailScreenState
    extends ConsumerState<AdminTicketDetailScreen> {
  final ChatService _chatService = ChatService();
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  bool _loading = true;
  String? _loadError;
  bool _sendingMessage = false;
  bool _uploadingFile = false;
  bool _isPolling = false;
  Map<String, dynamic>? _ticket;
  List<TicketMessage> _messages = [];
  String _lastFingerprint = '';
  Timer? _pollTimer;

  final List<Map<String, String>> _statusOptions = [
    {'value': 'open', 'label': '🔵 باز'},
    {'value': 'pending', 'label': '🟡 در انتظار بررسی'},
    {'value': 'in_progress', 'label': '🟠 در حال انجام'},
    {'value': 'answered', 'label': '🟢 پاسخ داده شده'},
    {'value': 'completed', 'label': '✅ تکمیل شده'},
    {'value': 'closed', 'label': '⚫ بسته شده'},
    {'value': 'rejected', 'label': '🔴 رد شده'},
    {'value': 'cancelled', 'label': '⛔ لغو شده'},
  ];

  @override
  void initState() {
    super.initState();
    _loadTicket();
    _loadMessages(initial: true);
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

  Future<void> _loadTicket() async {
    setState(() {
      _loading = _ticket == null;
      _loadError = null;
    });
    try {
      final res = await ApiClient().get('admin/tickets/${widget.ticketId}');
      final raw = res['ticket'] as Map<String, dynamic>;
      if (mounted) {
        setState(() {
          _ticket = {
            ...raw,
            'profiles': {
              'full_name': raw['user_full_name'],
              'phone_number': raw['user_phone'],
            },
          };
          _loading = false;
          _loadError = null;
        });
      }
    } catch (e) {
      debugPrint('Error loading ticket: $e');
      if (mounted) {
        setState(() {
          _loading = false;
          _loadError = 'خطا در بارگذاری تیکت: $e';
        });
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

      if (hasChanges) {
        _lastFingerprint = nextFingerprint;
        setState(() => _messages = parsed);
        if (shouldScroll) {
          ChatScrollHelper.scrollToBottom(_scrollController, animated: !initial);
        }
      }
    } catch (e) {
      debugPrint('Error loading messages: $e');
      if (!silent && mounted) {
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
    if (text.isEmpty || _sendingMessage || _uploadingFile) return;

    setState(() => _sendingMessage = true);
    try {
      await _chatService.sendTicketMessage(
        widget.ticketId,
        text,
        isAdmin: true,
      );
      _messageController.clear();
      await _markAnsweredIfNeeded();
      await _loadMessages(silent: true, forceScroll: true);
    } catch (e) {
      debugPrint('Error sending message: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('خطا در ارسال پیام: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _sendingMessage = false);
    }
  }

  Future<void> _sendAttachment(
    Future<PickedChatFile?> Function(BuildContext) picker,
  ) async {
    if (_sendingMessage || _uploadingFile) return;
    final picked = await picker(context);
    if (picked == null || !mounted) return;

    setState(() => _uploadingFile = true);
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
        isAdmin: true,
      );
      if (caption.isNotEmpty) {
        _messageController.clear();
      }
      await _markAnsweredIfNeeded();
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
      if (mounted) setState(() => _uploadingFile = false);
    }
  }

  Future<void> _markAnsweredIfNeeded() async {
    final current = (_ticket?['status'] ?? '').toString().toLowerCase();
    if (current == 'completed' ||
        current == 'done' ||
        current == 'closed' ||
        current == 'cancelled' ||
        current == 'rejected') {
      return;
    }
    try {
      await ApiClient().patch(
        'admin/tickets/${widget.ticketId}',
        body: {'status': 'answered'},
      );
      if (mounted) {
        setState(() => _ticket?['status'] = 'answered');
      }
    } catch (_) {}
  }

  Future<void> _updateStatus(String newStatus) async {
    try {
      await ApiClient().patch(
        'admin/tickets/${widget.ticketId}',
        body: {'status': newStatus},
      );

      if (mounted) {
        setState(() {
          _ticket?['status'] = newStatus;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('وضعیت تیکت به‌روزرسانی شد'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      debugPrint('Error updating status: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('خطا در تغییر وضعیت: $e'),
            backgroundColor: AppTheme.errorColor,
          ),
        );
      }
    }
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'open':
      case 'submitted':
        return Colors.blue;
      case 'in_progress':
      case 'processing':
        return Colors.orange;
      case 'answered':
      case 'completed':
      case 'done':
        return Colors.green;
      case 'closed':
        return Colors.grey;
      case 'pending':
      case 'pending_payment':
        return Colors.amber;
      case 'rejected':
      case 'cancelled':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String _getStatusLabel(String status) {
    switch (status) {
      case 'open':
        return 'باز';
      case 'submitted':
        return 'ثبت شده';
      case 'in_progress':
      case 'processing':
        return 'در حال انجام';
      case 'answered':
        return 'پاسخ داده شده';
      case 'completed':
      case 'done':
        return 'تکمیل شده';
      case 'closed':
        return 'بسته شده';
      case 'pending':
        return 'در انتظار';
      case 'pending_payment':
        return 'در انتظار پرداخت';
      case 'rejected':
        return 'رد شده';
      case 'cancelled':
        return 'لغو شده';
      default:
        return status;
    }
  }

  void _showTicketExtraDetails() {
    if (_ticket == null) return;
    final dynamicFields = _ticket!['dynamic_fields'] is Map
        ? Map<String, dynamic>.from(_ticket!['dynamic_fields'] as Map)
        : <String, dynamic>{};
    final trackingCode = _ticket!['tracking_code']?.toString();
    final nationalId = _ticket!['national_id']?.toString();

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.surfaceCard(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'اطلاعات تکمیلی تیکت',
                style: Theme.of(
                  ctx,
                ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 14),
              if (trackingCode != null && trackingCode.isNotEmpty)
                _infoItem(
                  ctx,
                  'کد پیگیری',
                  PersianUtils.toPersianDigits(trackingCode),
                ),
              if (nationalId != null && nationalId.isNotEmpty)
                _infoItem(
                  ctx,
                  'کد ملی',
                  PersianUtils.toPersianDigits(nationalId),
                ),
              if (_ticket!['created_at'] != null)
                _infoItem(
                  ctx,
                  'زمان ثبت',
                  PersianUtils.formatJalaliDateTime(
                    DateTime.tryParse(_ticket!['created_at'].toString()) ??
                        DateTime.now(),
                  ),
                ),
              for (final entry in dynamicFields.entries)
                _infoItem(ctx, entry.key, '${entry.value}'),
              if (dynamicFields.isEmpty &&
                  (trackingCode == null || trackingCode.isEmpty) &&
                  (nationalId == null || nationalId.isEmpty))
                Text(
                  'اطلاعات اضافه‌ای ثبت نشده است.',
                  style: TextStyle(color: AppTheme.textSecondary(ctx)),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoItem(BuildContext context, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$label: ',
            style: TextStyle(
              fontSize: 13,
              color: AppTheme.textSecondary(context),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppTheme.textPrimary(context),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return Scaffold(
        appBar: AppBar(title: const Text('جزئیات تیکت')),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_ticket == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('جزئیات تیکت')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _loadError ?? 'تیکت یافت نشد',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: AppTheme.textPrimary(context)),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: _loadTicket,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('تلاش مجدد'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final profile = _ticket!['profiles'] as Map<String, dynamic>?;
    final status = (_ticket!['status'] ?? 'open').toString();
    final trackingCode = _ticket!['tracking_code']?.toString();
    final phone = (profile?['phone_number'] ?? '-').toString();

    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: Text(
          (_ticket!['title'] ?? 'تیکت').toString(),
          overflow: TextOverflow.ellipsis,
        ),
        backgroundColor: AppTheme.snappPrimary,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline_rounded),
            tooltip: 'اطلاعات تکمیلی',
            onPressed: _showTicketExtraDetails,
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.more_vert),
            onSelected: _updateStatus,
            itemBuilder: (context) => _statusOptions.map((option) {
              return PopupMenuItem<String>(
                value: option['value'],
                child: Text(option['label']!),
              );
            }).toList(),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.surfaceCard(context),
              border: Border(
                bottom: BorderSide(color: AppTheme.borderSubtle(context)),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  (_ticket!['service_title'] ?? 'سرویس')
                                      .toString(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: AppTheme.textSecondary(context),
                                  ),
                                ),
                              ),
                              if (trackingCode != null &&
                                  trackingCode.isNotEmpty) ...[
                                const SizedBox(width: 8),
                                Text(
                                  '#${PersianUtils.toPersianDigits(trackingCode)}',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.bold,
                                    color: AppTheme.snappPrimary,
                                  ),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 6),
                          Wrap(
                            spacing: 14,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.person_outline,
                                    size: 16,
                                    color: AppTheme.textSecondary(context),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    (profile?['full_name'] ?? 'کاربر ناشناس')
                                        .toString(),
                                    style: TextStyle(
                                      color: AppTheme.textPrimary(context),
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.phone_outlined,
                                    size: 16,
                                    color: AppTheme.textSecondary(context),
                                  ),
                                  const SizedBox(width: 4),
                                  Directionality(
                                    textDirection: TextDirection.ltr,
                                    child: Text(
                                      phone,
                                      style: TextStyle(
                                        fontFamily: 'monospace',
                                        color: AppTheme.textPrimary(context),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: _getStatusColor(status).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: _getStatusColor(status).withValues(alpha: 0.3),
                        ),
                      ),
                      child: Text(
                        _getStatusLabel(status),
                        style: TextStyle(
                          fontSize: 12,
                          color: _getStatusColor(status),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                if (_ticket!['description'] != null &&
                    _ticket!['description'].toString().isNotEmpty) ...[
                  Divider(height: 18, color: AppTheme.borderSubtle(context)),
                  Text(
                    _ticket!['description'].toString(),
                    style: TextStyle(color: AppTheme.textSecondary(context)),
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: _messages.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.chat_bubble_outline,
                          size: 64,
                          color: AppTheme.textSecondary(
                            context,
                          ).withValues(alpha: 0.5),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'هنوز پیامی ارسال نشده',
                          style: TextStyle(
                            color: AppTheme.textSecondary(context),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'اولین پیام را ارسال کنید!',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppTheme.textSecondary(
                              context,
                            ).withValues(alpha: 0.75),
                          ),
                        ),
                      ],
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
            isSending: _sendingMessage,
            isUploading: _uploadingFile,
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
