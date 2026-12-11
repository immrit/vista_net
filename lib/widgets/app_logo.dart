import 'package:flutter/material.dart';

import '../config/app_assets.dart';

class AppLogo extends StatelessWidget {
  const AppLogo({
    super.key,
    this.size = 45,
    this.showTitle = false,
    this.spacing = 8,
    this.textStyle,
    this.color,
    this.useTransparent = false,
  });

  final double size;
  final bool showTitle;
  final double spacing;
  final TextStyle? textStyle;
  final Color? color;
  final bool useTransparent;

  @override
  Widget build(BuildContext context) {
    if (showTitle) {
      final isDark = Theme.of(context).brightness == Brightness.dark;
      final effectiveColor =
          color ?? (isDark ? Colors.white : const Color(0xFF111827));
      return Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(11),
              border: isDark
                  ? null
                  : Border.all(color: const Color(0xFFE2ECE7), width: 1),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.asset(
                AppAssets.logoTransparent,
                height: (size * 0.36).clamp(22.0, 36.0),
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) => Icon(
                  Icons.hub_rounded,
                  size: (size * 0.32).clamp(20.0, 30.0),
                  color: const Color(0xFF00B16A),
                ),
              ),
            ),
          ),
          SizedBox(width: spacing * 0.85),
          Text(
            'VistaNet',
            style: textStyle ??
                TextStyle(
                  fontSize: (size * 0.24).clamp(16.0, 24.0),
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                  color: effectiveColor,
                ),
          ),
        ],
      );
    }

    // Otherwise, show just the Icon
    Widget logoImage = Image.asset(
      useTransparent ? AppAssets.logoTransparent : AppAssets.logo,
      width: size,
      height: size,
      fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) {
        return Icon(
          Icons.image_not_supported_rounded,
          size: size,
          color: Colors.transparent,
        );
      },
    );

    if (color != null) {
      logoImage = ColorFiltered(
        colorFilter: ColorFilter.mode(color!, BlendMode.srcIn),
        child: logoImage,
      );
    }

    return logoImage;
  }
}
