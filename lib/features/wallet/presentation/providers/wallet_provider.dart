import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../features/auth/presentation/providers/auth_provider.dart';
import '../../../../services/api_client.dart';
import '../../data/wallet_repository.dart';

final walletRepositoryProvider = Provider<WalletRepository>((ref) {
  return WalletRepository(ApiClient());
});

class WalletState {
  final double balance;
  final bool isLoading;
  final String? error;

  const WalletState({this.balance = 0.0, this.isLoading = false, this.error});

  WalletState copyWith({double? balance, bool? isLoading, String? error}) {
    return WalletState(
      balance: balance ?? this.balance,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

class WalletNotifier extends StateNotifier<WalletState> {
  final WalletRepository _repository;
  final String? _userId;

  WalletNotifier(this._repository, this._userId) : super(const WalletState()) {
    if (_userId != null) {
      refreshBalance();
    }
  }

  Future<void> refreshBalance() async {
    if (_userId == null) return;
    try {
      final balance = await _repository.getBalance(_userId);
      state = state.copyWith(balance: balance, error: null);
    } catch (_) {
      state = state.copyWith(error: 'خطا در دریافت موجودی');
    }
  }
}

final walletProvider = StateNotifierProvider<WalletNotifier, WalletState>((ref) {
  final repository = ref.watch(walletRepositoryProvider);
  final userId = ref.watch(authProvider).userId;
  return WalletNotifier(repository, userId);
});
