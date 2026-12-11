import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../config/app_preferences_provider.dart';
import '../config/app_theme.dart';

/// Procedural subtle geometric network/wave pattern for hero headers & chat bg.
/// Avoids copying third-party raster assets while giving rich surface depth.
class VistaPatternPainter extends CustomPainter {
  final Color color;
  final double spacing;

  const VistaPatternPainter({
    this.color = const Color(0x14FFFFFF),
    this.spacing = 44,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final strokePaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    final dotPaint = Paint()
      ..color = color.withValues(alpha: (color.a * 1.4).clamp(0.0, 1.0))
      ..style = PaintingStyle.fill;

    // Subtle concentric rings at top-end corner
    final center = Offset(size.width * 0.14, size.height * 0.25);
    for (var r = 38.0; r < size.width * 0.85; r += 42.0) {
      canvas.drawCircle(center, r, strokePaint);
    }

    // Subtle diamond/node lattice
    final cols = (size.width / spacing).ceil() + 1;
    final rows = (size.height / spacing).ceil() + 1;
    for (var row = 0; row < rows; row++) {
      for (var col = 0; col < cols; col++) {
        final offsetX = (row.isOdd ? spacing * 0.5 : 0.0) + col * spacing;
        final offsetY = row * spacing;
        canvas.drawCircle(Offset(offsetX, offsetY), 1.4, dotPaint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant VistaPatternPainter oldDelegate) {
    return oldDelegate.color != color || oldDelegate.spacing != spacing;
  }
}

/// Tactile press-scale feedback widget respecting user animation preference.
class ScaleOnTap extends ConsumerStatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final BorderRadius? borderRadius;

  const ScaleOnTap({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.borderRadius,
  });

  @override
  ConsumerState<ScaleOnTap> createState() => _ScaleOnTapState();
}

class _ScaleOnTapState extends ConsumerState<ScaleOnTap> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final animate = ref.watch(
      appPreferencesProvider.select((s) => s.animationsEnabled),
    );
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) {
        if (animate && mounted) setState(() => _pressed = true);
      },
      onTapUp: (_) {
        if (mounted) setState(() => _pressed = false);
      },
      onTapCancel: () {
        if (mounted) setState(() => _pressed = false);
      },
      onTap: widget.onTap,
      onLongPress: widget.onLongPress,
      child: AnimatedScale(
        scale: _pressed && animate ? 0.96 : 1.0,
        duration: animate ? const Duration(milliseconds: 130) : Duration.zero,
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

/// Smooth subtle slide-up entrance for lists & cards without ever hiding content at 0 opacity.
class StaggeredEntrance extends ConsumerWidget {
  final Widget child;
  final int index;
  final Duration delayStep;

  const StaggeredEntrance({
    super.key,
    required this.child,
    this.index = 0,
    this.delayStep = const Duration(milliseconds: 35),
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final animate = ref.watch(
      appPreferencesProvider.select((s) => s.animationsEnabled),
    );
    if (!animate) return child;
    final extraMs = math.min(index, 6) * delayStep.inMilliseconds;
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 220 + extraMs),
      curve: Curves.easeOutCubic,
      builder: (context, value, widgetChild) {
        return Opacity(
          opacity: 0.9 + (0.1 * value),
          child: Transform.translate(
            offset: Offset(0, 10 * (1 - value)),
            child: widgetChild,
          ),
        );
      },
      child: child,
    );
  }
}

/// Crisp modern section header with accent indicator + optional action button.
class VistaSectionHeader extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData icon;
  final Color? accentColor;
  final String? actionLabel;
  final VoidCallback? onAction;

  const VistaSectionHeader({
    super.key,
    required this.title,
    required this.icon,
    this.subtitle,
    this.accentColor,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final color = accentColor ?? AppTheme.snappPrimary;
    return Row(
      children: [
        Container(
          width: 4,
          height: subtitle != null ? 32 : 22,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 10),
        Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 18),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.textPrimary(context),
                  fontFamily: AppTheme.persianFont,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: AppTheme.textSecondary(context),
                    fontFamily: AppTheme.persianFont,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (actionLabel != null && onAction != null)
          TextButton.icon(
            onPressed: onAction,
            icon: Text(
              actionLabel!,
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.bold,
                color: color,
                fontFamily: AppTheme.persianFont,
              ),
            ),
            label: Icon(Icons.chevron_left_rounded, size: 18, color: color),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ),
      ],
    );
  }
}

/// Encouraging empty state with layered icon badge and optional action CTA.
class VistaEmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color? accentColor;
  final String? actionLabel;
  final VoidCallback? onAction;

  const VistaEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    this.accentColor,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final color = accentColor ?? AppTheme.snappPrimary;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.1),
                shape: BoxShape.circle,
                border: Border.all(
                  color: color.withValues(alpha: 0.2),
                  width: 1.5,
                ),
              ),
              child: Icon(icon, size: 38, color: color),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: AppTheme.textPrimary(context),
                fontFamily: AppTheme.persianFont,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: AppTheme.textSecondary(context),
                height: 1.55,
                fontFamily: AppTheme.persianFont,
              ),
            ),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 18),
              ElevatedButton.icon(
                onPressed: onAction,
                icon: const Icon(Icons.arrow_back_rounded, size: 18),
                label: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Dashed border box for file uploads and action dropzones.
class VistaDashedBox extends StatelessWidget {
  final Widget child;
  final Color color;
  final double borderRadius;
  final Color? fillColor;

  const VistaDashedBox({
    super.key,
    required this.child,
    this.color = AppTheme.snappPrimary,
    this.borderRadius = 16,
    this.fillColor,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DashedRectPainter(
        color: color,
        borderRadius: borderRadius,
      ),
      child: Container(
        decoration: BoxDecoration(
          color: fillColor ?? color.withValues(alpha: 0.04),
          borderRadius: BorderRadius.circular(borderRadius),
        ),
        child: child,
      ),
    );
  }
}

class _DashedRectPainter extends CustomPainter {
  final Color color;
  final double borderRadius;

  _DashedRectPainter({required this.color, required this.borderRadius});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.4
      ..style = PaintingStyle.stroke;

    final rrect = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(borderRadius),
    );
    final path = Path()..addRRect(rrect);
    const dashLength = 7.0;
    const gapLength = 5.0;

    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = math.min(distance + dashLength, metric.length);
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance += dashLength + gapLength;
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRectPainter oldDelegate) =>
      oldDelegate.color != color || oldDelegate.borderRadius != borderRadius;
}
