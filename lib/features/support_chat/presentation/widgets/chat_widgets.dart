import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mime/mime.dart';
import '../../../../config/app_config.dart';
import '../../../../config/app_theme.dart';
import '../../../../utils/persian_utils.dart';
import '../../data/models/ticket_message.dart';

class PickedChatFile {
  final Uint8List bytes;
  final String fileName;
  final String contentType;
  final bool isImage;

  const PickedChatFile({
    required this.bytes,
    required this.fileName,
    required this.contentType,
    required this.isImage,
  });
}

class ChatAttachmentHelper {
  static bool isImageUrl(String url, {String? messageType}) {
    if (messageType == 'image') return true;
    final clean = url.split('?').first.toLowerCase();
    return clean.endsWith('.jpg') ||
        clean.endsWith('.jpeg') ||
        clean.endsWith('.png') ||
        clean.endsWith('.gif') ||
        clean.endsWith('.webp');
  }

  static String fileNameFromUrl(String url) {
    final uri = Uri.tryParse(url);
    if (uri != null && uri.pathSegments.isNotEmpty) {
      final last = uri.pathSegments.last;
      if (last.isNotEmpty) return Uri.decodeComponent(last);
    }
    return 'فایل پیوست';
  }

  static Future<PickedChatFile?> pickFromGallery(BuildContext context) async {
    final picker = ImagePicker();
    final xfile = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
    );
    if (xfile == null) return null;
    final bytes = await xfile.readAsBytes();
    if (!context.mounted) return null;
    return _validateAndWrap(
      context,
      bytes: bytes,
      fileName: xfile.name.isNotEmpty ? xfile.name : 'image.jpg',
      forceImage: true,
    );
  }

  static Future<PickedChatFile?> pickFromCamera(BuildContext context) async {
    final picker = ImagePicker();
    final xfile = await picker.pickImage(
      source: ImageSource.camera,
      imageQuality: 85,
    );
    if (xfile == null) return null;
    final bytes = await xfile.readAsBytes();
    if (!context.mounted) return null;
    return _validateAndWrap(
      context,
      bytes: bytes,
      fileName: xfile.name.isNotEmpty ? xfile.name : 'photo.jpg',
      forceImage: true,
    );
  }

  static Future<PickedChatFile?> pickDocumentOrFile(
    BuildContext context,
  ) async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const [
        'jpg',
        'jpeg',
        'png',
        'gif',
        'webp',
        'pdf',
        'doc',
        'docx',
        'txt',
      ],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return null;
    final pf = result.files.single;
    Uint8List? bytes = pf.bytes;
    if (bytes == null && !kIsWeb && pf.path != null) {
      bytes = await File(pf.path!).readAsBytes();
    }
    if (bytes == null || !context.mounted) return null;
    return _validateAndWrap(
      context,
      bytes: bytes,
      fileName: pf.name.isNotEmpty ? pf.name : 'attachment',
    );
  }

  static PickedChatFile? _validateAndWrap(
    BuildContext context, {
    required Uint8List bytes,
    required String fileName,
    bool forceImage = false,
  }) {
    final maxBytes = AppConfig.maxFileSizeMB * 1024 * 1024;
    if (bytes.length > maxBytes) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'حجم فایل بیش از حد مجاز (${PersianUtils.toPersianDigits('${AppConfig.maxFileSizeMB}')} مگابایت) است',
          ),
          backgroundColor: AppTheme.errorColor,
        ),
      );
      return null;
    }

    final mime =
        lookupMimeType(fileName, headerBytes: bytes.take(12).toList()) ??
        (forceImage ? 'image/jpeg' : 'application/octet-stream');
    final isImage = forceImage || mime.startsWith('image/');

    return PickedChatFile(
      bytes: bytes,
      fileName: fileName,
      contentType: mime,
      isImage: isImage,
    );
  }
}

class ChatScrollHelper {
  static bool isNearBottom(ScrollController controller, {double threshold = 140}) {
    if (!controller.hasClients) return true;
    final max = controller.position.maxScrollExtent;
    return (max - controller.offset) <= threshold;
  }

  static void scrollToBottom(
    ScrollController controller, {
    bool animated = true,
  }) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!controller.hasClients) return;
      final target = controller.position.maxScrollExtent;
      if (animated) {
        controller.animateTo(
          target,
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOut,
        );
      } else {
        controller.jumpTo(target);
      }
    });
  }

  /// Returns a stable fingerprint to avoid redundant setState/scroll on polling.
  static String fingerprint(List<TicketMessage> messages) {
    if (messages.isEmpty) return '0';
    final last = messages.last;
    return '${messages.length}:${last.id}:${last.createdAt.millisecondsSinceEpoch}:${last.content.length}:${last.allAttachmentUrls.length}';
  }
}

class ChatBubble extends StatelessWidget {
  final TicketMessage message;
  final bool isMe;
  final String timeText;
  final IconData? avatarIcon;
  final Color? avatarColor;
  final bool showAvatar;

