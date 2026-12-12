import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../config/app_theme.dart';
import '../../../../services/api_client.dart';
import '../../../../utils/persian_utils.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../service_requests/presentation/providers/my_tickets_provider.dart';
import '../../../wallet/presentation/providers/wallet_provider.dart';
import 'admin_support_screen.dart';

class AdminDashboardScreen extends ConsumerStatefulWidget {
  final ValueChanged<int>? onSelectTab;

  const AdminDashboardScreen({super.key, this.onSelectTab});

  @override
  ConsumerState<AdminDashboardScreen> createState() =>
      _AdminDashboardScreenState();
}

class _AdminDashboardScreenState extends ConsumerState<AdminDashboardScreen> {
  int _totalTickets = 0;
  int _openTickets = 0;
  int _todayTickets = 0;
  int _unreadSupport = 0;
  int _activeUsers = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    try {
      final res = await ApiClient().get('admin/dashboard');
      if (mounted) {
        setState(() {
          _totalTickets = (res['total_tickets'] as num?)?.toInt() ?? 0;
          _openTickets =
              (res['open_tickets'] as num?)?.toInt() ??
              (res['pending_tickets'] as num?)?.toInt() ??
              0;
          _todayTickets = (res['today_tickets'] as num?)?.toInt() ?? 0;
          _unreadSupport = (res['unread_support'] as num?)?.toInt() ?? 0;
          _activeUsers = (res['active_users'] as num?)?.toInt() ?? 0;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading stats: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('داشبورد مدیریت'),
        centerTitle: true,
        backgroundColor: AppTheme.snappPrimary,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await ref.read(authProvider.notifier).signOut();
              ref.invalidate(myTicketsProvider);
              ref.invalidate(walletProvider);
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadStats,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                physics: const AlwaysScrollableScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'خلاصه وضعیت',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Vazir',
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        _buildStatCard(
                          'کل تیکت‌ها',
                          _totalTickets,
                          Icons.folder_copy_outlined,
                          Colors.blue,
                          Colors.lightBlueAccent,
                        ),
                        const SizedBox(width: 16),
                        _buildStatCard(
                          'تیکت‌های باز',
                          _openTickets,
                          Icons.access_time_filled,
                          Colors.orange,
                          Colors.orangeAccent,
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        _buildStatCard(
                          'تیکت‌های امروز',
                          _todayTickets,
                          Icons.today,
                          Colors.purple,
                          Colors.purpleAccent,
                        ),
                        const SizedBox(width: 16),
                        _buildStatCard(
                          'کاربران فعال',
                          _activeUsers,
                          Icons.people_outline,
                          Colors.teal,
                          Colors.tealAccent,
                        ),
                      ],
                    ),

                    const SizedBox(height: 32),
                    const Text(
                      'دسترسی سریع',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        fontFamily: 'Vazir',
                      ),
                    ),
                    const SizedBox(height: 16),

                    _buildQuickAction(
                      'مدیریت درخواست‌ها و تیکت‌ها',
                      '${PersianUtils.toPersianDigits('$_openTickets')} درخواست در جریان',
                      Icons.confirmation_number_outlined,
                      Colors.indigo,
                      () => widget.onSelectTab?.call(1),
                    ),
                    _buildQuickAction(
                      'پشتیبانی آنلاین کاربران',
                      _unreadSupport > 0
                          ? '${PersianUtils.toPersianDigits('$_unreadSupport')} پیام خوانده‌نشده'
                          : 'مشاهده و پاسخ به پیام‌های پشتیبانی',
                      Icons.support_agent_rounded,
                      AppTheme.snappPrimary,
                      () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const AdminSupportScreen(),
                          ),
                        );
                        _loadStats();
                      },
                    ),
                    _buildQuickAction(
                      'مدیریت کاربران',
                      'مشاهده کاربران، مدارک و کیف پول',
                      Icons.people_alt_outlined,
                      Colors.teal,
                      () => widget.onSelectTab?.call(2),
                    ),
                    _buildQuickAction(
                      'گزارشات مالی',
                      'مشاهده تراکنش‌ها و درآمدها',
                      Icons.bar_chart_rounded,
                      Colors.green,
                      () => widget.onSelectTab?.call(3),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildStatCard(
    String title,
    int value,
    IconData icon,
    Color color1,
    Color color2,
  ) {
    return Expanded(
      child: Container(
        height: 140,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [color1, color2],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: color1.withValues(alpha: 0.3),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: Colors.white, size: 24),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value.toString(),
                  style: const TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    fontFamily: 'Vazir',
                  ),
                ),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    color: Colors.white.withValues(alpha: 0.9),
                    fontWeight: FontWeight.w500,
                    fontFamily: 'Vazir',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickAction(
    String title,
    String subtitle,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: AppTheme.surfaceCard(context),
        borderRadius: BorderRadius.circular(16),
        clipBehavior: Clip.antiAlias,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: AppTheme.borderSubtle(context)),
          ),
          child: ListTile(
            onTap: onTap,
            contentPadding: const EdgeInsets.all(12),
            leading: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color),
            ),
            title: Text(
              title,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
                color: AppTheme.textPrimary(context),
                fontFamily: AppTheme.persianFont,
              ),
            ),
            subtitle: Text(
              subtitle,
              style: TextStyle(
                fontSize: 12,
                color: AppTheme.textSecondary(context),
                fontFamily: AppTheme.persianFont,
              ),
            ),
            trailing: Icon(
              Icons.chevron_left_rounded,
              color: AppTheme.textSecondary(context),
            ),
          ),
        ),
      ),
    );
  }
}
