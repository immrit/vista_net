import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../config/app_theme.dart';
import '../../../../models/ticket_model.dart';
import '../../../../utils/persian_utils.dart';
import '../../../../widgets/hamburger_menu.dart';
import '../../../home/presentation/screens/home_screen.dart';
import '../../../notifications/presentation/screens/notifications_screen.dart';
import '../../../profile/presentation/screens/profile_screen.dart';
import '../../../service_requests/presentation/providers/my_tickets_provider.dart';
import '../../../service_requests/presentation/screens/my_tickets_screen.dart';
import '../../../services/presentation/screens/services_screen.dart';
import '../providers/main_scaffold_provider.dart';

class MainScreen extends ConsumerWidget {
  const MainScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentIndex = ref.watch(mainTabIndexProvider).clamp(0, 4);
    final ticketsAsync = ref.watch(myTicketsProvider);
    final activeTicketsCount = ticketsAsync.valueOrNull
            ?.where(
              (t) =>
                  t.status == TicketStatus.pending ||
                  t.status == TicketStatus.processing,
            )
            .length ??
        0;

    final screens = const [
      HomeScreen(),
      ServicesScreen(),
      MyTicketsScreen(),
      NotificationsScreen(),
      ProfileScreen(),
    ];

    final dark = AppTheme.isDark(context);
    final bottomInset = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      key: ref.watch(mainScaffoldKeyProvider),
      extendBody: true,
      endDrawer: const HamburgerMenu(),
      body: IndexedStack(index: currentIndex, children: screens),
      bottomNavigationBar: Padding(
        padding: EdgeInsets.fromLTRB(14, 0, 14, bottomInset > 0 ? bottomInset : 12),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(24),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
            child: Container(
              height: 68,
              padding: const EdgeInsets.symmetric(horizontal: 6),
              decoration: BoxDecoration(
                color: dark
                    ? AppTheme.darkSurface.withValues(alpha: 0.88)
                    : Colors.white.withValues(alpha: 0.90),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: dark
                      ? AppTheme.darkBorder
                      : AppTheme.cardBorderLight.withValues(alpha: 0.9),
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: dark ? 0.35 : 0.08),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Row(
                children: [
                  _NavItem(
                    label: 'خانه',
                    icon: Icons.home_outlined,
                    activeIcon: Icons.home_rounded,
                    selected: currentIndex == 0,
                    onTap: () =>
                        ref.read(mainTabIndexProvider.notifier).state = 0,
                  ),
                  _NavItem(
                    label: 'خدمات',
                    icon: Icons.grid_view_outlined,
                    activeIcon: Icons.grid_view_rounded,
                    selected: currentIndex == 1,
                    onTap: () =>
                        ref.read(mainTabIndexProvider.notifier).state = 1,
                  ),
                  _NavItem(
                    label: 'درخواست‌ها',
                    icon: Icons.receipt_long_outlined,
                    activeIcon: Icons.receipt_long_rounded,
                    selected: currentIndex == 2,
                    badgeCount: activeTicketsCount,
                    onTap: () =>
                        ref.read(mainTabIndexProvider.notifier).state = 2,
                  ),
                  _NavItem(
                    label: 'اعلان‌ها',
                    icon: Icons.notifications_none_rounded,
                    activeIcon: Icons.notifications_rounded,
                    selected: currentIndex == 3,
                    onTap: () =>
                        ref.read(mainTabIndexProvider.notifier).state = 3,
                  ),
                  _NavItem(
                    label: 'پروفایل',
                    icon: Icons.person_outline_rounded,
                    activeIcon: Icons.person_rounded,
                    selected: currentIndex == 4,
                    onTap: () =>
                        ref.read(mainTabIndexProvider.notifier).state = 4,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final String label;
  final IconData icon;
  final IconData activeIcon;
  final bool selected;
  final int badgeCount;
  final VoidCallback onTap;

  const _NavItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.selected,
    required this.onTap,
    this.badgeCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    final activeColor = AppTheme.snappPrimary;
    final inactiveColor = AppTheme.textSecondary(context);

    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        splashColor: activeColor.withValues(alpha: 0.1),
        highlightColor: Colors.transparent,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: selected
                          ? activeColor.withValues(alpha: 0.14)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      selected ? activeIcon : icon,
                      size: 22,
                      color: selected ? activeColor : inactiveColor,
                    ),
                  ),
                  if (badgeCount > 0)
                    Positioned(
                      top: -2,
                      left: 4,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.accentRose,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: AppTheme.surfaceCard(context),
                            width: 1.5,
                          ),
                        ),
                        child: Text(
                          PersianUtils.toPersianDigits(
                            badgeCount > 9 ? '9+' : '$badgeCount',
                          ),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9,
                            fontWeight: FontWeight.bold,
                            fontFamily: AppTheme.persianFont,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 3),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontFamily: AppTheme.persianFont,
                  fontSize: 10.5,
                  fontWeight: selected ? FontWeight.bold : FontWeight.w500,
                  color: selected ? activeColor : inactiveColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