  const ChatBubble({
    super.key,
    required this.message,
    required this.isMe,
    required this.timeText,
    this.avatarIcon,
    this.avatarColor,
    this.showAvatar = false,
  });

  @override
  Widget build(BuildContext context) {
    final urls = message.allAttachmentUrls;
    final bubbleColor = isMe
        ? AppTheme.snappPrimary
        : AppTheme.surfaceCard(context);
    final textColor = isMe ? Colors.white : AppTheme.textPrimary(context);
    final timeColor = isMe
        ? Colors.white.withValues(alpha: 0.8)
        : AppTheme.textSecondary(context);

    final bubble = GestureDetector(
      onLongPress: message.content.trim().isNotEmpty
          ? () {
              Clipboard.setData(ClipboardData(text: message.content));
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('متن پیام کپی شد'),
                  duration: Duration(seconds: 1),
                ),
              );
            }
          : null,
      child: Container(
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.74,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: bubbleColor,
          border: isMe ? null : Border.all(color: AppTheme.borderSubtle(context)),
          borderRadius: BorderRadiusDirectional.only(
            topStart: const Radius.circular(18),
            topEnd: const Radius.circular(18),
            bottomStart: Radius.circular(isMe ? 4 : 18),
            bottomEnd: Radius.circular(isMe ? 18 : 4),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: AppTheme.isDark(context) ? 0.16 : 0.04),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < urls.length; i++) ...[
              if (i > 0) const SizedBox(height: 6),
              _AttachmentPreview(
                url: urls[i],
                messageType: i == 0 && message.mediaUrl == urls[i]
                    ? message.type
                    : null,
                isMe: isMe,
              ),
            ],
            if (urls.isNotEmpty && message.content.trim().isNotEmpty)
              const SizedBox(height: 6),
            if (message.content.trim().isNotEmpty)
              Text(
                message.content,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: textColor,
                  height: 1.5,
                ),
              ),
            const SizedBox(height: 4),
            Text(
              timeText,
              style: TextStyle(
                fontSize: 10,
                color: timeColor,
                fontFamily: AppTheme.persianFont,
              ),
            ),
          ],
        ),
      ),
    );

    if (!showAvatar) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Align(
          alignment: isMe
              ? AlignmentDirectional.centerStart
              : AlignmentDirectional.centerEnd,
          child: bubble,
        ),
      );
    }

    final avatar = Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: (avatarColor ?? AppTheme.snappPrimary).withValues(alpha: 0.14),
        shape: BoxShape.circle,
      ),
      child: Icon(
        avatarIcon ?? (isMe ? Icons.person_rounded : Icons.support_agent_rounded),
        color: avatarColor ?? AppTheme.snappPrimary,
        size: 17,
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment:
            isMe ? MainAxisAlignment.start : MainAxisAlignment.end,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: isMe
            ? [avatar, const SizedBox(width: 8), Flexible(child: bubble)]
            : [Flexible(child: bubble), const SizedBox(width: 8), avatar],
      ),
    );
  }
}

class _AttachmentPreview extends StatelessWidget {
  final String url;
  final String? messageType;
  final bool isMe;

  const _AttachmentPreview({
    required this.url,
    required this.messageType,
    required this.isMe,
  });

