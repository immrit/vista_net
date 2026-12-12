import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/app_preferences_provider.dart';
import '../config/app_theme.dart';
import '../features/admin/presentation/providers/admin_mode_provider.dart';
import '../features/auth/presentation/providers/auth_provider.dart';
import '../features/main/presentation/providers/main_scaffold_provider.dart';
import '../features/service_requests/presentation/providers/my_tickets_provider.dart';
import '../features/wallet/presentation/providers/wallet_provider.dart';
import '../services/chat_service.dart';
import '../utils/persian_utils.dart';
import 'vista_ui.dart';

class HamburgerMenu extends ConsumerStatefulWidget {
  const HamburgerMenu({super.key});

  @override
  ConsumerState<HamburgerMenu> createState() => _HamburgerMenuState();
}

class _HamburgerMenuState extends ConsumerState<HamburgerMenu> {
  final ChatService _chatService = ChatService();
  int _unreadMessagesCount = 0;
  bool _refreshingWallet = false;

  @override
  void initState() {
    super.initState();
    _loadUnreadMessagesCount();
  }

  Future<void> _loadUnreadMessagesCount() async {
    try {
      final count = await _chatService.getUnreadSupportMessagesCount();
      if (mounted) {
        setState(() => _unreadMessagesCount = count);
      }
    } catch (_) {}
  }

  Future<void> _refreshWallet() async {
    if (_refreshingWallet) return;
    setState(() => _refreshingWallet = true);
    try {
      await ref.read(walletProvider.notifier).refreshBalance();
    } finally {
      if (mounted) setState(() => _refreshingWallet = false);
    }
  }

  void _selectTab(int index) {
    Navigator.pop(context);
    ref.read(mainTabIndexProvider.notifier).state = index;
  }

