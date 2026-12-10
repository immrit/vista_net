import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../services/api_client.dart';

class AdminStats {
  final int totalUsers;
  final int totalTickets;
  final int pendingTickets;
  final int todayTickets;
  final int openTickets;
  final int unreadSupport;
  final int totalServices;
  final int activeServices;

  const AdminStats({
    this.totalUsers = 0,
    this.totalTickets = 0,
    this.pendingTickets = 0,
    this.todayTickets = 0,
    this.openTickets = 0,
    this.unreadSupport = 0,
    this.totalServices = 0,
    this.activeServices = 0,
  });

  AdminStats copyWith({
    int? totalUsers,
    int? totalTickets,
    int? pendingTickets,
    int? todayTickets,
    int? openTickets,
    int? unreadSupport,
    int? totalServices,
    int? activeServices,
  }) {
    return AdminStats(
      totalUsers: totalUsers ?? this.totalUsers,
      totalTickets: totalTickets ?? this.totalTickets,
      pendingTickets: pendingTickets ?? this.pendingTickets,
      todayTickets: todayTickets ?? this.todayTickets,
      openTickets: openTickets ?? this.openTickets,
      unreadSupport: unreadSupport ?? this.unreadSupport,
      totalServices: totalServices ?? this.totalServices,
      activeServices: activeServices ?? this.activeServices,
    );
  }
}

class AdminNotifier extends StateNotifier<AdminStats> {
  final ApiClient _api = ApiClient();

  AdminNotifier() : super(const AdminStats());

  Future<void> loadStats() async {
    try {
      final res = await _api.get('admin/dashboard');
      state = AdminStats(
        totalUsers: (res['total_users'] as num?)?.toInt() ?? 0,
        totalTickets: (res['total_tickets'] as num?)?.toInt() ?? 0,
        pendingTickets: (res['pending_tickets'] as num?)?.toInt() ?? 0,
        todayTickets: (res['today_tickets'] as num?)?.toInt() ?? 0,
        openTickets: (res['open_tickets'] as num?)?.toInt() ?? 0,
        unreadSupport: (res['unread_support'] as num?)?.toInt() ?? 0,
        totalServices: (res['total_services'] as num?)?.toInt() ?? 0,
        activeServices: (res['active_services'] as num?)?.toInt() ?? 0,
      );
    } catch (e) {
      debugPrint('Error loading admin stats: $e');
    }
  }
}

final isAdminProvider = Provider<bool>((ref) {
  final api = ApiClient();
  return api.currentUserRole == 'admin';
});

final adminStatsProvider = StateNotifierProvider<AdminNotifier, AdminStats>((ref) {
  return AdminNotifier();
});
