import 'package:flutter/material.dart';

import '../../config/theme/app_colors.dart';

class SenseMark extends StatelessWidget {
  const SenseMark({super.key, this.size = 72, this.onBrand = false});

  final double size;
  final bool onBrand;

  @override
  Widget build(BuildContext context) {
    final mark = onBrand ? Colors.white : const Color(0xFF159F9F);
    return ShieldEyeMark(size: size, color: mark);
  }
}

/// Official Cyber Sense hexagon mark (teal S + eye). Same asset on every screen.
class ShieldEyeMark extends StatelessWidget {
  const ShieldEyeMark({super.key, this.size = 72, this.color = const Color(0xFF159F9F)});

  final double size;
  final Color color;

  static const asset = 'assets/images/brand_logo.png';

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      asset,
      width: size,
      height: size,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.high,
      isAntiAlias: true,
      gaplessPlayback: true,
    );
  }
}

class BrandLockup extends StatelessWidget {
  const BrandLockup({super.key, this.markSize = 72, this.onBrand = false, this.showTagline = false, this.tagline});

  final double markSize;
  final bool onBrand;
  final bool showTagline;
  final String? tagline;

  @override
  Widget build(BuildContext context) {
    final titleColor = onBrand ? Colors.white : Theme.of(context).colorScheme.onSurface;
    final subColor = onBrand ? Colors.white.withValues(alpha: 0.82) : Theme.of(context).textTheme.bodySmall?.color;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        SenseMark(size: markSize, onBrand: onBrand),
        SizedBox(height: markSize * 0.28),
        Text(
          'Cyber Sense',
          style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: titleColor, letterSpacing: -0.4),
        ),
        if (showTagline && tagline != null) ...[
          const SizedBox(height: 8),
          Text(tagline!, textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: subColor)),
        ],
      ],
    );
  }
}

class BrandBackdrop extends StatelessWidget {
  const BrandBackdrop({super.key, required this.child, this.brand = false});

  final Widget child;
  final bool brand;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: brand
            ? AppColors.splashGradient
            : LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: dark
                    ? const [Color(0xFF0B181A), Color(0xFF071214)]
                    : const [Color(0xFFE7F4F3), Color(0xFFF3F7F7)],
              ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -80,
            right: -40,
            child: _Glow(size: 220, color: brand ? Colors.white.withValues(alpha: 0.08) : AppColors.primary.withValues(alpha: dark ? 0.18 : 0.08)),
          ),
          Positioned(
            bottom: -60,
            left: -30,
            child: _Glow(size: 180, color: AppColors.accent.withValues(alpha: brand ? 0.16 : (dark ? 0.12 : 0.08))),
          ),
          child,
        ],
      ),
    );
  }
}

class _Glow extends StatelessWidget {
  const _Glow({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(shape: BoxShape.circle, color: color),
      ),
    );
  }
}
