import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../config/app_preferences_provider.dart';
import '../../../../config/app_theme.dart';
import '../../../../widgets/vista_ui.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(appPreferencesProvider);
    final notifier = ref.read(appPreferencesProvider.notifier);

    return Scaffold(
      appBar: AppBar(
        title: const Text('تنظیمات و ظاهر'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 32),
        children: [
          const VistaSectionHeader(
            title: 'ظاهر و نمایش',
            icon: Icons.palette_outlined,
            accentColor: AppTheme.snappPrimary,
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.surfaceCard(context),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppTheme.borderSubtle(context)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'پوسته برنامه',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14.5,
                    color: AppTheme.textPrimary(context),
                    fontFamily: AppTheme.persianFont,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _ThemeChoiceChip(
                      label: 'روشن',
                      icon: Icons.light_mode_rounded,
                      selected: prefs.themeMode == ThemeMode.light,
                      onTap: () => notifier.setThemeMode(ThemeMode.light),
                    ),
                    const SizedBox(width: 8),
                    _ThemeChoiceChip(
                      label: 'تاریک',
                      icon: Icons.dark_mode_rounded,
                      selected: prefs.themeMode == ThemeMode.dark,
                      onTap: () => notifier.setThemeMode(ThemeMode.dark),
                    ),
                    const SizedBox(width: 8),
                    _ThemeChoiceChip(
                      label: 'سیستم',
                      icon: Icons.brightness_auto_rounded,
                      selected: prefs.themeMode == ThemeMode.system,
                      onTap: () => notifier.setThemeMode(ThemeMode.system),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Divider(color: AppTheme.borderSubtle(context)),
                const SizedBox(height: 16),
                Text(
                  'اندازه نوشته‌ها',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14.5,
                    color: AppTheme.textPrimary(context),
                    fontFamily: AppTheme.persianFont,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    _ThemeChoiceChip(
                      label: 'ریز',
                      selected: (prefs.textScale - 0.90).abs() < 0.04,
                      onTap: () => notifier.setTextScale(0.90),
                    ),
                    const SizedBox(width: 8),
                    _ThemeChoiceChip(
                      label: 'معمولی',
                      selected: (prefs.textScale - 1.0).abs() < 0.04,
                      onTap: () => notifier.setTextScale(1.0),
                    ),
                    const SizedBox(width: 8),
                    _ThemeChoiceChip(
                      label: 'بزرگ',
                      selected: (prefs.textScale - 1.12).abs() < 0.04,
                      onTap: () => notifier.setTextScale(1.12),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Divider(color: AppTheme.borderSubtle(context)),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    'انیمیشن‌های رابط کاربری',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 14,
                      color: AppTheme.textPrimary(context),
                      fontFamily: AppTheme.persianFont,
                    ),
                  ),
                  subtitle: Text(
                    'حرکت نرم کارت‌ها و واکنش لمس',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppTheme.textSecondary(context),
                      fontFamily: AppTheme.persianFont,
                    ),
                  ),
                  value: prefs.animationsEnabled,
                  activeThumbColor: Colors.white,
                  activeTrackColor: AppTheme.snappPrimary,
                  onChanged: notifier.setAnimationsEnabled,
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          const VistaSectionHeader(
            title: 'پشتیبانی و راهنما',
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
                _SettingsNavTile(
                  icon: Icons.support_agent_rounded,
                  accent: AppTheme.accentCyan,
                  title: 'پشتیبانی آنلاین',
                  subtitle: 'گفتگوی مستقیم با کارشناسان ویستانت',
                  onTap: () => Navigator.pushNamed(context, '/support-chat'),
                ),
                Divider(color: AppTheme.borderSubtle(context)),
                _SettingsNavTile(
                  icon: Icons.help_outline_rounded,
                  accent: AppTheme.accentBlue,
                  title: 'راهنما و سوالات متداول',
                  subtitle: 'پاسخ به سوالات رایج و راه‌های تماس',
                  onTap: () => Navigator.pushNamed(context, '/help'),
                ),
                Divider(color: AppTheme.borderSubtle(context)),
                _SettingsNavTile(
                  icon: Icons.info_outline_rounded,
                  accent: AppTheme.snappPrimary,
                  title: 'درباره ویستانت',
                  subtitle: 'نسخه ۱.۰.۲ • تقویم هجری شمسی فعال',
                  onTap: () => Navigator.pushNamed(context, '/help'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ThemeChoiceChip extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;

  const _ThemeChoiceChip({
    required this.label,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(vertical: 10),
          decoration: BoxDecoration(
            color: selected
                ? AppTheme.snappPrimary
                : AppTheme.surfaceSubtle(context),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected
                  ? AppTheme.snappPrimary
                  : AppTheme.borderSubtle(context),
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 16,
                  color: selected ? Colors.white : AppTheme.textSecondary(context),
                ),
                const SizedBox(width: 5),
              ],
              Text(
                label,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.bold,
                  color: selected ? Colors.white : AppTheme.textPrimary(context),
                  fontFamily: AppTheme.persianFont,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SettingsNavTile extends StatelessWidget {
  final IconData icon;
  final Color accent;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _SettingsNavTile({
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
