import 'api_client.dart';

class PaymentManagementService {
  final ApiClient _api = ApiClient();

  Future<List<Map<String, dynamic>>> getAllPayments({
    int? limit,
    int? offset,
    String? status,
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final res = await _api.get('admin/finance');
    var list = List<Map<String, dynamic>>.from(
      (res['service_payments'] as List?) ?? [],
    );
    if (status != null) {
      list = list.where((p) => p['payment_status'] == status).toList();
    }
    return list;
  }

  Future<Map<String, dynamic>> getPaymentStatistics({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    final payments = await getAllPayments();
    final successful = payments.where((p) => p['payment_status'] == 'paid').toList();
    final failed = payments.where((p) => p['payment_status'] == 'failed').toList();
    final totalAmount = successful.fold<num>(
      0,
      (sum, p) => sum + ((p['amount'] as num?) ?? 0),
    );
    return {
      'total_payments': payments.length,
      'total_amount': totalAmount,
      'successful_payments': successful.length,
      'failed_payments': failed.length,
    };
  }

  Future<List<Map<String, dynamic>>> getServicePaymentStats() async {
    final payments = await getAllPayments();
    final Map<String, Map<String, dynamic>> grouped = {};
    for (final p in payments) {
      final title = (p['service_title'] ?? 'سرویس').toString();
      final entry = grouped.putIfAbsent(title, () => {
            'service_title': title,
            'total_payments': 0,
            'successful_payments': 0,
            'total_revenue': 0.0,
          });
      entry['total_payments'] = (entry['total_payments'] as int) + 1;
      if (p['payment_status'] == 'paid') {
        entry['successful_payments'] = (entry['successful_payments'] as int) + 1;
        entry['total_revenue'] =
            (entry['total_revenue'] as double) + ((p['amount'] as num?)?.toDouble() ?? 0);
      }
    }
    return grouped.values.toList();
  }

  Future<List<Map<String, dynamic>>> getPaymentReports({
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    return [];
  }

  Future<void> refundPayment(String paymentId, String reason) async {
    throw UnimplementedError('استرداد مستقیم از طریق پنل وب انجام می‌شود');
  }

  Future<void> updatePaymentStatus(String paymentId, String status) async {
    throw UnimplementedError('تغییر وضعیت از طریق پنل وب انجام می‌شود');
  }
}
