import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';
import '../config/app_theme.dart';

class ShimmerLoading extends StatelessWidget {
  final double width;
  final double height;
  final ShapeBorder shapeBorder;

  const ShimmerLoading.rectangular({
    super.key,
    this.width = double.infinity,
    required this.height,
    this.shapeBorder = const RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(14)),
    ),
  });

  const ShimmerLoading.circular({
    super.key,
    required double size,
    this.shapeBorder = const CircleBorder(),
  }) : width = size,
       height = size;

  @override
  Widget build(BuildContext context) {
    final dark = AppTheme.isDark(context);
    final base = dark ? const Color(0xFF1E2D28) : const Color(0xFFE5ECE9);
    final highlight = dark ? const Color(0xFF2B3F38) : const Color(0xFFF5F8F7);
    return Shimmer.fromColors(
      baseColor: base,
      highlightColor: highlight,
      child: Container(
        width: width,
        height: height,
        decoration: ShapeDecoration(
          color: base,
          shape: shapeBorder,
        ),
      ),
    );
  }
}

class ShimmerListItem extends StatelessWidget {
  const ShimmerListItem({super.key});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 16.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const ShimmerLoading.circular(size: 48),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                ShimmerLoading.rectangular(height: 16),
                SizedBox(height: 8),
                ShimmerLoading.rectangular(height: 12),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
