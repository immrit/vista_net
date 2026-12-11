import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../config/app_theme.dart';
import '../../../../models/ticket_model.dart';
import '../../../../utils/persian_utils.dart';
import '../../../../widgets/shimmer_loading.dart';
import '../../../../widgets/vista_ui.dart';
import '../../../main/presentation/providers/main_scaffold_provider.dart';
import '../../../tickets/presentation/screens/ticket_chat_screen.dart';
import '../providers/my_tickets_provider.dart';

class MyTicketsScreen extends ConsumerStatefulWidget {
  const MyTicketsScreen({super.key});

  @override
  ConsumerState<MyTicketsScreen> createState() => _MyTicketsScreenState();
}

class _MyTicketsScreenState extends ConsumerState<MyTicketsScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';
  int _selectedTabIndex = 0;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ticketsAsync = ref.watch(myTicketsProvider);
    final bottomPad = MediaQuery.of(context).padding.bottom + 104;

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
              color: Theme.of(context).scaffoldBackgroundColor,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        'پیگیری درخواست‌ها',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppTheme.textPrimary(context),
                          fontFamily: AppTheme.persianFont,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        onPressed: () => ref.invalidate(myTicketsProvider),
                        icon: const Icon(Icons.refresh_rounded),
                        tooltip: 'بروزرسانی',
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: _searchController,
                    onChanged: (value) => setState(() => _searchQuery = value),
                    decoration: InputDecoration(
                      hintText: 'جستجو با عنوان یا کد پیگیری...',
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
                  const SizedBox(height: 12),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _buildTab('همه', 0),
                        _buildTab('در جریان', 1),
                        _buildTab('تکمیل شده', 2),
                        _buildTab('لغو/رد شده', 3),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ticketsAsync.when(
                data: (tickets) {
                  final filteredTickets = _filterTickets(tickets);

                  if (filteredTickets.isEmpty) {
                    return RefreshIndicator(
                      color: AppTheme.snappPrimary,
                      onRefresh: () => ref.refresh(myTicketsProvider.future),
                      child: ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        children: [
                          SizedBox(
                            height: MediaQuery.of(context).size.height * 0.5,
                            child: VistaEmptyState(
                              icon: Icons.receipt_long_rounded,
                              title: _searchQuery.isNotEmpty ||
                                      _selectedTabIndex != 0
                                  ? 'درخواستی با این فیلتر یافت نشد'
                                  : 'هنوز درخواستی ثبت نکرده‌اید',
                              subtitle:
                                  'از بخش خدمات، سرویس مورد نیازتان را انتخاب کنید تا کارشناسان ما سریعاً انجامش دهند.',
                              actionLabel: 'مشاهده لیست خدمات',
                              onAction: () => ref
                                  .read(mainTabIndexProvider.notifier)
                                  .state = 1,
                            ),
                          ),
                        ],
                      ),
                    );
                  }

                  return RefreshIndicator(
                    color: AppTheme.snappPrimary,
                    onRefresh: () => ref.refresh(myTicketsProvider.future),
                    child: ListView.builder(
                      physics: const AlwaysScrollableScrollPhysics(
                        parent: BouncingScrollPhysics(),
                      ),
                      padding: EdgeInsets.fromLTRB(16, 4, 16, bottomPad),
                      itemCount: filteredTickets.length + 1,
                      itemBuilder: (context, index) {
                        if (index == 0) {
                          return _buildGuaranteeHint(context);
                        }
                        return StaggeredEntrance(
                          index: index - 1,
                          child: _TicketCard(
                            ticket: filteredTickets[index - 1],
                            onUpdated: () => ref.invalidate(myTicketsProvider),
                          ),
                        );
                      },
                    ),
                  );
                },
                loading: () => ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: 4,
                  separatorBuilder: (_, __) => const SizedBox(height: 14),
                  itemBuilder: (_, __) => const ShimmerLoading.rectangular(
                    height: 128,
                    shapeBorder: RoundedRectangleBorder(
                      borderRadius: BorderRadius.all(Radius.circular(18)),
                    ),
                  ),
                ),
                error: (err, stack) => VistaEmptyState(
                  icon: Icons.error_outline_rounded,
                  title: 'خطا در بارگذاری درخواست‌ها',
                  subtitle: '$err',
                  accentColor: AppTheme.errorColor,
                  actionLabel: 'تلاش مجدد',
                  onAction: () => ref.invalidate(myTicketsProvider),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGuaranteeHint(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: AppTheme.snappPrimary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: AppTheme.snappPrimary.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.verified_user_rounded,
            size: 17,
            color: AppTheme.snappPrimary,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'تمامی سفارش‌ها تا دریافت نتیجه نهایی در گفتگوی اختصاصی پشتیبانی می‌شوند.',
              style: TextStyle(
                fontSize: 11.5,
                color: AppTheme.textSecondary(context),
                fontFamily: AppTheme.persianFont,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTab(String title, int index) {
    final isSelected = _selectedTabIndex == index;
    return GestureDetector(
      onTap: () => setState(() => _selectedTabIndex = index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        margin: const EdgeInsets.only(left: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? AppTheme.snappPrimary
              : AppTheme.surfaceCard(context),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected
                ? AppTheme.snappPrimary
                : AppTheme.borderSubtle(context),
          ),
        ),
        child: Text(
          title,
          style: TextStyle(
            color: isSelected ? Colors.white : AppTheme.textPrimary(context),
            fontSize: 12.5,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            fontFamily: AppTheme.persianFont,
          ),
        ),
      ),
    );
  }

  List<TicketModel> _filterTickets(List<TicketModel> tickets) {
    var filtered = tickets;

    if (_selectedTabIndex == 1) {
      filtered = filtered
          .where(
            (t) =>
                t.status == TicketStatus.pending ||
                t.status == TicketStatus.processing,
          )
          .toList();
    } else if (_selectedTabIndex == 2) {
      filtered = filtered
          .where((t) => t.status == TicketStatus.completed)
          .toList();
    } else if (_selectedTabIndex == 3) {
      filtered = filtered
          .where(
            (t) =>
                t.status == TicketStatus.rejected ||
                t.status == TicketStatus.cancelled,
          )
          .toList();
    }

    if (_searchQuery.isNotEmpty) {
      final q = PersianUtils.toEnglishDigits(_searchQuery.trim().toLowerCase());
      filtered = filtered
          .where(
            (t) =>
                t.title.toLowerCase().contains(q) ||
                t.serviceTitle.toLowerCase().contains(q) ||
                t.displayCode.toLowerCase().contains(q) ||
                t.id.toLowerCase().contains(q),
          )
          .toList();
    }

    return filtered;
  }
}

class _TicketCard extends StatelessWidget {
  final TicketModel ticket;
  final VoidCallback? onUpdated;

  const _TicketCard({required this.ticket, this.onUpdated});

  @override
  Widget build(BuildContext context) {
    final statusColor = _getStatusColor(ticket.status);
    final formattedDate = PersianUtils.formatJalaliDateTime(ticket.createdAt);
    final displayCode = PersianUtils.toPersianDigits(ticket.displayCode);

    return ScaleOnTap(
      onTap: () async {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => TicketChatScreen(
              ticketId: ticket.id,
              ticketTitle: ticket.title,
            ),
          ),
        );
        onUpdated?.call();
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: AppTheme.surfaceCard(context),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppTheme.borderSubtle(context)),
        ),
        clipBehavior: Clip.antiAlias,
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(width: 5, color: statusColor),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              ticket.serviceTitle.isNotEmpty
                                  ? ticket.serviceTitle
                                  : ticket.title,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                                color: AppTheme.textPrimary(context),
                                fontFamily: AppTheme.persianFont,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: statusColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(10),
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
                        ],
                      ),
                      const SizedBox(height: 6),
                      if (ticket.title.isNotEmpty &&
                          ticket.title != ticket.serviceTitle)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Text(
                            ticket.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12.5,
                              color: AppTheme.textSecondary(context),
                              fontFamily: AppTheme.persianFont,
                            ),
                          ),
                        ),
                      Row(
                        children: [
                          InkWell(
                            onTap: () {
                              Clipboard.setData(
                                ClipboardData(text: ticket.displayCode),
                              );
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('کد پیگیری کپی شد'),
                                  duration: Duration(seconds: 1),
                                ),
                              );
                            },
                            borderRadius: BorderRadius.circular(6),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(vertical: 2),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.copy_rounded,
                                    size: 13,
                                    color: AppTheme.textSecondary(context),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'کد: $displayCode',
                                    style: TextStyle(
                                      fontSize: 11,
                                      color: AppTheme.textSecondary(context),
                                      fontFamily: AppTheme.persianFont,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Divider(height: 1, color: AppTheme.borderSubtle(context)),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          Icon(
                            Icons.calendar_today_rounded,
                            size: 13,
                            color: AppTheme.textSecondary(context),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            formattedDate,
                            style: TextStyle(
                              fontSize: 11,
                              color: AppTheme.textSecondary(context),
                              fontFamily: AppTheme.persianFont,
                            ),
                          ),
                          const Spacer(),
                          const Text(
                            'ورود به گفتگو ←',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.snappPrimary,
                              fontWeight: FontWeight.bold,
                              fontFamily: AppTheme.persianFont,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Color _getStatusColor(TicketStatus status) {
    switch (status) {
      case TicketStatus.pending:
        return AppTheme.accentAmber;
      case TicketStatus.processing:
        return AppTheme.accentBlue;
      case TicketStatus.completed:
        return AppTheme.snappPrimary;
      case TicketStatus.rejected:
      case TicketStatus.cancelled:
        return AppTheme.accentRose;
    }
  }
}
