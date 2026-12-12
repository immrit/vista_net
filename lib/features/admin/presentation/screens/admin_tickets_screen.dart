import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../config/app_theme.dart';
import '../../../../services/api_client.dart';
import 'package:shamsi_date/shamsi_date.dart';
import 'admin_ticket_detail_screen.dart';

class AdminTicketsScreen extends ConsumerStatefulWidget {
  const AdminTicketsScreen({super.key});

  @override
  ConsumerState<AdminTicketsScreen> createState() => _AdminTicketsScreenState();
}

class _AdminTicketsScreenState extends ConsumerState<AdminTicketsScreen> {
  bool _loading = true;
  List<Map<String, dynamic>> _tickets = [];
  String _searchQuery = '';
  String _statusFilter = 'all';

  final List<Map<String, String>> _statusOptions = [
    {'value': 'all', 'label': 'همه'},
    {'value': 'open', 'label': 'باز'},
    {'value': 'pending', 'label': 'در انتظار بررسی'},
    {'value': 'in_progress', 'label': 'در حال انجام'},
    {'value': 'answered', 'label': 'پاسخ داده شده'},
    {'value': 'completed', 'label': 'تکمیل شده'},
    {'value': 'closed', 'label': 'بسته شده'},
    {'value': 'rejected', 'label': 'رد شده'},
    {'value': 'cancelled', 'label': 'لغو شده'},
  ];

  @override
  void initState() {
    super.initState();
    _loadTickets();
  }

