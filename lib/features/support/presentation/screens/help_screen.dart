import 'package:flutter/material.dart';
import '../../../../config/app_theme.dart';
import '../../../../widgets/vista_ui.dart';

class HelpScreen extends StatefulWidget {
  const HelpScreen({super.key});

  @override
  State<HelpScreen> createState() => _HelpScreenState();
}

class _HelpScreenState extends State<HelpScreen> {
  String _query = '';

  static const _faqs = [
    (
      q: 'چگونه درخواست جدید ثبت کنم؟',
      a: 'از صفحه خانه یا تب خدمات، سرویس مورد نظرتان را انتخاب کنید، اطلاعات و مدارک لازم را ثبت کنید و درخواست را ارسال نمایید.',
    ),
    (
      q: 'چگونه وضعیت سفارش خود را پیگیری کنم؟',
      a: 'در تب «درخواست‌ها» وضعیت لحظه‌ای هر سفارش را می‌بینید و می‌توانید داخل چت اختصاصی همان سفارش با کارشناس گفتگو کنید.',
    ),
    (
      q: 'مدارکی که در گاوصندوق ذخیره می‌کنم امن هستند؟',
      a: 'بله؛ فایل‌های شما به صورت اختصاصی در حساب شما نگهداری می‌شوند تا هنگام ثبت خدمات بعدی نیازی به بارگذاری مجدد نباشد.',
    ),
    (
      q: 'در صورت لغو سفارش هزینه چه می‌شود؟',
      a: 'اگر سفارش پیش از انجام کار لغو شود یا نیاز به بازگشت وجه باشد، مبلغ به موجودی کیف پول شما برمی‌گردد.',
    ),
    (
      q: 'چطور با پشتیبانی صحبت کنم؟',
      a: 'از کارت پشتیبانی آنلاین در صفحه خانه یا منوی کناری می‌توانید مستقیماً با کارشناسان گفتگو کنید.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final q = _query.trim().toLowerCase();
    final filteredFaqs = q.isEmpty
        ? _faqs
        : _faqs
            .where(
              (f) =>
                  f.q.toLowerCase().contains(q) ||
                  f.a.toLowerCase().contains(q),
            )
            .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('راهنما و پشتیبانی')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          TextField(
            onChanged: (v) => setState(() => _query = v),
            decoration: const InputDecoration(
              hintText: 'جستجو در سوالات متداول...',
              prefixIcon: Icon(
                Icons.search_rounded,
                color: AppTheme.snappPrimary,
              ),
            ),
          ),
          const SizedBox(height: 20),
          const VistaSectionHeader(
            title: 'سوالات متداول',
            icon: Icons.quiz_outlined,
            accentColor: AppTheme.snappPrimary,
          ),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: AppTheme.surfaceCard(context),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.borderSubtle(context)),
            ),
            child: filteredFaqs.isEmpty
                ? const Padding(
                    padding: EdgeInsets.all(20),
                    child: Text(
                      'موردی با این عبارت یافت نشد.',
                      textAlign: TextAlign.center,
                    ),
                  )
                : Column(
                    children: [
                      for (var i = 0; i < filteredFaqs.length; i++) ...[
                        if (i > 0)
                          Divider(color: AppTheme.borderSubtle(context)),
                        ExpansionTile(
                          shape: const Border(),
                          title: Text(
                            filteredFaqs[i].q,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textPrimary(context),
                              fontFamily: AppTheme.persianFont,
                            ),
                          ),
                          children: [
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                              child: Text(
                                filteredFaqs[i].a,
                                style: TextStyle(
                                  fontSize: 13,
                                  height: 1.6,
                                  color: AppTheme.textSecondary(context),
                                  fontFamily: AppTheme.persianFont,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
          ),
          const SizedBox(height: 24),
          const VistaSectionHeader(
            title: 'راه‌های ارتباطی',
            icon: Icons.support_agent_rounded,
            accentColor: AppTheme.accentCyan,
          ),
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: AppTheme.surfaceCard(context),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.borderSubtle(context)),
            ),
            child: Column(
              children: [
                _ContactTile(
                  icon: Icons.chat_rounded,
                  accent: AppTheme.snappPrimary,
                  title: 'چت آنلاین با کارشناس',
                  subtitle: 'پاسخگویی سریع تیم پشتیبانی ویستانت',
                  onTap: () => Navigator.pushNamed(context, '/support-chat'),
                ),
                Divider(color: AppTheme.borderSubtle(context)),
                _ContactTile(
                  icon: Icons.email_outlined,
                  accent: AppTheme.accentBlue,
                  title: 'ایمیل پشتیبانی',
                  subtitle: 'support@vistanet.ir',
                  onTap: () {},
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ContactTile extends StatelessWidget {
  final IconData icon;
  final Color accent;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _ContactTile({
    required this.icon,
    required this.accent,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: Container(
        padding: const EdgeInsets.all(9),
        decoration: BoxDecoration(
          color: accent.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(11),
        ),
        child: Icon(icon, color: accent, size: 20),
      ),
      title: Text(
        title,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.bold,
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
    );
  }
}
