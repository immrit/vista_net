import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../services/api_client.dart';

final adminModeProvider = StateNotifierProvider<AdminModeNotifier, bool>((ref) {
  return AdminModeNotifier();
});

class AdminModeNotifier extends StateNotifier<bool> {
  AdminModeNotifier() : super(_shouldStartInAdminMode());

  static bool _shouldStartInAdminMode() {
    final api = ApiClient();
    return api.currentUserRole == 'admin';
  }

  bool get isAdmin {
    final api = ApiClient();
    return api.currentUserRole == 'admin';
  }

  void syncWithRole() {
    if (!isAdmin) {
      state = false;
    } else {
      state = true;
    }
  }

  void toggleMode() {
    if (isAdmin) {
      state = !state;
    } else {
      state = false;
    }
  }

  void switchToAdmin() {
    if (isAdmin) {
      state = true;
    }
  }

  void switchToClient() {
    state = false;
  }
}
