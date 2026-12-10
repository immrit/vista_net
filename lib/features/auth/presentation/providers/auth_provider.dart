import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../services/auth_service.dart';
import '../../../admin/presentation/providers/admin_mode_provider.dart';

enum AuthStatus {
  initial,
  unauthenticated,
  authenticated,
  needsRegistration,
}

class AuthState {
  final AuthStatus status;
  final String? userId;
  final String? phoneNumber;
  final String? fullName;
  final String? nationalId;
  final DateTime? birthDate;
  final String? role;
  final bool isLoading;
  final String? error;
  final String? debugOtpCode;

  const AuthState({
    this.status = AuthStatus.initial,
    this.userId,
    this.phoneNumber,
    this.fullName,
    this.nationalId,
    this.birthDate,
    this.role,
    this.isLoading = false,
    this.error,
    this.debugOtpCode,
  });

  bool get isLoggedIn => status == AuthStatus.authenticated;

  AuthState copyWith({
    AuthStatus? status,
    String? userId,
    String? phoneNumber,
    String? fullName,
    String? nationalId,
    DateTime? birthDate,
    String? role,
    bool? isLoading,
    String? error,
    String? debugOtpCode,
  }) {
    return AuthState(
      status: status ?? this.status,
      userId: userId ?? this.userId,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      fullName: fullName ?? this.fullName,
      nationalId: nationalId ?? this.nationalId,
      birthDate: birthDate ?? this.birthDate,
      role: role ?? this.role,
      isLoading: isLoading ?? this.isLoading,
      error: error,
      debugOtpCode: debugOtpCode ?? this.debugOtpCode,
    );
  }
}

class AuthNotifier extends StateNotifier<AuthState> {
  final AuthService _authService;
  final Ref _ref;

  AuthNotifier(this._authService, this._ref) : super(const AuthState()) {
    _checkAuthStatus();
  }

  Future<void> _checkAuthStatus() async {
    state = state.copyWith(isLoading: true);
    try {
      final userProfile = await _authService.recoverSession();
      if (userProfile != null) {
        state = state.copyWith(
          isLoading: false,
          status: AuthStatus.authenticated,
          userId: userProfile['id']?.toString(),
          phoneNumber: userProfile['phone_number']?.toString(),
          fullName: userProfile['full_name']?.toString(),
          nationalId: userProfile['national_id']?.toString(),
          birthDate: userProfile['birth_date'] != null
              ? DateTime.tryParse(userProfile['birth_date'].toString())
              : null,
          role: userProfile['role']?.toString(),
        );
        _ref.read(adminModeProvider.notifier).syncWithRole();
      } else {
        state = state.copyWith(
          isLoading: false,
          status: AuthStatus.unauthenticated,
        );
        _ref.read(adminModeProvider.notifier).switchToClient();
      }
    } catch (_) {
      state = state.copyWith(
        isLoading: false,
        status: AuthStatus.unauthenticated,
      );
      _ref.read(adminModeProvider.notifier).switchToClient();
    }
  }

  Future<bool> sendOtp(String phoneNumber) async {
    state = state.copyWith(isLoading: true, error: null, debugOtpCode: null);
    try {
      final result = await _authService.sendVerificationCode(phoneNumber);
      if (result['success'] == true) {
        state = state.copyWith(
          isLoading: false,
          phoneNumber: phoneNumber,
          debugOtpCode: result['debug_code']?.toString(),
        );
        return true;
      } else {
        state = state.copyWith(
          isLoading: false,
          error: result['message']?.toString() ?? 'خطا در ارسال کد',
        );
        return false;
      }
    } catch (e) {
      state = state.copyWith(isLoading: false, error: 'خطا در ارسال کد: $e');
      return false;
    }
  }

  Future<String> verifyOtp(String phoneNumber, String code) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final result = await _authService.verifyPhoneNumber(phoneNumber, code);
      if (result['success'] == true) {
        if (result['needs_registration'] == true) {
          state = state.copyWith(
            status: AuthStatus.needsRegistration,
            isLoading: false,
            phoneNumber: phoneNumber,
          );
          return 'user_not_found';
        }
        final user = result['user'] as Map<String, dynamic>?;
        if (user != null) {
          state = state.copyWith(
            status: AuthStatus.authenticated,
            isLoading: false,
            userId: user['id']?.toString(),
            phoneNumber: user['phone_number']?.toString(),
            fullName: user['full_name']?.toString(),
            nationalId: user['national_id']?.toString(),
            birthDate: user['birth_date'] != null
                ? DateTime.tryParse(user['birth_date'].toString())
                : null,
            role: user['role']?.toString(),
          );
          _ref.read(adminModeProvider.notifier).syncWithRole();
          return 'success';
        }
      }

