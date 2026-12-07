import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/storage/vault_repository.dart';
import '../../../core/utils/currency_utils.dart';

/// Interactive Category Spending Donut Chart Card with touch inspection
/// and a clean ranked category breakdown.
class CategorySpendingDonutCard extends StatefulWidget {
  final String currency;
  final bool showHeader;

  const CategorySpendingDonutCard({
    super.key,
    required this.currency,
    this.showHeader = true,
  });

  @override
  State<CategorySpendingDonutCard> createState() => _CategorySpendingDonutCardState();
}

class _CategorySpendingDonutCardState extends State<CategorySpendingDonutCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animController;
  late final Animation<double> _sweepAnimation;
  int? _hoveredIndex;

  // Calm, harmonious dark/light palette for category slices
  static const List<Color> _palette = [
    Color(0xFF60A5FA), // Soft Sky Blue
    Color(0xFFF87171), // Soft Coral
    Color(0xFF34D399), // Calm Emerald
    Color(0xFFFBBF24), // Warm Amber
    Color(0xFFA78BFA), // Soft Lavender
    Color(0xFF2DD4BF), // Mint Teal
    Color(0xFF94A3B8), // Cool Slate
  ];

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1050),
    );
    _sweepAnimation = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutQuart,
    );
    _animController.forward();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  String _cleanName(String raw) {
    return raw
        .replaceFirst(RegExp(r'^(Expenses|Income):\s*', caseSensitive: false), '')
        .trim();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final repo = VaultRepository.instance;
    final spendingMap = repo.getCategorySpendingCents(days: 30);
    final totalSpentCents = spendingMap.values.fold<int>(0, (sum, v) => sum + v);

    final entries = spendingMap.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Container(
      decoration: BoxDecoration(
        color: tokens.bgSurface,
        borderRadius: BorderRadius.circular(tokens.radiusMd),
        border: Border.all(color: tokens.borderSubtle),
      ),
      padding: EdgeInsets.all(tokens.space4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.showHeader) ...[
            Row(
              children: [
                Icon(Icons.pie_chart_outline_rounded, size: 16, color: tokens.accentGold),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'SPENDING BY CATEGORY',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.spaceGrotesk(
                      color: tokens.textSecondary,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.0,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: tokens.bgSurfaceElevated,
                    borderRadius: BorderRadius.circular(tokens.radiusPill),
                  ),
                  child: Text(
                    '30 Days',
                    style: GoogleFonts.mukta(
                      color: tokens.textSecondary,
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: tokens.space4),
          ],

          if (entries.isEmpty || totalSpentCents <= 0) ...[
            Container(
              padding: EdgeInsets.all(tokens.space5),
              alignment: Alignment.center,
              child: Column(
                children: [
                  Icon(Icons.insights_rounded, size: 34, color: tokens.textTertiary),
                  const SizedBox(height: 8),
                  Text(
                    'No expenses recorded in the last 30 days',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.spaceGrotesk(
                      color: tokens.textSecondary,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Tap "Spend" on Home to log purchases and view your breakdown.',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.mukta(color: tokens.textTertiary, fontSize: 11.5),
                  ),
                ],
              ),
            ),
          ] else ...[
            // Donut Chart + Center Label
            Center(
              child: SizedBox(
                width: 188,
                height: 188,
                child: AnimatedBuilder(
                  animation: _sweepAnimation,
                  builder: (context, _) {
                    return Stack(
                      alignment: Alignment.center,
                      children: [
                        CustomPaint(
                          size: const Size(188, 188),
                          painter: _DonutChartPainter(
                            entries: entries,
                            totalCents: totalSpentCents,
                            sweepProgress: _sweepAnimation.value,
                            hoveredIndex: _hoveredIndex,
                            colors: _palette,
                          ),
                        ),
                        // Center Readout
                        Padding(
                          padding: const EdgeInsets.all(26.0),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                _hoveredIndex != null && _hoveredIndex! < entries.length
                                    ? _cleanName(entries[_hoveredIndex!].key).toUpperCase()
                                    : 'TOTAL SPENT',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.spaceGrotesk(
                                  color: tokens.textTertiary,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.8,
                                ),
                              ),
                              const SizedBox(height: 2),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  _hoveredIndex != null && _hoveredIndex! < entries.length
                                      ? CurrencyUtils.format(entries[_hoveredIndex!].value, currency: widget.currency)
                                      : CurrencyUtils.format(totalSpentCents, currency: widget.currency),
                                  style: tokens.numericStyle(
                                    color: tokens.textPrimary,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                              if (_hoveredIndex != null && _hoveredIndex! < entries.length)
                                Text(
                                  '${((entries[_hoveredIndex!].value / totalSpentCents) * 100).toStringAsFixed(1)}%',
                                  style: GoogleFonts.mukta(
                                    color: tokens.statusExpense,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
            ),
            SizedBox(height: tokens.space4),

            // Clean Ranked Category Breakdown
            Divider(color: tokens.borderSubtle, height: 1),
            const SizedBox(height: 8),
            Column(
              children: entries.asMap().entries.map((item) {
                final idx = item.key;
                final cat = item.value;
                final color = _palette[idx % _palette.length];
                final isSelected = _hoveredIndex == idx;
                final pct = (cat.value / totalSpentCents) * 100;

                return InkWell(
                  onTap: () {
                    HapticFeedback.selectionClick();
                    setState(() {
                      _hoveredIndex = isSelected ? null : idx;
                    });
                  },
                  borderRadius: BorderRadius.circular(tokens.radiusSm),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 240),
                    curve: Curves.easeOutQuart,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? color.withValues(alpha: 0.12)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(tokens.radiusSm),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 9,
                          height: 9,
                          decoration: BoxDecoration(
                            color: color,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            _cleanName(cat.key),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.mukta(
                              color: isSelected ? tokens.textPrimary : tokens.textSecondary,
                              fontSize: 13,
                              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          CurrencyUtils.format(cat.value, currency: widget.currency),
                          style: tokens.numericStyle(
                            color: tokens.textPrimary,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          width: 34,
                          child: Text(
                            '${pct.toStringAsFixed(0)}%',
                            textAlign: TextAlign.right,
                            style: tokens.numericStyle(
                              color: tokens.textTertiary,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }
}

class _DonutChartPainter extends CustomPainter {
  final List<MapEntry<String, int>> entries;
  final int totalCents;
  final double sweepProgress;
  final int? hoveredIndex;
  final List<Color> colors;

  _DonutChartPainter({
    required this.entries,
    required this.totalCents,
    required this.sweepProgress,
    required this.hoveredIndex,
    required this.colors,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (entries.isEmpty || totalCents <= 0) return;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - 10;
    const baseStrokeWidth = 22.0;
    final totalSweep = 2 * pi * sweepProgress;

    double currentAngle = -pi / 2;

    for (int i = 0; i < entries.length; i++) {
      final value = entries[i].value;
      final sweepAngle = (value / totalCents) * totalSweep;
      final isHovered = hoveredIndex == i;
      final color = colors[i % colors.length];

      final paint = Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = isHovered ? baseStrokeWidth + 5 : baseStrokeWidth
        ..strokeCap = StrokeCap.butt;

      final gap = entries.length > 1 ? 0.04 : 0.0;
      final actualSweep = max(0.0, sweepAngle - gap);

      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        currentAngle + (gap / 2),
        actualSweep,
        false,
        paint,
      );

      currentAngle += sweepAngle;
    }
  }

  @override
  bool shouldRepaint(covariant _DonutChartPainter oldDelegate) {
    return oldDelegate.sweepProgress != sweepProgress ||
        oldDelegate.hoveredIndex != hoveredIndex ||
        oldDelegate.totalCents != totalCents;
  }
}