  Future<void> _loadTickets() async {
    try {
      final res = await ApiClient().get('admin/tickets');
      final raw = List<Map<String, dynamic>>.from(
        (res['tickets'] as List?) ?? [],
      ).map((t) => {
            ...t,
            'profiles': {
              'full_name': t['user_full_name'],
              'phone_number': t['user_phone'],
            },
          });
      final filtered = _statusFilter == 'all'
          ? raw.toList()
          : raw.where((t) => t['status'] == _statusFilter).toList();
      if (mounted) {
        setState(() {
          _tickets = filtered;
          _loading = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading tickets: $e');
      if (mounted) setState(() => _loading = false);
    }
  }

  List<Map<String, dynamic>> get _filteredTickets {
    if (_searchQuery.isEmpty) return _tickets;
    final query = _searchQuery.toLowerCase();
    return _tickets.where((t) {
      final title = (t['title'] ?? '').toString().toLowerCase();
      final phone = (t['profiles']?['phone_number'] ?? '').toString();
      final name = (t['profiles']?['full_name'] ?? '').toString().toLowerCase();
      final code = (t['tracking_code'] ?? '').toString().toLowerCase();
      final id = (t['id'] ?? '').toString().toLowerCase();
      return title.contains(query) ||
          phone.contains(query) ||
          name.contains(query) ||
          code.contains(query) ||
          id.contains(query);
    }).toList();
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case 'open':
      case 'submitted':
        return Colors.blue;
      case 'in_progress':
      case 'processing':
        return Colors.orange;
      case 'answered':
      case 'completed':
      case 'done':
        return Colors.green;
      case 'closed':
        return Colors.grey;
      case 'pending':
      case 'pending_payment':
        return Colors.amber;
      case 'rejected':
      case 'cancelled':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  String _getStatusLabel(String status) {
    switch (status) {
      case 'open':
        return 'باز';
      case 'submitted':
        return 'ثبت شده';
      case 'in_progress':
      case 'processing':
        return 'در حال انجام';
      case 'answered':
        return 'پاسخ داده شده';
      case 'completed':
      case 'done':
        return 'تکمیل شده';
      case 'closed':
        return 'بسته شده';
      case 'pending':
        return 'در انتظار';
      case 'pending_payment':
        return 'در انتظار پرداخت';
      case 'rejected':
        return 'رد شده';
      case 'cancelled':
        return 'لغو شده';
      default:
        return status;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text('مدیریت تیکت‌ها'),
        centerTitle: true,
        backgroundColor: AppTheme.snappPrimary,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () {
              setState(() => _loading = true);
              _loadTickets();
            },
          ),
        ],
      ),
      body: Column(
        children: [
          // Filter & Search Container
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppTheme.surfaceCard(context),
              border: Border(
                bottom: BorderSide(color: AppTheme.borderSubtle(context)),
              ),
              borderRadius: const BorderRadius.vertical(
                bottom: Radius.circular(20),
              ),
            ),
            child: Column(
              children: [
                TextField(
                  onChanged: (value) => setState(() => _searchQuery = value),
                  style: TextStyle(color: AppTheme.textPrimary(context)),
                  decoration: InputDecoration(
                    hintText: 'جستجو در تیکت‌ها...',
                    filled: true,
                    fillColor: AppTheme.surfaceSubtle(context),
                    prefixIcon: Icon(
                      Icons.search,
                      color: AppTheme.textSecondary(context),
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: const BorderSide(
                        color: AppTheme.snappPrimary,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _statusOptions.map((option) {
                      final isSelected = _statusFilter == option['value'];
                      return Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: ChoiceChip(
                          label: Text(
                            option['label']!,
                            overflow: TextOverflow.visible,
                            style: TextStyle(
                              color: isSelected
                                  ? Colors.white
                                  : AppTheme.textPrimary(context),
                              fontWeight: isSelected
                                  ? FontWeight.bold
                                  : FontWeight.normal,
                              fontFamily: 'Vazir',
                            ),
                          ),
                          selected: isSelected,
                          onSelected: (selected) {
                            if (selected) {
                              setState(() {
                                _statusFilter = option['value']!;
                                _loading = true;
                              });
                              _loadTickets();
                            }
                          },
                          selectedColor: AppTheme.snappPrimary,
                          backgroundColor: AppTheme.surfaceSubtle(context),
                          side: BorderSide(
                            color: isSelected
                                ? AppTheme.snappPrimary
                                : AppTheme.borderSubtle(context),
                          ),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 8,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),

          // List
          Expanded(
            child: _loading
                ? const Center(
                    child: CircularProgressIndicator(
                      color: AppTheme.snappPrimary,
                    ),
                  )
                : _filteredTickets.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.folder_off_outlined,
                          size: 80,
                          color: Colors.grey.shade300,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'موردی یافت نشد',
                          style: TextStyle(
                            color: Colors.grey.shade500,
                            fontSize: 16,
                            fontFamily: 'Vazir',
                          ),
                        ),
                      ],
                    ),
                  )
                : RefreshIndicator(
                    onRefresh: _loadTickets,
                    child: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                      itemCount: _filteredTickets.length,
                      itemBuilder: (context, index) {
                        return _buildTicketCard(_filteredTickets[index]);
                      },
                    ),
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildTicketCard(Map<String, dynamic> ticket) {
    final status = ticket['status'] ?? 'open';
    final statusColor = _getStatusColor(status);
    final profile = ticket['profiles'] as Map<String, dynamic>?;
    String date = '-';
    if (ticket['created_at'] != null) {
      final dt = DateTime.parse(ticket['created_at']).toLocal();
      final jalali = Jalali.fromDateTime(dt);
      date =
          '${jalali.formatter.yyyy}/${jalali.formatter.mm}/${jalali.formatter.dd}';
    }

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: AppTheme.surfaceCard(context),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.borderSubtle(context)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) =>
                    AdminTicketDetailScreen(ticketId: ticket['id']),
              ),
            ).then((_) => _loadTickets());
          },
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: AppTheme.snappPrimary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.confirmation_number_outlined,
                        color: AppTheme.snappPrimary,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ticket['service_title'] ?? 'خدمت نامشخص',
                            style: TextStyle(
                              fontSize: 12,
                              color: AppTheme.textSecondary(context),
                              fontFamily: 'Vazir',
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            ticket['title'] ?? 'بدون عنوان',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: AppTheme.textPrimary(context),
                              fontFamily: 'Vazir',
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: statusColor.withValues(alpha: 0.2),
                        ),
                      ),
                      child: Text(
                        _getStatusLabel(status),
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          fontFamily: 'Vazir',
                        ),
                      ),
                    ),
                  ],
                ),

                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Divider(
                    height: 1,
                    color: AppTheme.borderSubtle(context),
                  ),
                ),

                Row(
                  children: [
                    CircleAvatar(
                      radius: 12,
                      backgroundColor: AppTheme.surfaceSubtle(context),
                      child: Icon(
                        Icons.person,
                        size: 14,
                        color: AppTheme.textSecondary(context),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      profile?['full_name'] ?? 'کاربر ناشناس',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: AppTheme.textPrimary(context),
                        fontFamily: 'Vazir',
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: AppTheme.surfaceSubtle(context),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.calendar_today,
                            size: 12,
                            color: AppTheme.textSecondary(context),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            date,
                            style: TextStyle(
                              fontSize: 11,
                              color: AppTheme.textSecondary(context),
                              fontFamily: 'Vazir',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