  void _pushRoute(String routeName) {
    Navigator.pop(context);
    Navigator.pushNamed(context, routeName);
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final walletState = ref.watch(walletProvider);
    final isAdmin = ref.read(adminModeProvider.notifier).isAdmin;
    final prefs = ref.watch(appPreferencesProvider);
    final isDark = AppTheme.isDark(context);

    final rawPhone = (user?['phone_number'] ?? '').toString();
    final phoneDisplay = rawPhone.isEmpty
        ? 'کاربر مهمان'
        : PersianUtils.toPersianDigits(rawPhone);
    final name = user?['full_name'] as String? ?? 'کاربر گرامی';
    final balance = PersianUtils.formatToman(walletState.balance);

    return Drawer(
      backgroundColor: Colors.transparent,
      elevation: 0,
      width: MediaQuery.of(context).size.width * 0.82,
      child: Container(
        decoration: BoxDecoration(
          color: AppTheme.surfaceCard(context),
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(28),
            bottomLeft: Radius.circular(28),
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: Column(
          children: [
            _buildHeader(context, name, phoneDisplay, rawPhone.isNotEmpty),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                children: [
                  _buildWalletCard(context, balance),
                  const SizedBox(height: 16),
                  if (isAdmin) ...[
                    _buildAdminBanner(context),
                    const SizedBox(height: 14),
                  ],
                  _buildMenuItem(
                    context,
                    icon: Icons.home_rounded,
                    title: 'خانه',
                    accent: AppTheme.snappPrimary,
                    onTap: () => _selectTab(0),
                  ),
                  _buildMenuItem(
                    context,
                    icon: Icons.grid_view_rounded,
                    title: 'لیست خدمات',
                    accent: AppTheme.accentCyan,
                    onTap: () => _selectTab(1),
                  ),
                  _buildMenuItem(
                    context,
                    icon: Icons.receipt_long_rounded,
                    title: 'پیگیری درخواست‌ها',
                    accent: AppTheme.accentBlue,
                    onTap: () => _selectTab(2),
                  ),
                  _buildMenuItem(
                    context,
                    icon: Icons.auto_awesome_rounded,
                    title: 'ابزارهای کاربردی ویژه',
                    accent: AppTheme.accentViolet,
                    onTap: () => _pushRoute('/special-services'),
                  ),
                  _buildMenuItem(
                    context,
                    icon: Icons.account_balance_wallet_rounded,
                    title: 'کیف پول و تراکنش‌ها',
                    accent: AppTheme.accentAmber,
                    onTap: () => _pushRoute('/billing'),
                  ),
                  _buildMenuItem(
                    context,
                    icon: Icons.support_agent_rounded,
                    title: 'پشتیبانی آنلاین',
                    accent: AppTheme.snappPrimary,
                    badge: _unreadMessagesCount > 0
                        ? PersianUtils.toPersianDigits('$_unreadMessagesCount')
                        : null,
                    onTap: () => _pushRoute('/support-chat'),
                  ),
                  _buildMenuItem(
                    context,
                    icon: Icons.help_outline_rounded,
                    title: 'راهنما و سوالات متداول',
                    accent: AppTheme.accentBlue,
                    onTap: () => _pushRoute('/help'),
                  ),
                  _buildMenuItem(
                    context,
                    icon: Icons.settings_rounded,
                    title: 'تنظیمات و ظاهر',
                    accent: AppTheme.snappGray,
                    onTap: () => _pushRoute('/settings'),
                  ),
                ],
              ),
            ),
            _buildFooter(context, prefs.themeMode == ThemeMode.dark || isDark),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(
    BuildContext context,
    String name,
    String phoneDisplay,
    bool hasPhone,
  ) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppTheme.deepForest, AppTheme.snappSecondary, AppTheme.snappPrimary],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
      ),
      child: Stack(
        children: [
          const Positioned.fill(
            child: CustomPaint(
              painter: VistaPatternPainter(color: Color(0x18FFFFFF)),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              18,
              MediaQuery.of(context).padding.top + 20,
              18,
              20,
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.7),
                      width: 2,
                    ),
                  ),
                  child: const CircleAvatar(
                    radius: 28,
                    backgroundColor: Colors.white,
                    child: Icon(
                      Icons.person_rounded,
                      size: 32,
                      color: AppTheme.snappSecondary,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: Color(0xFF4ADE80),
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontFamily: AppTheme.persianFont,
                                fontSize: 16.5,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Directionality(
                        textDirection:
                            hasPhone ? TextDirection.ltr : TextDirection.rtl,
                        child: Text(
                          phoneDisplay,
                          style: TextStyle(
                            fontFamily: AppTheme.persianFont,
                            fontSize: 12.5,
                            color: Colors.white.withValues(alpha: 0.85),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWalletCard(BuildContext context, String balance) {
    final dark = AppTheme.isDark(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: dark
            ? AppTheme.darkSurfaceElevated
            : AppTheme.snappPrimaryLight,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppTheme.snappPrimary.withValues(alpha: 0.22),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.account_balance_wallet_rounded,
                color: AppTheme.snappPrimary,
                size: 18,
              ),
              const SizedBox(width: 6),
              Text(
                'موجودی کیف پول',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: AppTheme.textSecondary(context),
                  fontFamily: AppTheme.persianFont,
                ),
              ),
              const Spacer(),
              InkWell(
                onTap: _refreshWallet,
                borderRadius: BorderRadius.circular(8),
                child: Padding(
                  padding: const EdgeInsets.all(4),
                  child: _refreshingWallet
                      ? const SizedBox(
                          width: 15,
                          height: 15,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(
                          Icons.refresh_rounded,
                          size: 17,
                          color: AppTheme.snappPrimary,
                        ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            balance,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: AppTheme.textPrimary(context),
              fontFamily: AppTheme.persianFont,
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: () => _pushRoute('/billing'),
              icon: const Icon(Icons.add_circle_outline_rounded, size: 17),
              label: const Text('مدیریت و شارژ کیف پول'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 10),
                textStyle: const TextStyle(
                  fontFamily: AppTheme.persianFont,
                  fontSize: 12.5,
                  fontWeight: FontWeight.bold,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAdminBanner(BuildContext context) {
    return InkWell(
      onTap: () {
        Navigator.pop(context);
        ref.read(adminModeProvider.notifier).switchToAdmin();
      },
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppTheme.accentViolet.withValues(alpha: 0.14),
              AppTheme.accentBlue.withValues(alpha: 0.10),
            ],
          ),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: AppTheme.accentViolet.withValues(alpha: 0.35),
          ),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.admin_panel_settings_rounded,
              color: AppTheme.accentViolet,
              size: 20,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                'ورود به پنل مدیریت',
                style: TextStyle(
                  fontFamily: AppTheme.persianFont,
                  fontSize: 13.5,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary(context),
                ),
              ),
            ),
            const Icon(
              Icons.arrow_back_ios_new_rounded,
              size: 14,
              color: AppTheme.accentViolet,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuItem(
    BuildContext context, {
    required IconData icon,
    required String title,
    required Color accent,
    required VoidCallback onTap,
    String? badge,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppTheme.surfaceSubtle(context).withValues(alpha: 0.65),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppTheme.borderSubtle(context)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 19, color: accent),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontFamily: AppTheme.persianFont,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textPrimary(context),
                    ),
                  ),
                ),
                if (badge != null)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.accentRose.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      badge,
                      style: const TextStyle(
                        fontFamily: AppTheme.persianFont,
                        fontSize: 10.5,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.accentRose,
                      ),
                    ),
                  )
                else
                  Icon(
                    Icons.chevron_left_rounded,
                    size: 18,
                    color: AppTheme.textSecondary(context),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildFooter(BuildContext context, bool isDark) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        18,
        10,
        18,
        MediaQuery.of(context).padding.bottom + 14,
      ),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: AppTheme.borderSubtle(context))),
      ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: _logout,
              borderRadius: BorderRadius.circular(10),
              child: const Padding(
                padding: EdgeInsets.symmetric(vertical: 8, horizontal: 6),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.logout_rounded,
                      size: 19,
                      color: AppTheme.accentRose,
                    ),
                    SizedBox(width: 8),
                    Text(
                      'خروج از حساب',
                      style: TextStyle(
                        fontFamily: AppTheme.persianFont,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.accentRose,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          IconButton(
            tooltip: isDark ? 'حالت روشن' : 'حالت تاریک',
            onPressed: () {
              ref.read(appPreferencesProvider.notifier).setThemeMode(
                    isDark ? ThemeMode.light : ThemeMode.dark,
                  );
            },
            icon: Icon(
              isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
              size: 20,
              color: AppTheme.snappPrimary,
            ),
          ),
          Text(
            'نسخه ۱.۰.۲',
            style: TextStyle(
              fontSize: 11,
              color: AppTheme.textSecondary(context),
              fontFamily: AppTheme.persianFont,
            ),
          ),
        ],
      ),
    );
  }

  void _logout() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text(
          'خروج از حساب',
          style: TextStyle(
            fontFamily: AppTheme.persianFont,
            fontWeight: FontWeight.bold,
          ),
        ),
        content: const Text(
          'آیا مطمئن هستید که می‌خواهید از حساب خود خارج شوید؟',
          style: TextStyle(fontFamily: AppTheme.persianFont),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('انصراف'),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              Navigator.pop(context);
              await ref.read(authProvider.notifier).signOut();
              ref.invalidate(myTicketsProvider);
              ref.invalidate(walletProvider);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.accentRose,
              foregroundColor: Colors.white,
            ),
            child: const Text('بله، خروج'),
          ),
        ],
      ),
    );
  }
}
