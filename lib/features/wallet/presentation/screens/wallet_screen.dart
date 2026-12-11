import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../config/app_theme.dart';
import '../../../../utils/persian_utils.dart';
import '../../../../widgets/shimmer_loading.dart';
import '../../../../widgets/vista_ui.dart';
import '../../../auth/presentation/providers/auth_provider.dart';
import '../providers/wallet_provider.dart';

class BillingScreen extends ConsumerStatefulWidget {
  const BillingScreen({super.key});

  @override
  ConsumerState<BillingScreen> createState() => _BillingScreenState();
}

class _BillingScreenState extends ConsumerState<BillingScreen> {
  List<Map<String, dynamic>> _transactions = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadWalletData();
  }

  Future<void> _loadWalletData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      await ref.read(walletProvider.notifier).refreshBalance();
      final userId = ref.read(authProvider).userId ?? '';
      final list = await ref
          .read(walletRepositoryProvider)
          .getTransactions(userId);
      if (mounted) {
        setState(() {
          _transactions = list;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = 'خطا در دریافت اطلاعات کیف پول: $e';
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final walletState = ref.watch(walletProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('کیف پول و تراکنش‌ها'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: _loadWalletData,
            tooltip: 'بروزرسانی',
          ),
        ],
      ),
      body: RefreshIndicator(
        color: AppTheme.snappPrimary,
        onRefresh: _loadWalletData,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          children: [
            Container(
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
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.snappPrimary.withValues(alpha: 0.25),
                    blurRadius: 18,
                    offset: const Offset(0, 8),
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
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'موجودی فعلی کیف پول',
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.85),
                            fontSize: 13,
                            fontFamily: AppTheme.persianFont,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          PersianUtils.formatToman(walletState.balance),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                            fontFamily: AppTheme.persianFont,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.support_agent_rounded,
                                color: Colors.white,
                                size: 20,
                              ),
                              const SizedBox(width: 10),
                              const Expanded(
                                child: Text(
                                  'برای شارژ سریع کیف پول با پشتیبانی گفتگو کنید.',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    height: 1.4,
                                    fontFamily: AppTheme.persianFont,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              ElevatedButton(
                                onPressed: () => Navigator.pushNamed(
                                  context,
                                  '/support-chat',
                                ),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  foregroundColor: AppTheme.snappSecondary,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 8,
                                  ),
                                  minimumSize: Size.zero,
                                  textStyle: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    fontFamily: AppTheme.persianFont,
                                  ),
                                ),
                                child: const Text('پشتیبانی'),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            const VistaSectionHeader(
              title: 'تاریخچه تراکنش‌ها',
              icon: Icons.receipt_long_rounded,
              accentColor: AppTheme.accentAmber,
            ),
            const SizedBox(height: 12),
            if (_isLoading)
              Column(
                children: List.generate(
                  3,
                  (_) => const Padding(
                    padding: EdgeInsets.only(bottom: 10),
                    child: ShimmerLoading.rectangular(height: 76),
                  ),
                ),
              )
            else if (_error != null)
              VistaEmptyState(
                icon: Icons.error_outline_rounded,
                title: 'خطا در دریافت تراکنش‌ها',
                subtitle: _error!,
                accentColor: AppTheme.errorColor,
                actionLabel: 'تلاش مجدد',
                onAction: _loadWalletData,
              )
            else if (_transactions.isEmpty)
              const VistaEmptyState(
                icon: Icons.receipt_long_rounded,
                title: 'هنوز تراکنشی ثبت نشده است',
                subtitle: 'پس از شارژ یا پرداخت سفارش، جزئیات اینجا نمایش داده می‌شود.',
              )
            else
              ..._transactions.map(_buildTransactionTile),
          ],
        ),
      ),
    );
  }

  Widget _buildTransactionTile(Map<String, dynamic> tx) {
    final type = (tx['type'] ?? '').toString();
    final isCredit = type == 'deposit' || type == 'refund';
    final amount = (tx['amount'] as num?)?.toDouble() ?? 0;
    final desc = (tx['description'] ?? '').toString();
    final createdAt = DateTime.tryParse((tx['created_at'] ?? '').toString());
    final dateStr =
        createdAt != null ? PersianUtils.formatJalaliDateTime(createdAt) : '';
    final color = isCredit ? AppTheme.snappPrimary : AppTheme.accentRose;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppTheme.surfaceCard(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderSubtle(context)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              isCredit
                  ? Icons.arrow_downward_rounded
                  : Icons.arrow_upward_rounded,
              color: color,
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  desc.isNotEmpty
                      ? desc
                      : (isCredit ? 'واریز / بازگشت وجه' : 'پرداخت'),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13.5,
                    color: AppTheme.textPrimary(context),
                    fontFamily: AppTheme.persianFont,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  dateStr,
                  style: TextStyle(
                    fontSize: 11,
                    color: AppTheme.textSecondary(context),
                    fontFamily: AppTheme.persianFont,
                  ),
                ),
              ],
            ),
          ),
          Text(
            '${isCredit ? '+' : '-'} ${PersianUtils.formatToman(amount)}',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: color,
              fontSize: 13,
              fontFamily: AppTheme.persianFont,
            ),
          ),
        ],
      ),
    );
  }
}
