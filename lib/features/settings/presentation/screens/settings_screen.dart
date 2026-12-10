import 'package:flutter/material.dart';
import '../../../../config/app_theme.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.snappLightGray,
      appBar: AppBar(
        title: const Text('تنظیمات'),
        backgroundColor: AppTheme.snappPrimary,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildSettingsSection(
            title: 'حساب کاربری',
            items: [
              _buildSettingsItem(
                icon: Icons.person_rounded,
                title: 'اطلاعات شخصی',
                subtitle: 'ویرایش نام، کد ملی و مشخصات',
                onTap: () => Navigator.pushNamed(context, '/profile'),
              ),
              _buildSettingsItem(
                icon: Icons.folder_special_rounded,
                title: 'کیف مدارک (گاوصندوق)',
                subtitle: 'مدیریت اسناد بارگذاری شده',
                onTap: () => Navigator.pushNamed(context, '/profile'),
              ),
            ],
          ),
          const SizedBox(height: 24),
          _buildSettingsSection(
            title: 'اعلان‌ها و پشتیبانی',
            items: [
              _buildSettingsItem(
                icon: Icons.notifications_rounded,
                title: 'اعلان‌های اپلیکیشن',
                subtitle: 'مشاهده اطلاعیه‌ها و خبرها',
                onTap: () => Navigator.pushNamed(context, '/notifications'),
              ),
              _buildSettingsItem(
                icon: Icons.support_agent_rounded,
                title: 'پشتیبانی آنلاین',
                subtitle: 'گفتگو با کارشناسان کافینت',
                onTap: () => Navigator.pushNamed(context, '/support-chat'),
              ),
            ],
          ),
          const SizedBox(height: 24),
          _buildSettingsSection(
            title: 'عمومی',
            items: [
              _buildSettingsItem(
                icon: Icons.language_rounded,
                title: 'زبان و تقویم',
                subtitle: 'فارسی • هجری شمسی',
                onTap: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('زبان فارسی و تقویم شمسی فعال است'),
                    ),
                  );
                },
              ),
              _buildSettingsItem(
                icon: Icons.info_outline_rounded,
                title: 'درباره ویستانت',
                subtitle: 'نسخه ۱.۰.۲',
                onTap: () => Navigator.pushNamed(context, '/help'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSettingsSection({
    required String title,
    required List<Widget> items,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: AppTheme.snappDark,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(children: items),
        ),
      ],
    );
  }

  Widget _buildSettingsItem({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppTheme.snappPrimary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(icon, color: AppTheme.snappPrimary, size: 20),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppTheme.snappDark,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppTheme.snappGray,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.arrow_forward_ios_rounded,
                color: AppTheme.snappGray,
                size: 16,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
