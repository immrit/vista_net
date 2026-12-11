import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

final mainScaffoldKeyProvider = Provider<GlobalKey<ScaffoldState>>((ref) {
  return GlobalKey<ScaffoldState>();
});

/// Active bottom-navigation tab index:
/// 0 = خانه, 1 = خدمات, 2 = درخواست‌ها, 3 = اعلان‌ها, 4 = پروفایل
final mainTabIndexProvider = StateProvider<int>((ref) => 0);
