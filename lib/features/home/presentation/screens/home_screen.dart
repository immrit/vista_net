import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shamsi_date/shamsi_date.dart';
import '../../../../config/app_theme.dart';
import '../../../../models/service_model.dart';
import '../../../../models/ticket_model.dart';
import '../../../../services/popular_services_api.dart';
import '../../../../services/service_api.dart';
import '../../../../utils/persian_utils.dart';
import '../../../../widgets/app_logo.dart';
import '../../../../widgets/service_icon.dart';
import '../../../../widgets/shimmer_loading.dart';
import '../../../../widgets/vista_ui.dart';
import '../../../admin/presentation/providers/admin_mode_provider.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../../../documents/presentation/screens/documents_screen.dart';
import '../../../main/presentation/providers/main_scaffold_provider.dart';
import '../../../service_requests/presentation/providers/my_tickets_provider.dart';
import '../../../services/presentation/providers/local_favorites_provider.dart';
import '../../../services/presentation/providers/services_provider.dart';
import '../../../tickets/presentation/screens/ticket_chat_screen.dart';
import '../../../wallet/presentation/providers/wallet_provider.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final ServiceApi _serviceApi = ServiceApi();
  final PopularServicesApi _popularServicesApi = PopularServicesApi();
  final PageController _bannerController = PageController(viewportFraction: 0.94);

  List<Service> _popularServices = [];
  List<Service> _allServices = [];
  bool _isLoadingServices = true;
  String? _servicesError;
  bool _refreshingWallet = false;
  int _bannerPage = 0;
  Timer? _bannerTimer;

  @override
  void initState() {
    super.initState();
    _loadPopularServices();
    _bannerTimer = Timer.periodic(const Duration(seconds: 5), (_) {
      if (!mounted || !_bannerController.hasClients) return;
      final next = (_bannerPage + 1) % 3;
      _bannerController.animateToPage(
        next,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _bannerTimer?.cancel();
    _bannerController.dispose();
    super.dispose();
  }

  Future<void> _loadPopularServices() async {
    try {
      if (mounted) setState(() => _servicesError = null);
      final popularServices = await _popularServicesApi.getPopularServices(
        limit: 9,
      );
      final allServices = await _serviceApi.getAllActiveServices();

      if (!mounted) return;
      setState(() {
        _popularServices = popularServices.isNotEmpty
            ? popularServices.take(9).toList()
            : allServices.take(9).toList();
        _allServices = allServices;
        _isLoadingServices = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoadingServices = false;
        _servicesError = 'خطا در دریافت لیست خدمات';
      });
    }
  }

  Future<void> _refreshWallet() async {
    if (_refreshingWallet) return;
    setState(() => _refreshingWallet = true);
    await ref.read(walletProvider.notifier).refreshBalance();
    if (mounted) setState(() => _refreshingWallet = false);
  }

  String _todayJalaliFormatted() {
    final j = Jalali.now();
    const weekdays = [
      'دوشنبه',
      'سه‌شنبه',
      'چهارشنبه',
      'پنج‌شنبه',
      'جمعه',
      'شنبه',
      'یک‌شنبه',
    ];
    const months = [
      'فروردین',
      'اردیبهشت',
      'خرداد',
      'تیر',
      'مرداد',
      'شهریور',
      'مهر',
      'آبان',
      'آذر',
      'دی',
      'بهمن',
      'اسفند',
    ];
    final weekday = weekdays[(DateTime.now().weekday - 1) % 7];
    final month = months[(j.month - 1).clamp(0, 11)];
    return '$weekday ${PersianUtils.toPersianDigits('${j.day}')} $month ${PersianUtils.toPersianDigits('${j.year}')}';
  }

  void _openQuickSearchSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _QuickSearchSheet(services: _allServices),
    );
  }

  void _showTopUpDialog() {
    final amountController = TextEditingController();
    int? selectedAmount;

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
                'افزایش موجودی کیف پول',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  fontFamily: AppTheme.persianFont,
                  color: AppTheme.snappPrimary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                'مبلغ مورد نظر را انتخاب یا وارد کنید',
                style: TextStyle(
                  fontSize: 13,
                  color: AppTheme.textSecondary(ctx),
                  fontFamily: AppTheme.persianFont,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                alignment: WrapAlignment.center,
                children: [50000, 100000, 200000, 500000].map((amount) {
                  final isSelected = selectedAmount == amount;
                  final formatted = PersianUtils.formatToman(amount);
                  return GestureDetector(
                    onTap: () {
                      setModalState(() {
                        selectedAmount = amount;
                        amountController.text = amount.toString();
                      });
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? AppTheme.snappPrimary
                            : AppTheme.surfaceSubtle(ctx),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: isSelected
                              ? AppTheme.snappPrimary
                              : AppTheme.borderSubtle(ctx),
                        ),
                      ),
                      child: Text(
                        formatted,
                        style: TextStyle(
                          color: isSelected
                              ? Colors.white
                              : AppTheme.textPrimary(ctx),
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          fontFamily: AppTheme.persianFont,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: amountController,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.bold,
                  fontFamily: AppTheme.persianFont,
                ),
                decoration: const InputDecoration(
                  hintText: 'یا مبلغ دلخواه (تومان)',
                  suffixText: 'تومان',
                ),
                onChanged: (value) {
                  setModalState(() {
                    selectedAmount = int.tryParse(
                      PersianUtils.toEnglishDigits(value),
                    );
                  });
                },
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: selectedAmount != null && selectedAmount! > 0
                    ? () {
                        Navigator.pop(ctx);
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'درخواست شارژ ${PersianUtils.formatToman(selectedAmount!)} ثبت شد؛ در حال انتقال به کیف پول...',
                            ),
                            backgroundColor: AppTheme.snappPrimary,
                          ),
                        );
                        Navigator.pushNamed(context, '/billing');
                      }
                    : null,
                child: const Text('ادامه و شارژ کیف پول'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ticketsAsync = ref.watch(myTicketsProvider);
    final favoritesState = ref.watch(localFavoritesProvider);
    final servicesState = ref.watch(servicesProvider);
    final isAdmin = ref.read(adminModeProvider.notifier).isAdmin;

    final userFavoriteServices = _allServices
        .where((s) => favoritesState.favoriteIds.contains(s.id))
        .toList();

    final bottomPad = MediaQuery.of(context).padding.bottom + 104;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: RefreshIndicator(
          color: AppTheme.snappPrimary,
          onRefresh: () async {
            await Future.wait([
              _loadPopularServices(),
              _refreshWallet(),
            ]);
            ref.invalidate(myTicketsProvider);
            await ref.read(servicesProvider.notifier).loadData();
          },
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(
              parent: BouncingScrollPhysics(),
            ),
            slivers: [
              SliverToBoxAdapter(child: _buildTopBar(context, isAdmin)),
              SliverPadding(
                padding: EdgeInsets.fromLTRB(16, 4, 16, bottomPad),
                sliver: SliverList(
                  delegate: SliverChildListDelegate([
                    StaggeredEntrance(index: 0, child: _buildHeroCard(context)),
                    const SizedBox(height: 14),
                    StaggeredEntrance(
                      index: 1,
                      child: _buildBentoActionRow(context),
                    ),
                    const SizedBox(height: 16),
                    StaggeredEntrance(
                      index: 2,
                      child: _buildTrustCarousel(context),
                    ),
                    if (servicesState.categories.isNotEmpty) ...[
                      const SizedBox(height: 22),
                      StaggeredEntrance(
                        index: 3,
                        child: VistaSectionHeader(
                          title: 'دسته‌بندی خدمات',
                          icon: Icons.category_rounded,
                          accentColor: AppTheme.accentBlue,
                          actionLabel: 'همه',
                          onAction: () {
                            ref.read(servicesProvider.notifier).selectCategory('all');
                            ref.read(mainTabIndexProvider.notifier).state = 1;
                          },
                        ),
                      ),
                      const SizedBox(height: 12),
                      _buildCategoryQuickRow(context, servicesState),
                    ],
                    const SizedBox(height: 24),
                    StaggeredEntrance(
                      index: 4,
                      child: VistaSectionHeader(
                        title: 'خدمات پرکاربرد',
                        subtitle: 'سریع‌ترین مسیر برای کارهای پرتکرار روزمره',
                        icon: Icons.grid_view_rounded,
                        accentColor: AppTheme.snappPrimary,
                        actionLabel: 'مشاهده همه',
                        onAction: () {
                          ref.read(servicesProvider.notifier).selectCategory('all');
                          ref.read(mainTabIndexProvider.notifier).state = 1;
                        },
                      ),
                    ),
                    const SizedBox(height: 14),
                    _buildServicesGrid(context),
                    if (userFavoriteServices.isNotEmpty) ...[
                      const SizedBox(height: 26),
                      const VistaSectionHeader(
                        title: 'علاقه‌مندی‌های شما',
                        icon: Icons.favorite_rounded,
                        accentColor: AppTheme.accentRose,
                      ),
                      const SizedBox(height: 12),
                      _buildUserFavoritesRow(context, userFavoriteServices),
                    ],
                    const SizedBox(height: 26),
                    VistaSectionHeader(
                      title: 'پیگیری درخواست‌ها',
                      icon: Icons.receipt_long_rounded,
                      accentColor: AppTheme.accentAmber,
                      actionLabel: 'همه درخواست‌ها',
                      onAction: () =>
                          ref.read(mainTabIndexProvider.notifier).state = 2,
                    ),
                    const SizedBox(height: 12),
                    _buildRecentTicketsOrGuide(context, ticketsAsync),
                  ]),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(BuildContext context, bool isAdmin) {
    final screenWidth = MediaQuery.of(context).size.width;
    final logoSize = (screenWidth * 0.24).clamp(76.0, 96.0);
    final dark = AppTheme.isDark(context);

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
      child: Row(
        children: [
          AppLogo(
            showTitle: true,
            size: logoSize,
            useTransparent: true,
            color: dark ? Colors.white : null,
          ),
          const Spacer(),
          if (isAdmin)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: ScaleOnTap(
                onTap: () => ref.read(adminModeProvider.notifier).switchToAdmin(),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.accentViolet.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: AppTheme.accentViolet.withValues(alpha: 0.3),
                    ),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.admin_panel_settings_rounded,
                        size: 16,
                        color: AppTheme.accentViolet,
                      ),
                      SizedBox(width: 4),
                      Text(
                        'مدیریت',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.accentViolet,
                          fontFamily: AppTheme.persianFont,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          _TopIconButton(
            icon: Icons.notifications_none_rounded,
            tooltip: 'اعلان‌ها',
            onTap: () => ref.read(mainTabIndexProvider.notifier).state = 3,
          ),
          const SizedBox(width: 8),
          _TopIconButton(
            icon: Icons.menu_rounded,
            tooltip: 'منو',
            onTap: () =>
                ref.read(mainScaffoldKeyProvider).currentState?.openEndDrawer(),
          ),
        ],
      ),
    );
  }

  Widget _buildHeroCard(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final userName = user?['full_name'] as String? ?? 'کاربر';

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            AppTheme.deepForest,
            AppTheme.snappSecondary,
            AppTheme.snappPrimary,
          ],
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
        ),
        borderRadius: BorderRadius.circular(26),
        boxShadow: [
          BoxShadow(
            color: AppTheme.snappPrimary.withValues(alpha: 0.25),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          const Positioned.fill(
            child: CustomPaint(
              painter: VistaPatternPainter(color: Color(0x16FFFFFF)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'سلام، $userName عزیز 👋',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18.5,
                              fontWeight: FontWeight.bold,
                              fontFamily: AppTheme.persianFont,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _todayJalaliFormatted(),
                            style: TextStyle(
                              color: Colors.white.withValues(alpha: 0.85),
                              fontSize: 12,
                              fontFamily: AppTheme.persianFont,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.25),
                        ),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.verified_user_rounded,
                            color: Color(0xFFA7F3D0),
                            size: 14,
                          ),
                          SizedBox(width: 4),
                          Text(
                            'کافی‌نت آنلاین',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              fontFamily: AppTheme.persianFont,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                ScaleOnTap(
                  onTap: _openQuickSearchSheet,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.96),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.search_rounded,
                          color: AppTheme.snappSecondary,
                          size: 21,
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Text(
                            'جستجوی سریع بین خدمات (خلافی، ثنا، وام، یارانه...)',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Color(0xFF6B7280),
                              fontSize: 12.5,
                              fontFamily: AppTheme.persianFont,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.snappPrimaryLight,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            'جستجو',
                            style: TextStyle(
                              color: AppTheme.snappSecondary,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              fontFamily: AppTheme.persianFont,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBentoActionRow(BuildContext context) {
    final walletState = ref.watch(walletProvider);
    final formattedBalance = PersianUtils.formatToman(walletState.balance);
    final dark = AppTheme.isDark(context);

    return Row(
      children: [
        Expanded(
          flex: 12,
          child: ScaleOnTap(
            onTap: _showTopUpDialog,
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppTheme.surfaceCard(context),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppTheme.borderSubtle(context)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: AppTheme.accentAmber.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.account_balance_wallet_rounded,
                          color: AppTheme.accentAmber,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'کیف پول',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.textSecondary(context),
                            fontFamily: AppTheme.persianFont,
                          ),
                        ),
                      ),
                      InkWell(
                        onTap: _refreshWallet,
                        borderRadius: BorderRadius.circular(8),
                        child: _refreshingWallet
                            ? const SizedBox(
                                width: 15,
                                height: 15,
                                child: CircularProgressIndicator(strokeWidth: 2),
                              )
                            : Icon(
                                Icons.refresh_rounded,
                                size: 17,
                                color: AppTheme.textSecondary(context),
                              ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    formattedBalance,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary(context),
                      fontFamily: AppTheme.persianFont,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.snappPrimary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Text(
                          '+ افزایش موجودی',
                          style: TextStyle(
                            color: AppTheme.snappPrimary,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            fontFamily: AppTheme.persianFont,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          flex: 10,
          child: ScaleOnTap(
            onTap: () => Navigator.pushNamed(context, '/support-chat'),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: dark
                      ? [const Color(0xFF132A36), const Color(0xFF172731)]
                      : [const Color(0xFFE0F2FE), const Color(0xFFECFDF5)],
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                ),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: AppTheme.accentCyan.withValues(alpha: 0.28),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(7),
                        decoration: BoxDecoration(
                          color: AppTheme.accentCyan.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.support_agent_rounded,
                          color: AppTheme.accentCyan,
                          size: 18,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        width: 8,
                        height: 8,
                        decoration: const BoxDecoration(
                          color: AppTheme.snappPrimary,
                          shape: BoxShape.circle,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'پشتیبانی آنلاین',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.textPrimary(context),
                      fontFamily: AppTheme.persianFont,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'گفتگو با کارشناس ←',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.accentCyan,
                      fontFamily: AppTheme.persianFont,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTrustCarousel(BuildContext context) {
    final slides = [
      (
        title: 'کارهای اداری از خانه، بدون صف و ترافیک',
        subtitle: 'ثبت درخواست در کمتر از ۲ دقیقه با راهنمای گام‌به‌گام',
        icon: Icons.bolt_rounded,
        colors: const [Color(0xFF059669), Color(0xFF0EA5E9)],
        onTap: () => ref.read(mainTabIndexProvider.notifier).state = 1,
      ),
      (
        title: 'گاوصندوق امن مدارک شما',
        subtitle: 'اسناد را یک‌بار ذخیره کنید و در تمام سفارش‌ها استفاده نمایید',
        icon: Icons.folder_special_rounded,
        colors: const [Color(0xFF7C3AED), Color(0xFF3B82F6)],
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const DocumentsScreen()),
        ),
      ),
      (
        title: 'پیگیری زنده و چت مستقیم روی هر سفارش',
        subtitle: 'از ثبت درخواست تا دریافت فایل نهایی کنار شما هستیم',
        icon: Icons.verified_rounded,
        colors: const [Color(0xFFD97706), Color(0xFFEA580C)],
        onTap: () => ref.read(mainTabIndexProvider.notifier).state = 2,
      ),
    ];

    return Column(
      children: [
        SizedBox(
          height: 98,
          child: PageView.builder(
            controller: _bannerController,
            itemCount: slides.length,
            onPageChanged: (i) => setState(() => _bannerPage = i),
            itemBuilder: (context, index) {
              final slide = slides[index];
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: ScaleOnTap(
                  onTap: slide.onTap,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: slide.colors,
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                      ),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.2),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(slide.icon, color: Colors.white, size: 26),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                slide.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.bold,
                                  fontFamily: AppTheme.persianFont,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                slide.subtitle,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.9),
                                  fontSize: 11.5,
                                  fontFamily: AppTheme.persianFont,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.arrow_back_ios_new_rounded,
                          color: Colors.white.withValues(alpha: 0.85),
                          size: 16,
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(slides.length, (i) {
            final active = i == _bannerPage;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              margin: const EdgeInsets.symmetric(horizontal: 3),
              width: active ? 20 : 6,
              height: 6,
              decoration: BoxDecoration(
                color: active
                    ? AppTheme.snappPrimary
                    : AppTheme.borderSubtle(context),
                borderRadius: BorderRadius.circular(6),
              ),
            );
          }),
        ),
      ],
    );
  }

  Widget _buildCategoryQuickRow(BuildContext context, ServicesState state) {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: state.categories.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final cat = state.categories[index];
          final accent = AppTheme.categoryAccent(index, cat.title);
          return ScaleOnTap(
            onTap: () {
              ref.read(servicesProvider.notifier).selectCategory(cat.id);
              ref.read(mainTabIndexProvider.notifier).state = 1;
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: AppTheme.surfaceCard(context),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: accent.withValues(alpha: 0.3)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: accent,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    cat.title,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textPrimary(context),
                      fontFamily: AppTheme.persianFont,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildServicesGrid(BuildContext context) {
    if (_isLoadingServices) {
      return GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: 6,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          childAspectRatio: 0.78,
        ),
        itemBuilder: (_, __) => ShimmerLoading.rectangular(
          height: 130,
          shapeBorder: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      );
    }

    if (_servicesError != null) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: AppTheme.surfaceCard(context),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppTheme.borderSubtle(context)),
        ),
        child: Column(
          children: [
            Text(
              _servicesError!,
              style: const TextStyle(
                color: AppTheme.errorColor,
                fontFamily: AppTheme.persianFont,
              ),
            ),
            const SizedBox(height: 10),
            ElevatedButton.icon(
              onPressed: _loadPopularServices,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('تلاش مجدد'),
            ),
          ],
        ),
      );
    }

    if (_popularServices.isEmpty) {
      return const VistaEmptyState(
        icon: Icons.grid_view_rounded,
        title: 'خدمتی ثبت نشده است',
        subtitle: 'لطفاً کمی بعد دوباره بررسی کنید.',
      );
    }

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: _popularServices.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: 0.74,
      ),
      itemBuilder: (context, index) {
        final service = _popularServices[index];
        final accent = AppTheme.categoryAccent(index, service.title);
        return _HomeServiceCard(
          service: service,
          accent: accent,
          onTap: () {
            Navigator.pushNamed(context, '/service-form', arguments: service);
          },
        );
      },
    );
  }

  Widget _buildUserFavoritesRow(
    BuildContext context,
    List<Service> userFavoriteServices,
  ) {
    return SizedBox(
      height: 126,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: userFavoriteServices.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final service = userFavoriteServices[index];
          return SizedBox(
            width: 112,
            child: _HomeServiceCard(
              service: service,
              accent: AppTheme.accentRose,
              showFavoriteBadge: true,
              onTap: () {
                Navigator.pushNamed(
                  context,
                  '/service-form',
                  arguments: service,
                );
              },
              onLongPress: () {
                ref
                    .read(localFavoritesProvider.notifier)
                    .removeFavorite(service.id);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('از علاقه‌مندی‌ها حذف شد'),
                    duration: Duration(seconds: 1),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildRecentTicketsOrGuide(
    BuildContext context,
    AsyncValue<List<TicketModel>> ticketsAsync,
  ) {
    return ticketsAsync.when(
      data: (tickets) {
        if (tickets.isEmpty) {
          return _buildThreeStepGuide(context);
        }

        final recentTickets = tickets.take(5).toList();
        return SizedBox(
          height: 138,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: recentTickets.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final ticket = recentTickets[index];
              final statusColor = _getTicketStatusColor(ticket.status);

              return ScaleOnTap(
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => TicketChatScreen(
                        ticketId: ticket.id,
                        ticketTitle: ticket.title,
                      ),
                    ),
                  );
                },
                child: Container(
                  width: 265,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceCard(context),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: AppTheme.borderSubtle(context)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: statusColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              ticket.getStatusText(),
                              style: TextStyle(
                                color: statusColor,
                                fontSize: 10.5,
                                fontWeight: FontWeight.bold,
                                fontFamily: AppTheme.persianFont,
                              ),
                            ),
                          ),
                          Text(
                            '#${PersianUtils.toPersianDigits(ticket.displayCode)}',
                            style: TextStyle(
                              color: AppTheme.textSecondary(context),
                              fontSize: 11.5,
                              fontFamily: AppTheme.persianFont,
                            ),
                          ),
                        ],
                      ),
                      Text(
                        ticket.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: AppTheme.textPrimary(context),
                          fontFamily: AppTheme.persianFont,
                        ),
                      ),
                      Row(
                        children: [
                          Icon(
                            Icons.calendar_today_rounded,
                            size: 13,
                            color: AppTheme.textSecondary(context),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            PersianUtils.formatJalaliDate(ticket.createdAt),
                            style: TextStyle(
                              fontSize: 11,
                              color: AppTheme.textSecondary(context),
                              fontFamily: AppTheme.persianFont,
                            ),
                          ),
                          const Spacer(),
                          Text(
                            'مشاهده گفتگو ←',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.snappPrimary,
                              fontFamily: AppTheme.persianFont,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        );
      },
      loading: () => ShimmerLoading.rectangular(
        height: 120,
        shapeBorder: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
        ),
      ),
      error: (e, s) => Text(
        'خطا در دریافت درخواست‌ها',
        style: TextStyle(
          color: AppTheme.textSecondary(context),
          fontFamily: AppTheme.persianFont,
        ),
      ),
    );
  }

  Widget _buildThreeStepGuide(BuildContext context) {
    const steps = [
      ('۱', 'انتخاب خدمت', Icons.touch_app_rounded, AppTheme.snappPrimary),
      ('۲', 'تکمیل مدارک', Icons.upload_file_rounded, AppTheme.accentBlue),
      ('۳', 'تحویل آنلاین', Icons.task_alt_rounded, AppTheme.accentAmber),
    ];

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surfaceCard(context),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.borderSubtle(context)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'هنوز درخواستی ثبت نکرده‌اید',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary(context),
                  fontFamily: AppTheme.persianFont,
                ),
              ),
              const Spacer(),
              TextButton(
                onPressed: () =>
                    ref.read(mainTabIndexProvider.notifier).state = 1,
                style: TextButton.styleFrom(
                  padding: EdgeInsets.zero,
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                child: const Text('شروع ثبت سفارش'),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: steps.map((item) {
              return Expanded(
                child: Column(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: item.$4.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(item.$3, color: item.$4, size: 20),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${item.$1}. ${item.$2}',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.textPrimary(context),
                        fontFamily: AppTheme.persianFont,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Color _getTicketStatusColor(TicketStatus status) {
    switch (status) {
      case TicketStatus.pending:
        return AppTheme.accentAmber;
      case TicketStatus.processing:
        return AppTheme.accentBlue;
      case TicketStatus.completed:
        return AppTheme.snappPrimary;
      case TicketStatus.rejected:
        return AppTheme.accentRose;
      case TicketStatus.cancelled:
        return AppTheme.snappGray;
    }
  }
}

class _TopIconButton extends StatelessWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  const _TopIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.surfaceCard(context),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: AppTheme.borderSubtle(context)),
      ),
      child: IconButton(
        icon: Icon(icon, color: AppTheme.textPrimary(context), size: 22),
        onPressed: onTap,
        tooltip: tooltip,
        constraints: const BoxConstraints(minWidth: 42, minHeight: 42),
        padding: EdgeInsets.zero,
      ),
    );
  }
}

class _HomeServiceCard extends StatelessWidget {
  final Service service;
  final Color accent;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final bool showFavoriteBadge;

  const _HomeServiceCard({
    required this.service,
    required this.accent,
    required this.onTap,
    this.onLongPress,
    this.showFavoriteBadge = false,
  });

  @override
  Widget build(BuildContext context) {
    final badgeText = service.isPaidService && service.effectiveCost > 0
        ? PersianUtils.formatToman(service.effectiveCost)
        : '${PersianUtils.toPersianDigits('${service.processingTimeDays}')} روزه';

    return ScaleOnTap(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Container(
        padding: const EdgeInsets.fromLTRB(8, 10, 8, 8),
        decoration: BoxDecoration(
          color: AppTheme.surfaceCard(context),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppTheme.borderSubtle(context)),
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                ServiceIcon(
                  imageUrl: service.imageUrl,
                  iconName: service.icon,
                  iconColor: accent,
                  containerSize: 58,
                  size: 27,
                  borderRadius: 16,
                  isNew: false,
                ),
                const SizedBox(height: 6),
                Text(
                  service.title,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    height: 1.3,
                    fontWeight: FontWeight.w600,
                    color: AppTheme.textPrimary(context),
                    fontFamily: AppTheme.persianFont,
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceSubtle(context),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    badgeText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w600,
                      color: AppTheme.textSecondary(context),
                      fontFamily: AppTheme.persianFont,
                    ),
                  ),
                ),
              ],
            ),
            if (showFavoriteBadge)
              Positioned(
                top: -4,
                right: -4,
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceCard(context),
                    shape: BoxShape.circle,
                    border: Border.all(color: AppTheme.borderSubtle(context)),
                  ),
                  child: const Icon(
                    Icons.favorite,
                    color: AppTheme.accentRose,
                    size: 11,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _QuickSearchSheet extends StatefulWidget {
  final List<Service> services;

  const _QuickSearchSheet({required this.services});

  @override
  State<_QuickSearchSheet> createState() => _QuickSearchSheetState();
}

class _QuickSearchSheetState extends State<_QuickSearchSheet> {
  final _controller = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final filtered = q.isEmpty
        ? widget.services.take(12).toList()
        : widget.services
            .where(
              (s) =>
                  s.title.toLowerCase().contains(q) ||
                  s.description.toLowerCase().contains(q),
            )
            .toList();

    return DraggableScrollableSheet(
      initialChildSize: 0.85,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (ctx, scrollController) => Container(
        decoration: BoxDecoration(
          color: AppTheme.surfaceCard(ctx),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: Column(
          children: [
            const SizedBox(height: 12),
            Container(
              width: 42,
              height: 4,
              decoration: BoxDecoration(
                color: AppTheme.borderSubtle(ctx),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
              child: TextField(
                controller: _controller,
                autofocus: true,
                onChanged: (v) => setState(() => _query = v),
                decoration: InputDecoration(
                  hintText: 'نام خدمت را بنویسید (مثلاً خلافی، ثنا، یارانه...)',
                  prefixIcon: const Icon(
                    Icons.search_rounded,
                    color: AppTheme.snappPrimary,
                  ),
                  suffixIcon: _query.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () {
                            _controller.clear();
                            setState(() => _query = '');
                          },
                        )
                      : null,
                ),
              ),
            ),
            Expanded(
              child: filtered.isEmpty
                  ? const VistaEmptyState(
                      icon: Icons.search_off_rounded,
                      title: 'خدمتی پیدا نشد',
                      subtitle: 'عبارت دیگری را امتحان کنید یا از دسته‌بندی‌ها ببینید.',
                    )
                  : ListView.separated(
                      controller: scrollController,
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                      itemCount: filtered.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (ctx, idx) {
                        final service = filtered[idx];
                        return ListTile(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                            side: BorderSide(color: AppTheme.borderSubtle(ctx)),
                          ),
                          tileColor: AppTheme.surfaceSubtle(ctx).withValues(alpha: 0.45),
                          leading: ServiceIcon(
                            imageUrl: service.imageUrl,
                            iconName: service.icon,
                            containerSize: 46,
                            size: 22,
                            borderRadius: 12,
                          ),
                          title: Text(
                            service.title,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 13.5,
                              fontFamily: AppTheme.persianFont,
                            ),
                          ),
                          subtitle: service.description.isNotEmpty
                              ? Text(
                                  service.description,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontFamily: AppTheme.persianFont,
                                  ),
                                )
                              : null,
                          trailing: const Icon(Icons.chevron_left_rounded),
                          onTap: () {
                            Navigator.pop(ctx);
                            Navigator.pushNamed(
                              context,
                              '/service-form',
                              arguments: service,
                            );
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
