import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../config/app_theme.dart';
import '../../../../models/ticket_model.dart';
import '../../../../utils/persian_utils.dart';
import '../../../../widgets/vista_ui.dart';
import '../../../admin/presentation/providers/admin_mode_provider.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../documents/presentation/screens/documents_screen.dart';
import '../../../main/presentation/providers/main_scaffold_provider.dart';
import '../../../service_requests/presentation/providers/my_tickets_provider.dart';
import '../../../support/presentation/screens/feedback_screen.dart';
import '../../../wallet/presentation/providers/wallet_provider.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  Future<void> _signOut() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('خروج از حساب'),
        content: const Text('آیا مطمئن هستید که می‌خواهید خارج شوید؟'),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('انصراف'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppTheme.accentRose,
              foregroundColor: Colors.white,
            ),
            child: const Text('بله، خروج'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await ref.read(authProvider.notifier).signOut();
      ref.invalidate(myTicketsProvider);
      ref.invalidate(walletProvider);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final walletState = ref.watch(walletProvider);
    final ticketsAsync = ref.watch(myTicketsProvider);
    final isAdmin = ref.read(adminModeProvider.notifier).isAdmin;

    final rawPhone = (user?['phone_number'] ?? '').toString();
    final phoneDisplay = rawPhone.isEmpty
        ? 'بدون شماره'
        : PersianUtils.toPersianDigits(rawPhone);
    final name = user?['full_name'] as String? ?? 'کاربر';

    final activeTicketsCount = ticketsAsync.value
            ?.where(
              (t) =>
                  t.status != TicketStatus.completed &&
                  t.status != TicketStatus.cancelled,
            )
            .length ??
        0;

    final formattedBalance = PersianUtils.formatToman(
      walletState.balance,
      withSuffix: false,
    );
    final bottomPad = MediaQuery.of(context).padding.bottom + 104;

    return Scaffold(
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverAppBar(
            expandedHeight: 280,
            pinned: true,
            stretch: true,
            backgroundColor: AppTheme.snappSecondary,
            elevation: 0,
            leading: const SizedBox.shrink(),
            actions: [
              Container(
                margin: const EdgeInsets.only(left: 14),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: IconButton(
                  icon: const Icon(
                    Icons.menu_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                  onPressed: () => ref
                      .read(mainScaffoldKeyProvider)
                      .currentState
                      ?.openEndDrawer(),
                ),
              ),
            ],
            title: const Text(
              'پروفایل کاربری',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
                fontFamily: AppTheme.persianFont,
              ),
            ),
            centerTitle: true,
            flexibleSpace: FlexibleSpaceBar(
              stretchModes: const [
                StretchMode.zoomBackground,
                StretchMode.blurBackground,
              ],
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      AppTheme.deepForest,
                      AppTheme.snappSecondary,
                      AppTheme.snappPrimary,
                    ],
                    begin: Alignment.topRight,
                    end: Alignment.bottomLeft,
                  ),
                ),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    const CustomPaint(
                      painter: VistaPatternPainter(color: Color(0x18FFFFFF)),
                    ),
                    SafeArea(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const SizedBox(height: 36),
                          Stack(
                            children: [
                              Container(
                                padding: const EdgeInsets.all(4),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.white,
                                  boxShadow: [
                                    BoxShadow(
                                      color:
                                          Colors.black.withValues(alpha: 0.14),
                                      blurRadius: 18,
                                      offset: const Offset(0, 8),
                                    ),
                                  ],
                                ),
                                child: const CircleAvatar(
                                  radius: 44,
                                  backgroundColor: AppTheme.snappPrimaryLight,
                                  child: Icon(
                                    Icons.person_rounded,
                                    size: 50,
                                    color: AppTheme.snappSecondary,
                                  ),
                                ),
                              ),
                              Positioned(
                                bottom: 0,
                                left: 0,
                                child: InkWell(
                                  onTap: _showEditProfileDialog,
                                  child: Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: AppTheme.snappPrimary,
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.white,
                                        width: 2.5,
                                      ),
                                    ),
                                    child: const Icon(
                                      Icons.edit_rounded,
                                      color: Colors.white,
                                      size: 16,
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Text(
                            name,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              fontFamily: AppTheme.persianFont,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: Colors.white.withValues(alpha: 0.2),
                              ),
                            ),
                            child: Directionality(
                              textDirection: rawPhone.isNotEmpty
                                  ? TextDirection.ltr
                                  : TextDirection.rtl,
                              child: Text(
                                phoneDisplay,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: Colors.white,
                                  fontFamily: AppTheme.persianFont,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: EdgeInsets.fromLTRB(16, 18, 16, bottomPad),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                Row(
                  children: [
                    _buildStatCard(
                      context,
                      title: 'درخواست‌های فعال',
                      value: PersianUtils.toPersianDigits('$activeTicketsCount'),
                      icon: Icons.receipt_long_rounded,
                      color: AppTheme.accentBlue,
                      onTap: () =>
                          ref.read(mainTabIndexProvider.notifier).state = 2,
                    ),
                    const SizedBox(width: 12),
                    _buildStatCard(
                      context,
                      title: 'موجودی کیف پول',
                      value: formattedBalance,
                      unit: 'تومان',
                      icon: Icons.account_balance_wallet_rounded,
                      color: AppTheme.accentAmber,
                      flex: 1.4,
                      onTap: () => Navigator.pushNamed(context, '/billing'),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                if (isAdmin) ...[
                  _buildMenuItem(
                    context,
                    icon: Icons.admin_panel_settings_rounded,
                    accent: AppTheme.accentViolet,
                    title: 'ورود به پنل مدیریت',
                    subtitle: 'مدیریت کاربران، سفارش‌ها و امور مالی',
                    onTap: () =>
                        ref.read(adminModeProvider.notifier).switchToAdmin(),
                  ),
                ],
                _buildMenuItem(
                  context,
                  icon: Icons.person_outline_rounded,
                  accent: AppTheme.snappPrimary,
                  title: 'ویرایش پروفایل',
                  subtitle: 'تغییر نام و کد ملی',
                  onTap: _showEditProfileDialog,
                ),
                _buildMenuItem(
                  context,
                  icon: Icons.folder_special_rounded,
                  accent: AppTheme.accentCyan,
                  title: 'کیف مدارک من (گاوصندوق)',
                  subtitle: 'ذخیره امن کارت ملی و اسناد پرکاربرد',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const DocumentsScreen()),
                  ),
                ),
                _buildMenuItem(
                  context,
                  icon: Icons.auto_awesome_rounded,
                  accent: AppTheme.accentViolet,
                  title: 'ابزارهای کاربردی ویژه',
                  subtitle: 'تشخیص بانک از شماره کارت، اعتبارسنجی کد ملی و تاریخ',
                  onTap: () =>
                      Navigator.pushNamed(context, '/special-services'),
                ),
                _buildMenuItem(
                  context,
                  icon: Icons.palette_outlined,
                  accent: AppTheme.accentBlue,
                  title: 'تنظیمات و ظاهر برنامه',
                  subtitle: 'حالت شب، اندازه متن، انیمیشن‌ها',
                  onTap: () => Navigator.pushNamed(context, '/settings'),
                ),
                _buildMenuItem(
                  context,
                  icon: Icons.support_agent_rounded,
                  accent: AppTheme.snappPrimary,
                  title: 'پشتیبانی آنلاین',
                  subtitle: 'گفتگوی مستقیم با کارشناسان ویستانت',
                  onTap: () => Navigator.pushNamed(context, '/support-chat'),
                ),
                _buildMenuItem(
                  context,
                  icon: Icons.feedback_outlined,
                  accent: AppTheme.accentAmber,
                  title: 'بازخورد و پیشنهادات',
                  subtitle: 'ارسال نظر برای بهبود ویستانت',
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const FeedbackScreen()),
                  ),
                ),
                _buildMenuItem(
                  context,
                  icon: Icons.help_outline_rounded,
                  accent: AppTheme.snappGray,
                  title: 'راهنما و سوالات متداول',
                  subtitle: 'پاسخ به پرسش‌های پرتکرار و اطلاعات تماس',
                  onTap: () => Navigator.pushNamed(context, '/help'),
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: _signOut,
                  icon: const Icon(Icons.logout_rounded),
                  label: const Text('خروج از حساب کاربری'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppTheme.accentRose,
                    side: BorderSide(
                      color: AppTheme.accentRose.withValues(alpha: 0.45),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 15),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      fontFamily: AppTheme.persianFont,
                    ),
                  ),
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  void _showEditProfileDialog() {
    final authState = ref.read(authProvider);
    final nameController =
        TextEditingController(text: authState.fullName ?? '');
    final nationalIdController =
        TextEditingController(text: authState.nationalId ?? '');
    bool isLoading = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) => Container(
          padding: EdgeInsets.fromLTRB(
            24,
            16,
            24,
            MediaQuery.of(ctx).viewInsets.bottom + 24,
          ),
          decoration: BoxDecoration(
            color: AppTheme.surfaceCard(ctx),
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppTheme.borderSubtle(ctx),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'ویرایش پروفایل',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  fontFamily: AppTheme.persianFont,
                  color: AppTheme.snappPrimary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 18),
              TextField(
                controller: nameController,
                textAlign: TextAlign.right,
                decoration: const InputDecoration(
                  labelText: 'نام و نام خانوادگی',
                  prefixIcon: Icon(Icons.person_outline_rounded),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: nationalIdController,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.right,
                decoration: const InputDecoration(
                  labelText: 'کد ملی (۱۰ رقمی، اختیاری)',
                  prefixIcon: Icon(Icons.badge_outlined),
                ),
              ),
              const SizedBox(height: 22),
              ElevatedButton(
                onPressed: isLoading
                    ? null
                    : () async {
                        final name = nameController.text.trim();
                        final nationalId = PersianUtils.toEnglishDigits(
                          nationalIdController.text.trim(),
                        );
                        if (name.isEmpty) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('نام و نام خانوادگی الزامی است'),
                            ),
                          );
                          return;
                        }
                        if (nationalId.isNotEmpty &&
                            !RegExp(r'^\d{10}$').hasMatch(nationalId)) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('کد ملی باید ۱۰ رقم باشد'),
                              backgroundColor: AppTheme.errorColor,
                            ),
                          );
                          return;
                        }
                        setModalState(() => isLoading = true);
                        try {
                          final ok = await ref
                              .read(authProvider.notifier)
                              .updateProfile(
                                fullName: name,
                                nationalId:
                                    nationalId.isNotEmpty ? nationalId : null,
                              );
                          if (!mounted) return;
                          if (ok) {
                            if (ctx.mounted) Navigator.pop(ctx);
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('پروفایل با موفقیت بروز شد'),
                                backgroundColor: AppTheme.snappPrimary,
                              ),
                            );
                          } else {
                            final err =
                                ref.read(authProvider).error ?? 'خطا در ویرایش';
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(err),
                                backgroundColor: AppTheme.errorColor,
                              ),
                            );
                          }
                        } finally {
                          if (mounted) {
                            setModalState(() => isLoading = false);
                          }
                        }
                      },
                child: isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : const Text('ذخیره تغییرات'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatCard(
    BuildContext context, {
    required String title,
    required String value,
    String? unit,
    required IconData icon,
    required Color color,
    double flex = 1,
    VoidCallback? onTap,
  }) {
    return Expanded(
      flex: (flex * 10).toInt(),
      child: ScaleOnTap(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppTheme.surfaceCard(context),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppTheme.borderSubtle(context)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 18),
              ),
              const SizedBox(height: 10),
              Text.rich(
                TextSpan(
                  children: [
                    TextSpan(
                      text: value,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textPrimary(context),
                        fontFamily: AppTheme.persianFont,
                      ),
                    ),
                    if (unit != null) ...[
                      const TextSpan(text: ' '),
                      TextSpan(
                        text: unit,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          color: AppTheme.textSecondary(context),
                          fontFamily: AppTheme.persianFont,
                        ),
                      ),
                    ],
                  ],
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                title,
                style: TextStyle(
                  fontSize: 11.5,
                  color: AppTheme.textSecondary(context),
                  fontFamily: AppTheme.persianFont,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMenuItem(
    BuildContext context, {
    required IconData icon,
    required Color accent,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ScaleOnTap(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: AppTheme.surfaceCard(context),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppTheme.borderSubtle(context)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: accent.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: accent, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 14,
                      color: AppTheme.textPrimary(context),
                      fontFamily: AppTheme.persianFont,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: AppTheme.textSecondary(context),
                      fontFamily: AppTheme.persianFont,
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_left_rounded,
              color: AppTheme.textSecondary(context),
              size: 20,
            ),
          ],
        ),
      ),
    );
  }
}
