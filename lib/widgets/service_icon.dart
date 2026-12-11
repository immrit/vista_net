import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_cache_manager/flutter_cache_manager.dart';
import '../config/app_theme.dart';
import 'shimmer_loading.dart';

// Custom Cache Manager for 30 days persistence
class CustomCacheManager {
  static const key = 'customServiceIconsCache';
  static CacheManager instance = CacheManager(
    Config(
      key,
      stalePeriod: const Duration(days: 30),
      maxNrOfCacheObjects: 250,
      repo: JsonCacheInfoRepository(databaseName: key),
      fileService: HttpFileService(),
    ),
  );
}

class ServiceIcon extends StatelessWidget {
  final String? imageUrl;
  final String iconName;
  final double size;
  final Color? iconColor;
  final double? containerSize;
  final Color? backgroundColor;
  final bool usePadding;
  final bool isNew;
  final double borderRadius;

  const ServiceIcon({
    super.key,
    required this.imageUrl,
    required this.iconName,
    this.size = 32,
    this.iconColor,
    this.containerSize,
    this.backgroundColor,
    this.usePadding = true,
    this.isNew = false,
    this.borderRadius = 20,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveContainerSize = containerSize ?? 68.0;
    final dark = AppTheme.isDark(context);
    final accent = iconColor ?? AppTheme.snappPrimary;
    final bg = backgroundColor ??
        (dark
            ? AppTheme.darkSurfaceElevated
            : accent.withValues(alpha: 0.08));

    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: effectiveContainerSize,
          height: effectiveContainerSize,
          clipBehavior: Clip.antiAlias,
          padding: usePadding
              ? EdgeInsets.all(effectiveContainerSize * 0.1)
              : null,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(borderRadius),
            border: Border.all(
              color: dark
                  ? AppTheme.darkBorder
                  : accent.withValues(alpha: 0.14),
              width: 1,
            ),
          ),
          child: Center(child: _buildContent(effectiveContainerSize, accent)),
        ),
        if (isNew)
          Positioned(
            top: -5,
            left: -5,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppTheme.snappPrimary, AppTheme.accentCyan],
                ),
                borderRadius: BorderRadius.circular(8),
                boxShadow: [
                  BoxShadow(
                    color: AppTheme.snappPrimary.withValues(alpha: 0.35),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Text(
                'تازه',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 9.5,
                  fontWeight: FontWeight.bold,
                  fontFamily: AppTheme.persianFont,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildContent(double effectiveContainerSize, Color accent) {
    if (imageUrl != null && imageUrl!.isNotEmpty) {
      final imageSize = usePadding
          ? effectiveContainerSize - (effectiveContainerSize * 0.1 * 2)
          : effectiveContainerSize;

      return ClipRRect(
        borderRadius: BorderRadius.circular((borderRadius - 4).clamp(6, 20)),
        child: CachedNetworkImage(
          imageUrl: imageUrl!,
          cacheManager: CustomCacheManager.instance,
          width: imageSize,
          height: imageSize,
          fit: BoxFit.contain,
          placeholder: (context, url) => ShimmerLoading.rectangular(
            width: imageSize,
            height: imageSize,
            shapeBorder: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          errorWidget: (context, url, error) => _buildFallbackIcon(accent),
        ),
      );
    }

    return _buildFallbackIcon(accent);
  }

  Widget _buildFallbackIcon(Color accent) {
    return Icon(
      _getServiceIcon(iconName),
      color: accent,
      size: size,
    );
  }

  IconData _getServiceIcon(String iconName) {
    switch (iconName.toLowerCase().trim()) {
      case 'document':
      case 'description':
      case 'file-text':
        return Icons.description_rounded;
      case 'certificate':
      case 'verified':
        return Icons.verified_rounded;
      case 'license':
      case 'id-card':
      case 'credit-card':
        return Icons.badge_rounded;
      case 'permit':
      case 'assignment':
        return Icons.assignment_rounded;
      case 'registration':
      case 'app_registration':
        return Icons.app_registration_rounded;
      case 'renewal':
      case 'refresh':
        return Icons.refresh_rounded;
      case 'payment':
      case 'wallet':
        return Icons.account_balance_wallet_rounded;
      case 'consultation':
        return Icons.psychology_rounded;
      case 'building':
      case 'landmark':
      case 'gov':
        return Icons.account_balance_rounded;
      case 'car':
      case 'directions_car':
        return Icons.directions_car_rounded;
      case 'graduation-cap':
      case 'school':
        return Icons.school_rounded;
      case 'shield':
      case 'security':
        return Icons.verified_user_rounded;
      case 'gavel':
      case 'scale':
        return Icons.gavel_rounded;
      case 'smartphone':
      case 'phone':
        return Icons.smartphone_rounded;
      case 'briefcase':
      case 'work':
        return Icons.work_rounded;
      case 'home':
        return Icons.home_rounded;
      case 'users':
      case 'family':
        return Icons.groups_rounded;
      case 'receipt':
        return Icons.receipt_long_rounded;
      default:
        return Icons.category_rounded;
    }
  }
}