      state = state.copyWith(
        isLoading: false,
        error: result['message']?.toString() ?? 'کد تایید نامعتبر است',
      );
      return 'error';
    } catch (e) {
      state = state.copyWith(isLoading: false, error: 'خطا در تایید کد: $e');
      return 'error';
    }
  }

  Future<bool> register({
    required String fullName,
    String? nationalId,
    DateTime? birthDate,
  }) async {
    if (state.phoneNumber == null) {
      state = state.copyWith(error: 'شماره موبایل موجود نیست');
      return false;
    }
    state = state.copyWith(isLoading: true, error: null);
    try {
      final result = await _authService.registerUser(
        state.phoneNumber!,
        fullName,
        nationalId: nationalId,
        birthDate: birthDate,
      );
      if (result['success'] == true) {
        final user = result['user'] as Map<String, dynamic>?;
        state = state.copyWith(
          status: AuthStatus.authenticated,
          isLoading: false,
          userId: user?['id']?.toString() ?? result['user_id']?.toString(),
          phoneNumber: user?['phone_number']?.toString() ?? state.phoneNumber,
          fullName: user?['full_name']?.toString() ?? fullName,
          nationalId: user?['national_id']?.toString() ?? nationalId,
          birthDate: user?['birth_date'] != null
              ? DateTime.tryParse(user!['birth_date'].toString())
              : birthDate,
          role: user?['role']?.toString(),
        );
        _ref.read(adminModeProvider.notifier).syncWithRole();
        return true;
      } else {
        state = state.copyWith(
          isLoading: false,
          error: result['message']?.toString() ?? 'خطا در ثبت‌نام',
        );
        return false;
      }
    } catch (e) {
      state = state.copyWith(isLoading: false, error: 'خطا در ثبت‌نام: $e');
      return false;
    }
  }

  Future<void> signOut() async {
    state = state.copyWith(isLoading: true);
    await _authService.signOut();
    _ref.read(adminModeProvider.notifier).switchToClient();
    state = const AuthState(status: AuthStatus.unauthenticated);
  }

  void clearError() {
    state = state.copyWith(error: null);
  }

  Future<bool> updateProfile({
    String? fullName,
    String? nationalId,
    DateTime? birthDate,
  }) async {
    state = state.copyWith(isLoading: true, error: null);
    try {
      final result = await _authService.updateProfile(
        fullName: fullName,
        nationalId: nationalId,
        birthDate: birthDate,
      );
      if (result['success'] == true) {
        final user = result['user'] as Map<String, dynamic>?;
        state = state.copyWith(
          isLoading: false,
          fullName: user?['full_name']?.toString() ?? fullName ?? state.fullName,
          nationalId:
              user?['national_id']?.toString() ?? nationalId ?? state.nationalId,
          birthDate: user?['birth_date'] != null
              ? DateTime.tryParse(user!['birth_date'].toString())
              : (birthDate ?? state.birthDate),
        );
        return true;
      } else {
        state = state.copyWith(
          isLoading: false,
          error: result['message']?.toString(),
        );
        return false;
      }
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
      return false;
    }
  }

  Future<void> refreshProfile() async {
    final profile = await _authService.getCurrentUserProfile();
    if (profile != null) {
      state = state.copyWith(
        userId: profile['id']?.toString(),
        phoneNumber: profile['phone_number']?.toString(),
        fullName: profile['full_name']?.toString(),
        nationalId: profile['national_id']?.toString(),
        birthDate: profile['birth_date'] != null
            ? DateTime.tryParse(profile['birth_date'].toString())
            : null,
        role: profile['role']?.toString(),
      );
      _ref.read(adminModeProvider.notifier).syncWithRole();
    }
  }
}

final authServiceProvider = Provider<AuthService>((ref) => AuthService());

final authProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref.watch(authServiceProvider), ref);
});

final currentUserProvider = Provider<Map<String, dynamic>?>((ref) {
  final auth = ref.watch(authProvider);
  if (!auth.isLoggedIn || auth.userId == null) return null;
  return {
    'id': auth.userId,
    'phone_number': auth.phoneNumber,
    'full_name': auth.fullName,
    'role': auth.role,
  };
});
