import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../config/app_theme.dart';
import '../../../../models/notification_model.dart';
import '../../../../services/notification_service.dart';
import '../../../../utils/persian_utils.dart';
import '../../../../widgets/app_logo.dart';
import '../../../../widgets/shimmer_loading.dart';
import '../../../../widgets/vista_ui.dart';
import '../../../main/presentation/providers/main_scaffold_provider.dart';

class NotificationsScreen extends ConsumerStatefulWidget {
  const NotificationsScreen({super.key});

  @override
  ConsumerState<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState extends ConsumerState<NotificationsScreen> {
  final NotificationService _notificationService = NotificationService();
  final TextEditingController _searchController = TextEditingController();
  List<NotificationModel> _notifications = [];
  bool _isLoading = true;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _loadNotifications();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadNotifications() async {
    try {
      setState(() => _isLoading = true);
      final notifications =
          await _notificationService.getActiveNotificationsForUsers();
      if (!mounted) return;
      setState(() {
        _notifications = notifications;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('خطا در بارگذاری اطلاع‌رسانی‌ها: $e')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final bottomPad = MediaQuery.of(context).padding.bottom + 104;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
              color: Theme.of(context).scaffoldBackgroundColor,
              child: Column(
                children: [
                  Row(
                    children: [
                      Text(
                        'اعلان‌ها و اطلاعیه‌ها',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary(context),
                          fontFamily: AppTheme.persianFont,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.refresh_rounded),
                        onPressed: _loadNotifications,
                        tooltip: 'بروزرسانی',
                      ),
                      IconButton(
                        icon: const Icon(Icons.menu_rounded),
                        onPressed: () => ref
                            .read(mainScaffoldKeyProvider)
                            .currentState
                            ?.openEndDrawer(),
                        tooltip: 'منو',
                      ),
                    ],
                  ),
                  if (_notifications.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    TextField(
                      controller: _searchController,
                      onChanged: (value) =>
                          setState(() => _searchQuery = value),
                      decoration: InputDecoration(
                        hintText: 'جستجو در اطلاعیه‌ها...',
                        prefixIcon: const Icon(
                          Icons.search_rounded,
                          color: AppTheme.snappPrimary,
                        ),
                        suffixIcon: _searchQuery.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.close_rounded, size: 20),
                                onPressed: () {
                                  _searchController.clear();
                                  setState(() => _searchQuery = '');
                                },
                              )
                            : null,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            Expanded(
              child: _isLoading
                  ? ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: 4,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (_, __) => const ShimmerLoading.rectangular(
                        height: 120,
                        shapeBorder: RoundedRectangleBorder(
                          borderRadius: BorderRadius.all(Radius.circular(18)),
                        ),
                      ),
                    )
                  : _buildNotificationsList(bottomPad),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotificationsList(double bottomPad) {
    final q = _searchQuery.trim().toLowerCase();
    final filtered = q.isEmpty
        ? _notifications
        : _notifications
            .where(
              (n) =>
                  n.title.toLowerCase().contains(q) ||
                  n.message.toLowerCase().contains(q),
            )
            .toList();

    if (filtered.isEmpty) {
      return RefreshIndicator(
        color: AppTheme.snappPrimary,
        onRefresh: _loadNotifications,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            SizedBox(
              height: MediaQuery.of(context).size.height * 0.52,
              child: VistaEmptyState(
                icon: q.isEmpty
                    ? Icons.notifications_none_rounded
                    : Icons.search_off_rounded,
                title: q.isEmpty
                    ? 'فعلاً اطلاعیه جدیدی ندارید'
                    : 'اطلاعیه‌ای یافت نشد',
                subtitle: q.isEmpty
                    ? 'اخبار، تخفیف‌ها و اطلاعیه‌های مهم خدمات اینجا نمایش داده می‌شوند.'
                    : 'عبارت جستجو را تغییر دهید.',
                accentColor: AppTheme.accentCyan,
                actionLabel: q.isEmpty ? 'مشاهده خدمات' : 'پاک کردن جستجو',
                onAction: () {
                  if (q.isEmpty) {
                    ref.read(mainTabIndexProvider.notifier).state = 1;
                  } else {
                    _searchController.clear();
                    setState(() => _searchQuery = '');
                  }
                },
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      color: AppTheme.snappPrimary,
      onRefresh: _loadNotifications,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(
          parent: BouncingScrollPhysics(),
        ),
        padding: EdgeInsets.fromLTRB(16, 4, 16, bottomPad),
        itemCount: filtered.length,
        itemBuilder: (context, index) {
          return StaggeredEntrance(
            index: index,
            child: _buildNotificationCard(filtered[index]),
          );
        },
      ),
    );
  }

  Widget _buildNotificationCard(NotificationModel notification) {
    final priorityColor = notification.getPriorityColor();
    final jalaliDate = PersianUtils.formatJalaliDateTime(notification.createdAt);

    return ScaleOnTap(
      onTap: () => _showNotificationDetails(notification),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppTheme.surfaceCard(context),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppTheme.borderSubtle(context)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: priorityColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    _getPriorityIcon(notification.priority),
                    color: priorityColor,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        notification.title,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary(context),
                          fontFamily: AppTheme.persianFont,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        jalaliDate,
                        style: TextStyle(
                          fontSize: 11,
                          color: AppTheme.textSecondary(context),
                          fontFamily: AppTheme.persianFont,
                        ),
                      ),
                    ],
                  ),
                ),
                _buildPriorityChip(notification),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              notification.message,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13.5,
                height: 1.55,
                color: AppTheme.textSecondary(context),
                fontFamily: AppTheme.persianFont,
              ),
            ),
            if (notification.imageUrl != null) ...[
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Image.network(
                  notification.imageUrl!,
                  height: 170,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                ),
              ),
            ],
            const SizedBox(height: 10),
            const Align(
              alignment: AlignmentDirectional.centerEnd,
              child: Text(
                'مشاهده جزئیات ←',
                style: TextStyle(
                  fontSize: 12,
                  color: AppTheme.snappPrimary,
                  fontWeight: FontWeight.bold,
                  fontFamily: AppTheme.persianFont,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPriorityChip(NotificationModel notification) {
    final c = notification.getPriorityColor();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        notification.getPriorityText(),
        style: TextStyle(
          color: c,
          fontSize: 10.5,
          fontWeight: FontWeight.bold,
          fontFamily: AppTheme.persianFont,
        ),
      ),
    );
  }

  IconData _getPriorityIcon(NotificationPriority priority) {
    switch (priority) {
      case NotificationPriority.low:
        return Icons.info_outline_rounded;
      case NotificationPriority.medium:
        return Icons.notifications_outlined;
      case NotificationPriority.high:
        return Icons.priority_high_rounded;
      case NotificationPriority.urgent:
        return Icons.warning_amber_rounded;
    }
  }

  void _showNotificationDetails(NotificationModel notification) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        clipBehavior: Clip.antiAlias,
        child: Container(
          constraints: const BoxConstraints(maxHeight: 580),
          color: AppTheme.surfaceCard(ctx),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppTheme.snappSecondary, AppTheme.snappPrimary],
                  ),
                ),
                child: Row(
                  children: [
                    const AppLogo(size: 24, useTransparent: true),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        notification.title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          fontFamily: AppTheme.persianFont,
                        ),
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.pop(ctx),
                      icon: const Icon(Icons.close_rounded, color: Colors.white),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (notification.imageUrl != null) ...[
                        ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.network(
                            notification.imageUrl!,
                            width: double.infinity,
                            height: 190,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) =>
                                const SizedBox.shrink(),
                          ),
                        ),
                        const SizedBox(height: 14),
                      ],
                      Text(
                        notification.message,
                        style: TextStyle(
                          fontSize: 14.5,
                          height: 1.65,
                          color: AppTheme.textPrimary(ctx),
                          fontFamily: AppTheme.persianFont,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'تاریخ: ${PersianUtils.formatJalaliDateTime(notification.createdAt)}',
                        style: TextStyle(
                          fontSize: 12,
                          color: AppTheme.textSecondary(ctx),
                          fontFamily: AppTheme.persianFont,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: const Text('متوجه شدم'),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
