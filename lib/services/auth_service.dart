import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/session_model.dart';
import '../utils/persian_utils.dart';
import 'api_client.dart';
import 'session_storage_service.dart';

class AuthService {
  static final ApiClient _api = ApiClient();
  static const String _regTokenKey = 'pending_registration_token';

  String _formatPhoneNumber(String phone) {
    final ascii = PersianUtils.toEnglishDigits(phone);
    final digits = ascii.replaceAll(RegExp(r'\D'), '');
    if (digits.startsWith('09')) {
      return '+98${digits.substring(1)}';
    }
    if (digits.startsWith('98') && digits.length == 12) {
      return '+$digits';
    }
    if (digits.startsWith('9') && digits.length == 10) {
      return '+98$digits';
    }
    return '+$digits';
  }

  Future<Map<String, dynamic>> sendVerificationCode(String phoneNumber) async {
    final formattedPhone = _formatPhoneNumber(phoneNumber);
    try {
      final data = await _api.post(
        'auth/send-otp',
        body: {'phone_number': formattedPhone},
        auth: false,
      );
      return {
        'success': data['success'] == true,
        'message': data['message'] ?? 'کد تایید ارسال شد',
        if (data['debug_code'] != null) 'debug_code': data['debug_code'],
      };
    } catch (e) {
      debugPrint('[Auth] Error in sendVerificationCode: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>?> recoverSession() async {
    try {
      await _api.init();
      if (_api.isAuthenticated) {
        try {
          final res = await _api.get('auth/me');
          final user = res['user'] as Map<String, dynamic>?;
          if (user != null) {
            await _api.updateCachedUser(user);
            await _saveUserSession(
              user['id'].toString(),
              user['phone_number'].toString(),
              user['full_name']?.toString() ?? '',
            );
            return user;
          }
        } catch (e) {
          debugPrint('[Auth] Online me check failed, checking offline cache: $e');
        }
      }

      final storedSession = await SessionStorageService.getSession();
      if (storedSession != null && storedSession.isLoggedIn && _api.isAuthenticated) {
        return {
          'id': storedSession.userId,
          'phone_number': storedSession.phoneNumber,
          'full_name': storedSession.fullName,
          if (_api.currentUserRole != null) 'role': _api.currentUserRole,
        };
      }
      if (!_api.isAuthenticated) {
        await SessionStorageService.clearSession();
      }
      return null;
    } catch (e) {
      debugPrint('[Auth] Error recovering session: $e');
      return null;
    }
  }

  Future<Map<String, dynamic>> verifyPhoneNumber(
    String phoneNumber,
    String code,
  ) async {
    final formattedPhone = _formatPhoneNumber(phoneNumber);
    final normalizedCode = PersianUtils.toEnglishDigits(code).trim();
    try {
      final data = await _api.post(
        'auth/verify-otp',
        body: {'phone_number': formattedPhone, 'code': normalizedCode},
        auth: false,
      );

      if (data['needs_registration'] == true) {
        final regToken = data['registration_token']?.toString() ?? '';
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(_regTokenKey, regToken);
        return {
          'success': true,
          'needs_registration': true,
          'registration_token': regToken,
        };
      }

      final session = data['session'] as Map<String, dynamic>?;
      final user = data['user'] as Map<String, dynamic>?;
      if (session != null && user != null) {
        await _api.saveSession(
          accessToken: session['access_token'].toString(),
          refreshToken: session['refresh_token'].toString(),
          user: user,
        );
        await _saveUserSession(
          user['id'].toString(),
          user['phone_number'].toString(),
          user['full_name']?.toString() ?? 'کاربر',
        );
        return {
          'success': true,
          'needs_registration': false,
          'user': user,
        };
      }

      return {'success': false, 'message': 'پاسخ نامعتبر از سرور'};
    } catch (e) {
      debugPrint('[Auth] Error verifying OTP: $e');
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> registerUser(
    String phoneNumber,
    String fullName, {
    String? nationalId,
    DateTime? birthDate,
  }) async {
    final formattedPhone = _formatPhoneNumber(phoneNumber);
    try {
      final prefs = await SharedPreferences.getInstance();
      final regToken = prefs.getString(_regTokenKey) ?? '';

      final data = await _api.post(
        'auth/register',
        body: {
          'phone_number': formattedPhone,
          'full_name': fullName.trim(),
          if (nationalId != null && nationalId.isNotEmpty)
            'national_id': PersianUtils.toEnglishDigits(nationalId.trim()),
          if (birthDate != null)
            'birth_date': birthDate.toIso8601String().split('T').first,
          'registration_token': regToken,
        },
        auth: false,
      );

      await prefs.remove(_regTokenKey);
      final session = data['session'] as Map<String, dynamic>?;
      final user = data['user'] as Map<String, dynamic>?;
      if (session != null && user != null) {
        await _api.saveSession(
          accessToken: session['access_token'].toString(),
          refreshToken: session['refresh_token'].toString(),
          user: user,
        );
        await _saveUserSession(
          user['id'].toString(),
          user['phone_number'].toString(),
          user['full_name']?.toString() ?? fullName,
        );
        return {'success': true, 'user': user, 'user_id': user['id'].toString()};
      }
      return {'success': false, 'message': 'خطا در ثبت‌نام'};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>?> getCurrentUserProfile() async {
    if (_api.currentUser != null) return _api.currentUser;
    try {
      final res = await _api.get('auth/me');
      final user = res['user'] as Map<String, dynamic>?;
      if (user != null) {
        await _api.updateCachedUser(user);
      }
      return user;
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, dynamic>?> getUserProfileByPhone(String phoneNumber) async {
    return getCurrentUserProfile();
  }

  Future<Map<String, dynamic>> updateProfile({
    String? fullName,
    String? nationalId,
    DateTime? birthDate,
  }) async {
    try {
      final res = await _api.patch(
        'auth/me',
        body: {
          if (fullName != null) 'full_name': fullName.trim(),
          if (nationalId != null) 'national_id': nationalId.trim(),
          if (birthDate != null) 'birth_date': birthDate.toIso8601String().split('T').first,
        },
      );
      final user = res['user'] as Map<String, dynamic>?;
      if (user != null) {
        await _api.updateCachedUser(user);
        await _saveUserSession(
          user['id'].toString(),
          user['phone_number'].toString(),
          user['full_name']?.toString() ?? '',
        );
      }
      return {'success': true, 'user': user};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<void> _saveUserSession(
    String userId,
    String phoneNumber,
    String fullName,
  ) async {
    final session = UserSession(
      id: userId,
      userId: userId,
      phoneNumber: phoneNumber,
      fullName: fullName,
      lastLoginAt: DateTime.now(),
      isLoggedIn: true,
    );
    await SessionStorageService.saveSession(session);
  }

  Future<void> signOut() async {
    try {
      if (_api.refreshToken != null) {
        await _api.post(
          'auth/logout',
          body: {'refresh_token': _api.refreshToken},
          auth: false,
        );
      }
    } catch (_) {}
    await _api.clearSession();
    await SessionStorageService.clearSession();
  }
}
