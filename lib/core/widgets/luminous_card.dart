import 'dart:math';
import 'package:flutter/material.dart';
import '../theme/tokens.dart';

/// A refined, softly luminous card surface featuring a slow, natural breathing
/// sheen highlight and subtle ambient glow—giving hero cards a calm signature
/// presence without harsh neon borders.
class LuminousCard extends StatefulWidget {
  final Widget child;
  final Color? glowColor;
  final EdgeInsetsGeometry? padding;
  final double? borderRadius;
  final bool animateGlow;
  final bool isHero;

  const LuminousCard({
    super.key,
    required this.child,
    this.glowColor,
    this.padding,
    this.borderRadius,
    this.animateGlow = true,
    this.isHero = true,
  });

  @override
  State<LuminousCard> createState() => _LuminousCardState();
}

class _LuminousCardState extends State<LuminousCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _sheenController;
  late final Animation<double> _sheenCurve;

  @override
  void initState() {
    super.initState();
    _sheenController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    );
    _sheenCurve = CurvedAnimation(
      parent: _sheenController,
      curve: Curves.easeInOutSine,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncAnimation();
  }

  @override
  void didUpdateWidget(covariant LuminousCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animateGlow != widget.animateGlow) {
      _syncAnimation();
    }
  }

  void _syncAnimation() {
    final disableAnim = MediaQuery.disableAnimationsOf(context);
    if (widget.animateGlow && !disableAnim) {
      if (!_sheenController.isAnimating) {
        _sheenController.repeat(reverse: true);
      }
    } else {
      if (_sheenController.isAnimating) {
        _sheenController.stop();
      }
      _sheenController.value = 0.35;
    }
  }

  @override
  void dispose() {
    _sheenController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final color = widget.glowColor ?? tokens.accentGold;
    final radius = widget.borderRadius ??
        (widget.isHero ? tokens.radiusLg : tokens.radiusMd);

    return AnimatedBuilder(
      animation: _sheenCurve,
      builder: (context, child) {
        final t = _sheenCurve.value;
        final rimAlpha = widget.isHero ? (0.18 + 0.12 * t) : (0.12 + 0.08 * t);
        final shadowAlpha = widget.isHero ? (0.09 + 0.06 * t) : 0.06;

        return Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(radius),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Color.alphaBlend(
                  color.withValues(alpha: widget.isHero ? 0.08 : 0.04),
                  tokens.bgSurface,
                ),
                tokens.bgSurface,
              ],
            ),
            border: Border.all(
              color: color.withValues(alpha: rimAlpha),
              width: 1.0,
            ),
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: shadowAlpha),
                blurRadius: widget.isHero ? 26 : 16,
                spreadRadius: 0,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(radius),
            child: Stack(
              children: [
                Positioned.fill(
                  child: IgnorePointer(
                    child: CustomPaint(
                      painter: _LuminousSheenPainter(
                        progress: t,
                        glowColor: color,
                        isHero: widget.isHero,
                      ),
                    ),
                  ),
                ),
                if (widget.padding != null)
                  Padding(padding: widget.padding!, child: child)
                else
                  child!,
              ],
            ),
          ),
        );
      },
      child: widget.child,
    );
  }
}

class _LuminousSheenPainter extends CustomPainter {
  final double progress;
  final Color glowColor;
  final bool isHero;

  const _LuminousSheenPainter({
    required this.progress,
    required this.glowColor,
    required this.isHero,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    // Slow horizontal + subtle vertical drift across upper half of the card
    final driftX = size.width * (0.22 + 0.56 * progress);
    final driftY = size.height * (0.12 + 0.10 * sin(progress * pi));
    final radius = max(size.width, size.height) * 0.65;

    final sheenAlpha = isHero ? (0.06 + 0.05 * progress) : (0.04 + 0.03 * progress);

    final paint = Paint()
      ..shader = RadialGradient(
        colors: [
          glowColor.withValues(alpha: sheenAlpha),
          glowColor.withValues(alpha: sheenAlpha * 0.35),
          Colors.transparent,
        ],
        stops: const [0.0, 0.45, 1.0],
      ).createShader(Rect.fromCircle(center: Offset(driftX, driftY), radius: radius));

    canvas.drawCircle(Offset(driftX, driftY), radius, paint);
  }

  @override
  bool shouldRepaint(covariant _LuminousSheenPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.glowColor != glowColor ||
      oldDelegate.isHero != isHero;
}
