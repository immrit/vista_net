import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AppPreferencesState {
  final ThemeMode themeMode;
  final double textScale;
  final bool animationsEnabled;
  final bool showPersianDates;

  const AppPreferencesState({
    this.themeMode = ThemeMode.light,
    this.textScale = 1.0,
    this.animationsEnabled = true,
    this.showPersianDates = true,
  });

  AppPreferencesState copyWith({
    ThemeMode? themeMode,
    double? textScale,
    bool? animationsEnabled,
    bool? showPersianDates,
  }) {
    return AppPreferencesState(
      themeMode: themeMode ?? this.themeMode,
      textScale: textScale ?? this.textScale,
      animationsEnabled: animationsEnabled ?? this.animationsEnabled,
      showPersianDates: showPersianDates ?? this.showPersianDates,
    );
  }
}

class AppPreferencesNotifier extends StateNotifier<AppPreferencesState> {
  static const _keyTheme = 'vista_pref_theme_mode';
  static const _keyTextScale = 'vista_pref_text_scale';
  static const _keyAnimations = 'vista_pref_animations';
  static const _keyPersianDates = 'vista_pref_persian_dates';

  AppPreferencesNotifier() : super(const AppPreferencesState()) {
    _load();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final themeStr = prefs.getString(_keyTheme);
      final themeMode = switch (themeStr) {
        'dark' => ThemeMode.dark,
        'system' => ThemeMode.system,
        _ => ThemeMode.light,
      };
      final textScale = (prefs.getDouble(_keyTextScale) ?? 1.0).clamp(0.88, 1.15);
      final animations = prefs.getBool(_keyAnimations) ?? true;
      final persianDates = prefs.getBool(_keyPersianDates) ?? true;
      state = AppPreferencesState(
        themeMode: themeMode,
        textScale: textScale,
        animationsEnabled: animations,
        showPersianDates: persianDates,
      );
    } catch (_) {
      // Keep defaults if SharedPreferences fails
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    state = state.copyWith(themeMode: mode);
    try {
      final prefs = await SharedPreferences.getInstance();
      final str = switch (mode) {
        ThemeMode.dark => 'dark',
        ThemeMode.system => 'system',
        ThemeMode.light => 'light',
      };
      await prefs.setString(_keyTheme, str);
    } catch (_) {}
  }

  Future<void> setTextScale(double scale) async {
    final clamped = scale.clamp(0.88, 1.15);
    state = state.copyWith(textScale: clamped);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(_keyTextScale, clamped);
    } catch (_) {}
  }

  Future<void> setAnimationsEnabled(bool enabled) async {
    state = state.copyWith(animationsEnabled: enabled);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_keyAnimations, enabled);
    } catch (_) {}
  }

  Future<void> setShowPersianDates(bool show) async {
    state = state.copyWith(showPersianDates: show);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_keyPersianDates, show);
    } catch (_) {}
  }
}

final appPreferencesProvider =
    StateNotifierProvider<AppPreferencesNotifier, AppPreferencesState>((ref) {
  return AppPreferencesNotifier();
});