  @override
  Widget build(BuildContext context) {
    final isImage = ChatAttachmentHelper.isImageUrl(
      url,
      messageType: messageType,
    );

    if (isImage) {
      return InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          showDialog<void>(
            context: context,
            builder: (ctx) => Dialog(
              backgroundColor: Colors.black,
              insetPadding: const EdgeInsets.all(12),
              child: Stack(
                children: [
                  InteractiveViewer(
                    child: Center(
                      child: Image.network(
                        url,
                        fit: BoxFit.contain,
                        errorBuilder: (_, __, ___) => const Padding(
                          padding: EdgeInsets.all(24),
                          child: Icon(
                            Icons.broken_image_rounded,
                            color: Colors.white54,
                            size: 48,
                          ),
                        ),
                      ),
                    ),
                  ),
                  Positioned(
                    top: 8,
                    left: 8,
                    child: IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close, color: Colors.white),
                      style: IconButton.styleFrom(
                        backgroundColor: Colors.black54,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Image.network(
            url,
            width: 210,
            height: 170,
            fit: BoxFit.cover,
            loadingBuilder: (context, child, progress) {
              if (progress == null) return child;
              return Container(
                width: 210,
                height: 170,
                color: isMe
                    ? Colors.white.withValues(alpha: 0.14)
                    : AppTheme.surfaceSubtle(context),
                child: const Center(
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              );
            },
            errorBuilder: (_, __, ___) => Container(
              width: 210,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: isMe
                    ? Colors.white.withValues(alpha: 0.14)
                    : AppTheme.surfaceSubtle(context),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.broken_image_outlined,
                    size: 20,
                    color: isMe ? Colors.white : AppTheme.textSecondary(context),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'خطا در نمایش تصویر',
                      style: TextStyle(
                        fontSize: 12,
                        color: isMe
                            ? Colors.white
                            : AppTheme.textSecondary(context),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final fileName = ChatAttachmentHelper.fileNameFromUrl(url);
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () {
        Clipboard.setData(ClipboardData(text: url));
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('لینک فایل کپی شد'),
            duration: Duration(seconds: 2),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: isMe
              ? Colors.white.withValues(alpha: 0.16)
              : AppTheme.surfaceSubtle(context),
          borderRadius: BorderRadius.circular(12),
          border: isMe
              ? null
              : Border.all(color: AppTheme.borderSubtle(context)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.insert_drive_file_rounded,
              size: 20,
              color: isMe ? Colors.white : AppTheme.snappPrimary,
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                fileName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: isMe ? Colors.white : AppTheme.textPrimary(context),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.copy_rounded,
              size: 16,
              color: isMe
                  ? Colors.white.withValues(alpha: 0.85)
                  : AppTheme.textSecondary(context),
            ),
          ],
        ),
      ),
    );
  }
}

class ChatComposer extends StatelessWidget {
  final TextEditingController controller;
  final bool isSending;
  final bool isUploading;
  final bool enabled;
  final String? disabledMessage;
  final VoidCallback onSend;
  final VoidCallback? onPickGallery;
  final VoidCallback? onPickCamera;
  final VoidCallback? onPickFile;

  const ChatComposer({
    super.key,
    required this.controller,
    required this.isSending,
    this.isUploading = false,
    this.enabled = true,
    this.disabledMessage,
    required this.onSend,
    this.onPickGallery,
    this.onPickCamera,
    this.onPickFile,
  });

  bool get _hasAttachments =>
      onPickGallery != null || onPickCamera != null || onPickFile != null;

  void _openAttachmentSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppTheme.surfaceCard(context),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: AppTheme.borderSubtle(ctx),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              if (onPickGallery != null)
                ListTile(
                  leading: const Icon(
                    Icons.photo_library_rounded,
                    color: AppTheme.snappPrimary,
                  ),
                  title: Text(
                    'تصویر از گالری',
                    style: TextStyle(color: AppTheme.textPrimary(ctx)),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    onPickGallery!();
                  },
                ),
              if (onPickCamera != null && !kIsWeb)
                ListTile(
                  leading: const Icon(
                    Icons.camera_alt_rounded,
                    color: AppTheme.accentCyan,
                  ),
                  title: Text(
                    'گرفتن عکس با دوربین',
                    style: TextStyle(color: AppTheme.textPrimary(ctx)),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    onPickCamera!();
                  },
                ),
              if (onPickFile != null)
                ListTile(
                  leading: const Icon(
                    Icons.attach_file_rounded,
                    color: AppTheme.accentAmber,
                  ),
                  title: Text(
                    'ارسال فایل (PDF / سند / تصویر)',
                    style: TextStyle(color: AppTheme.textPrimary(ctx)),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    onPickFile!();
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bottomPad = MediaQuery.of(context).padding.bottom + 10;

    if (!enabled) {
      return Container(
        width: double.infinity,
        padding: EdgeInsets.fromLTRB(16, 14, 16, bottomPad),
        decoration: BoxDecoration(
          color: AppTheme.surfaceCard(context),
          border: Border(top: BorderSide(color: AppTheme.borderSubtle(context))),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.lock_outline_rounded,
              size: 18,
              color: AppTheme.textSecondary(context),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                disabledMessage ?? 'امکان ارسال پیام در این گفتگو وجود ندارد',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: AppTheme.textSecondary(context),
                  fontFamily: AppTheme.persianFont,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final busy = isSending || isUploading;

    return Container(
      padding: EdgeInsets.fromLTRB(12, 10, 12, bottomPad),
      decoration: BoxDecoration(
        color: AppTheme.surfaceCard(context),
        border: Border(top: BorderSide(color: AppTheme.borderSubtle(context))),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (_hasAttachments)
            IconButton(
              icon: isUploading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(
                      Icons.attach_file_rounded,
                      color: AppTheme.textSecondary(context),
                    ),
              tooltip: 'افزودن پیوست',
              onPressed: busy ? null : () => _openAttachmentSheet(context),
            ),
          Expanded(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 120),
              child: TextField(
                controller: controller,
                textDirection: TextDirection.rtl,
                maxLines: null,
                textInputAction: TextInputAction.newline,
                style: TextStyle(
                  color: AppTheme.textPrimary(context),
                  fontFamily: AppTheme.persianFont,
                ),
                decoration: InputDecoration(
                  hintText: isUploading
                      ? 'در حال آپلود فایل...'
                      : 'پیام خود را بنویسید...',
                  filled: true,
                  fillColor: AppTheme.surfaceSubtle(context),
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 11,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Container(
            decoration: const BoxDecoration(
              color: AppTheme.snappPrimary,
              shape: BoxShape.circle,
            ),
            child: IconButton(
              icon: isSending
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.send_rounded, color: Colors.white, size: 21),
              tooltip: 'ارسال',
              onPressed: busy ? null : onSend,
            ),
          ),
        ],
      ),
    );
  }
}
