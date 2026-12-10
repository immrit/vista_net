import '../../../../services/api_client.dart';

class WalletRepository {
  final ApiClient _api;

  WalletRepository([ApiClient? api]) : _api = api ?? ApiClient();

  Future<double> getBalance(String userId) async {
    try {
      final res = await _api.get('wallet');
      return (res['balance'] as num?)?.toDouble() ?? 0.0;
    } catch (_) {
      return 0.0;
    }
  }

  Future<void> addBalance({
    required String targetUserId,
    required double amount,
    required String description,
    String type = 'deposit',
  }) async {
    await _api.post(
      'admin/users/$targetUserId/balance',
      body: {
        'amount': amount,
        'description': description,
        'transaction_type': type,
      },
    );
  }

  Future<List<Map<String, dynamic>>> getTransactions(String userId) async {
    final res = await _api.get('wallet');
    return ((res['transactions'] as List?) ?? []).cast<Map<String, dynamic>>();
  }
}
