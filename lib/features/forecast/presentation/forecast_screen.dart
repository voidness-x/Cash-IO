import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/theme/frosted_scaffold.dart';
import '../../../core/storage/vault_repository.dart';
import '../../../core/utils/currency_utils.dart';
import '../../../core/widgets/animated_money_bar.dart';
import '../../../core/widgets/collapsible_section.dart';
import '../../../core/widgets/luminous_card.dart';
import '../../advisory/presentation/financial_advisory_card.dart';
import '../../analytics/presentation/category_spending_donut_card.dart';
import '../../savings/presentation/savings_goal_sheets.dart';

/// Unified Insights & Forecast hub split into two calm tabs (`Overview` | `Forecast`)
/// with collapsible sections, clear user-first ordering, and interactive timeline controls.
class ForecastScreen extends StatefulWidget {
  const ForecastScreen({super.key});

  @override
  State<ForecastScreen> createState() => _ForecastScreenState();
}

class _ForecastScreenState extends State<ForecastScreen> {
  static const int _maxTimelineDays = 180;
  static const List<int> _quickMilestoneDays = [30, 60, 90, 180];

  int _selectedSubTab = 0; // 0 = Overview, 1 = Forecast
  int _selectedDay = 90;

  void _setSelectedDayFromLocalX(double localX, double canvasWidth) {
    if (canvasWidth <= 0) return;
    final progress = (localX / canvasWidth).clamp(0.0, 1.0);
    final nextDay = (progress * _maxTimelineDays).round().clamp(0, _maxTimelineDays);
    if (nextDay != _selectedDay) {
      setState(() => _selectedDay = nextDay);
    }
  }

  void _openCreateGoalSheet(BuildContext context, String currency) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.tokens.bgPrimary,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(context.tokens.radiusLg)),
      ),
      builder: (ctx) => CreateSavingsGoalSheet(baseCurrency: currency),
    );
  }

  @override
  Widget build(BuildContext context) {
    final repo = VaultRepository.instance;
    final tokens = context.tokens;
    final currency = repo.baseCurrency;
    final disableAnim = MediaQuery.disableAnimationsOf(context);

    return ListenableBuilder(
      listenable: repo,
      builder: (context, _) {
        final liquidAssetsCents = repo.totalAssetsCents;
        final pastExpenseCents = repo.last30DaysExpenseCents;
        final pastIncomeCents = repo.last30DaysIncomeCents;

        // Daily Burn & Income
        final dailyBurnCents = pastExpenseCents > 0
            ? (pastExpenseCents / 30.0).round()
            : (currency == 'IQD' ? 2500000 : 3500);
        final dailyIncomeCents = pastIncomeCents > 0
            ? (pastIncomeCents / 30.0).round()
            : (currency == 'IQD' ? 4000000 : 5000);
        final netDailyCents = dailyIncomeCents - dailyBurnCents;

        // Runway Days Calculation
        final runwayDays = dailyBurnCents > 0 && liquidAssetsCents > 0
            ? (liquidAssetsCents / dailyBurnCents).floor()
            : 0;
        final runwayMonths = runwayDays / 30.0;

        // Single-Source-of-Truth Scrubbed Projection
        final scrubberProgress = _selectedDay / _maxTimelineDays;
        final scrubbedDate = DateTime.now().add(Duration(days: _selectedDay));
        final scrubbedBalanceCents = liquidAssetsCents + (netDailyCents * _selectedDay);

        final totalFlow30d = pastIncomeCents + pastExpenseCents;
        final incomeRatio30d = totalFlow30d > 0 ? (pastIncomeCents / totalFlow30d) : 0.0;
        final net30dCents = pastIncomeCents - pastExpenseCents;

        return FrostedScaffold(
          appBar: AppBar(
            title: Text(
              'INSIGHTS & FORECAST',
              style: GoogleFonts.spaceGrotesk(
                color: tokens.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.0,
              ),
            ),
          ),
          body: Column(
            children: [
              // Clean Segmented Sub-Tab Switcher (Overview | Forecast)
              Padding(
                padding: EdgeInsets.fromLTRB(tokens.space4, tokens.space2, tokens.space4, tokens.space2),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: tokens.bgSurface,
                    borderRadius: BorderRadius.circular(tokens.radiusPill),
                    border: Border.all(color: tokens.borderSubtle),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _buildSubTabButton(
                          key: const ValueKey('insights_tab_overview'),
                          label: 'Overview',
                          isSelected: _selectedSubTab == 0,
                          tokens: tokens,
                          onTap: () {
                            if (_selectedSubTab != 0) {
                              HapticFeedback.selectionClick();
                              setState(() => _selectedSubTab = 0);
                            }
                          },
                        ),
                      ),
                      Expanded(
                        child: _buildSubTabButton(
                          key: const ValueKey('insights_tab_forecast'),
                          label: 'Forecast',
                          isSelected: _selectedSubTab == 1,
                          tokens: tokens,
                          onTap: () {
                            if (_selectedSubTab != 1) {
                              HapticFeedback.selectionClick();
                              setState(() => _selectedSubTab = 1);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              Expanded(
                child: AnimatedSwitcher(
                  duration: disableAnim ? Duration.zero : const Duration(milliseconds: 380),
                  switchInCurve: Curves.easeOutQuart,
                  switchOutCurve: Curves.easeInCubic,
                  transitionBuilder: (child, animation) {
                    if (disableAnim) return child;
                    return FadeTransition(
                      opacity: animation,
                      child: ScaleTransition(
                        scale: Tween<double>(begin: 0.98, end: 1.0).animate(animation),
                        child: child,
                      ),
                    );
                  },
                  child: _selectedSubTab == 0
                      ? _buildOverviewTab(
                          tokens: tokens,
                          currency: currency,
                          pastIncomeCents: pastIncomeCents,
                          pastExpenseCents: pastExpenseCents,
                          totalFlow30d: totalFlow30d,
                          incomeRatio30d: incomeRatio30d,
                          net30dCents: net30dCents,
                        )
                      : _buildForecastTab(
                          tokens: tokens,
                          currency: currency,
                          liquidAssetsCents: liquidAssetsCents,
                          dailyBurnCents: dailyBurnCents,
                          netDailyCents: netDailyCents,
                          runwayDays: runwayDays,
                          runwayMonths: runwayMonths,
                          scrubberProgress: scrubberProgress,
                          scrubbedDate: scrubbedDate,
                          scrubbedBalanceCents: scrubbedBalanceCents,
                        ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildOverviewTab({
    required CashIOThemeExtension tokens,
    required String currency,
    required int pastIncomeCents,
    required int pastExpenseCents,
    required int totalFlow30d,
    required double incomeRatio30d,
    required int net30dCents,
  }) {
    final repo = VaultRepository.instance;
    final totalSpent30d = pastExpenseCents;

    return ListView(
      key: const ValueKey('insights_overview_list'),
      padding: EdgeInsets.fromLTRB(tokens.space4, tokens.space2, tokens.space4, tokens.space6),
      children: [
        // 1. Spending by Category FIRST (Most actionable insight)
        StaggeredEntrance(
          index: 0,
          child: CollapsibleSection(
            storageKey: 'insights_categories',
            title: 'SPENDING BY CATEGORY',
            collapsedSummary: CurrencyUtils.format(totalSpent30d, currency: currency),
            child: CategorySpendingDonutCard(
              currency: currency,
              showHeader: false,
            ),
          ),
        ),
        SizedBox(height: tokens.space4),

        // 2. 30-Day Cashflow
        StaggeredEntrance(
          index: 1,
          child: CollapsibleSection(
            storageKey: 'insights_cashflow',
            title: '30-DAY CASHFLOW',
            collapsedSummary:
                '${net30dCents >= 0 ? '+' : ''}${CurrencyUtils.formatCompact(net30dCents, currency: currency)} net',
            child: Container(
              padding: EdgeInsets.all(tokens.space4),
              decoration: BoxDecoration(
                color: tokens.bgSurface,
                borderRadius: BorderRadius.circular(tokens.radiusMd),
                border: Border.all(color: tokens.borderSubtle),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          net30dCents >= 0 ? 'Net Surplus' : 'Net Deficit',
                          style: GoogleFonts.mukta(
                            color: tokens.textSecondary,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      Text(
                        '${net30dCents >= 0 ? '+' : ''}${CurrencyUtils.format(net30dCents, currency: currency)}',
                        style: tokens.numericStyle(
                          color: net30dCents >= 0 ? tokens.statusIncome : tokens.statusExpense,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (totalFlow30d == 0)
                    AnimatedMoneyBar(
                      value: 0.0,
                      height: 7,
                      fillColor: tokens.statusIncome,
                      glow: false,
                    )
                  else
                    AnimatedSegmentedMoneyBar(
                      height: 7,
                      segments: [
                        if (pastIncomeCents > 0)
                          MoneyBarSegment(
                            weight: pastExpenseCents > 0 ? incomeRatio30d.clamp(0.05, 0.95) : 1.0,
                            color: tokens.statusIncome,
                          ),
                        if (pastExpenseCents > 0)
                          MoneyBarSegment(
                            weight: pastIncomeCents > 0 ? (1.0 - incomeRatio30d).clamp(0.05, 0.95) : 1.0,
                            color: tokens.statusExpense,
                          ),
                      ],
                    ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            'In: +${CurrencyUtils.format(pastIncomeCents, currency: currency)}',
                            style: tokens.numericStyle(
                              color: tokens.statusIncome,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerRight,
                          child: Text(
                            'Out: -${CurrencyUtils.format(pastExpenseCents, currency: currency)}',
                            style: tokens.numericStyle(
                              color: tokens.statusExpense,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
        SizedBox(height: tokens.space4),

        // 3. Money Health (50/30/20 with distinct Needs/Wants/Savings colors)
        StaggeredEntrance(
          index: 2,
          child: CollapsibleSection(
            storageKey: 'insights_health',
            title: 'MONEY HEALTH',
            collapsedSummary: repo.last30DaysIncomeCents > 0 ? '50 / 30 / 20 balance' : null,
            child: FinancialAdvisoryCard(
              showHeader: false,
              onOpenSavingsGoals: () => _openCreateGoalSheet(context, currency),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildForecastTab({
    required CashIOThemeExtension tokens,
    required String currency,
    required int liquidAssetsCents,
    required int dailyBurnCents,
    required int netDailyCents,
    required int runwayDays,
    required double runwayMonths,
    required double scrubberProgress,
    required DateTime scrubbedDate,
    required int scrubbedBalanceCents,
  }) {
    return ListView(
      key: const ValueKey('insights_forecast_list'),
      padding: EdgeInsets.fromLTRB(tokens.space4, tokens.space2, tokens.space4, tokens.space6),
      children: [
        // 1. Single Luminous Safety Buffer Card (No duplicate in Money Health)
        StaggeredEntrance(
          index: 0,
          child: LuminousCard(
            isHero: true,
            glowColor: netDailyCents >= 0 ? tokens.accentGold : tokens.statusExpense,
            padding: EdgeInsets.all(tokens.space4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.shield_outlined, size: 15, color: tokens.accentGold),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'SAFETY BUFFER',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.spaceGrotesk(
                          color: tokens.textSecondary,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.9,
                        ),
                      ),
                    ),
                    Text(
                      '≈ ${runwayMonths.toStringAsFixed(1)} mo',
                      style: GoogleFonts.mukta(
                        color: tokens.textTertiary,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: tokens.space2),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.baseline,
                  textBaseline: TextBaseline.alphabetic,
                  children: [
                    Text(
                      '$runwayDays',
                      style: tokens.numericStyle(
                        color: tokens.textPrimary,
                        fontSize: 38,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(width: tokens.space2),
                    Expanded(
                      child: Text(
                        'days of expenses covered',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.mukta(
                          color: tokens.textSecondary,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: tokens.space3),
                Divider(color: tokens.borderSubtle, height: 1),
                SizedBox(height: tokens.space3),
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Daily Spending',
                            style: GoogleFonts.mukta(color: tokens.textTertiary, fontSize: 11.5, fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 2),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              '-${CurrencyUtils.formatCompact(dailyBurnCents, currency: currency, showSymbol: true)} / day',
                              style: tokens.numericStyle(
                                color: tokens.statusExpense,
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(width: 1, height: 28, color: tokens.borderSubtle),
                    SizedBox(width: tokens.space3),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Daily Net Change',
                            style: GoogleFonts.mukta(color: tokens.textTertiary, fontSize: 11.5, fontWeight: FontWeight.w600),
                          ),
                          const SizedBox(height: 2),
                          FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              '${netDailyCents >= 0 ? '+' : ''}${CurrencyUtils.formatCompact(netDailyCents, currency: currency, showSymbol: true)} / day',
                              style: tokens.numericStyle(
                                color: netDailyCents >= 0 ? tokens.statusIncome : tokens.statusExpense,
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
        SizedBox(height: tokens.space4),

        // 2. Collapsible Future Balance Timeline with Compact 30d/60d/90d/180d Pills
        StaggeredEntrance(
          index: 1,
          child: CollapsibleSection(
            storageKey: 'insights_timeline',
            title: 'FUTURE BALANCE TIMELINE',
            collapsedSummary:
                '+${_selectedDay}d · ${CurrencyUtils.formatCompact(scrubbedBalanceCents, currency: currency, showSymbol: true)}',
            trailing: Text(
              'Drag to inspect',
              style: GoogleFonts.mukta(color: tokens.textTertiary, fontSize: 11),
            ),
            child: Container(
              decoration: BoxDecoration(
                color: tokens.bgSurface,
                borderRadius: BorderRadius.circular(tokens.radiusMd),
                border: Border.all(color: tokens.borderSubtle),
              ),
              padding: EdgeInsets.all(tokens.space4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Live Inspection Readout (borderless elevated surface)
                  Container(
                    key: const ValueKey('forecast_projection_box'),
                    padding: EdgeInsets.symmetric(horizontal: tokens.space4, vertical: tokens.space3),
                    decoration: BoxDecoration(
                      color: tokens.bgSurfaceElevated,
                      borderRadius: BorderRadius.circular(tokens.radiusSm),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'PROJECTION: +$_selectedDay DAYS',
                                style: GoogleFonts.spaceGrotesk(
                                  color: tokens.accentGold,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 0.8,
                                ),
                              ),
                              Text(
                                '${_monthName(scrubbedDate.month)} ${scrubbedDate.day}, ${scrubbedDate.year}',
                                style: GoogleFonts.mukta(
                                  color: tokens.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerRight,
                            child: Text(
                              CurrencyUtils.format(scrubbedBalanceCents, currency: currency),
                              style: tokens.numericStyle(
                                color: scrubbedBalanceCents >= 0 ? tokens.statusIncome : tokens.statusExpense,
                                fontSize: 17,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: tokens.space3),

                  // Compact Milestone Pill Switcher replacing 4 stacked cards
                  Row(
                    children: _quickMilestoneDays.map((day) {
                      final isSelected = _selectedDay == day;
                      return Expanded(
                        child: Padding(
                          padding: EdgeInsets.only(right: day == _quickMilestoneDays.last ? 0 : 6),
                          child: InkWell(
                            key: ValueKey('forecast_pill_${day}d'),
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _selectedDay = day);
                            },
                            borderRadius: BorderRadius.circular(tokens.radiusPill),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 240),
                              curve: Curves.easeOutQuart,
                              padding: const EdgeInsets.symmetric(vertical: 6),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? tokens.accentGold
                                    : tokens.bgSurfaceElevated,
                                borderRadius: BorderRadius.circular(tokens.radiusPill),
                              ),
                              child: Text(
                                '${day}d',
                                textAlign: TextAlign.center,
                                style: tokens.numericStyle(
                                  color: isSelected ? tokens.bgPrimary : tokens.textSecondary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  SizedBox(height: tokens.space4),

                  // Interactive Canvas
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final canvasWidth = constraints.maxWidth;
                      return GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onHorizontalDragUpdate: (details) =>
                            _setSelectedDayFromLocalX(details.localPosition.dx, canvasWidth),
                        onTapDown: (details) {
                          HapticFeedback.selectionClick();
                          _setSelectedDayFromLocalX(details.localPosition.dx, canvasWidth);
                        },
                        child: SizedBox(
                          height: 140,
                          width: double.infinity,
                          child: CustomPaint(
                            painter: _InteractiveForecastPainter(
                              progress: scrubberProgress,
                              liquidAssetsCents: liquidAssetsCents,
                              netDailyCents: netDailyCents,
                              maxDays: _maxTimelineDays,
                              curveColor: netDailyCents >= 0 ? tokens.statusIncome : tokens.statusExpense,
                              scrubberColor: tokens.accentGold,
                              gridColor: tokens.borderSubtle,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  SizedBox(height: tokens.space2),

                  // Linear Axis Ticks matching 0%, 25%, 50%, 75%, 100% of 180 days
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Today', style: GoogleFonts.spaceGrotesk(color: tokens.textTertiary, fontSize: 10, fontWeight: FontWeight.w600)),
                      Text('+45d', style: GoogleFonts.spaceGrotesk(color: tokens.textTertiary, fontSize: 10, fontWeight: FontWeight.w600)),
                      Text('+90d', style: GoogleFonts.spaceGrotesk(color: tokens.textTertiary, fontSize: 10, fontWeight: FontWeight.w600)),
                      Text('+135d', style: GoogleFonts.spaceGrotesk(color: tokens.textTertiary, fontSize: 10, fontWeight: FontWeight.w600)),
                      Text('+180d', style: GoogleFonts.spaceGrotesk(color: tokens.textTertiary, fontSize: 10, fontWeight: FontWeight.w600)),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSubTabButton({
    required Key key,
    required String label,
    required bool isSelected,
    required CashIOThemeExtension tokens,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      key: key,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutQuart,
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 12),
        decoration: BoxDecoration(
          color: isSelected ? tokens.accentGold : Colors.transparent,
          borderRadius: BorderRadius.circular(tokens.radiusPill),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: GoogleFonts.spaceGrotesk(
            color: isSelected ? tokens.bgPrimary : tokens.textSecondary,
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  String _monthName(int month) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return months[(month - 1).clamp(0, 11)];
  }
}

/// Custom Canvas Painter rendering interactive forecast curve and vertical scrubber
class _InteractiveForecastPainter extends CustomPainter {
  final double progress;
  final int liquidAssetsCents;
  final int netDailyCents;
  final int maxDays;
  final Color curveColor;
  final Color scrubberColor;
  final Color gridColor;

  const _InteractiveForecastPainter({
    required this.progress,
    required this.liquidAssetsCents,
    required this.netDailyCents,
    required this.maxDays,
    required this.curveColor,
    required this.scrubberColor,
    required this.gridColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1.0
      ..style = PaintingStyle.stroke;

    canvas.drawLine(Offset(0, size.height * 0.25), Offset(size.width, size.height * 0.25), gridPaint);
    canvas.drawLine(Offset(0, size.height * 0.50), Offset(size.width, size.height * 0.50), gridPaint);
    canvas.drawLine(Offset(0, size.height * 0.75), Offset(size.width, size.height * 0.75), gridPaint);

    final startVal = liquidAssetsCents.toDouble();
    final endVal = startVal + (netDailyCents * maxDays);
    final minVal = min(startVal, endVal);
    final maxVal = max(startVal, endVal);
    final range = (maxVal - minVal).abs() > 0 ? (maxVal - minVal).abs() : 1.0;

    double getY(double t) {
      final val = startVal + (netDailyCents * (t * maxDays));
      final norm = (val - minVal) / range;
      return size.height * (0.85 - (norm * 0.70));
    }

    final path = Path();
    final fillPath = Path();

    const stepCount = 30;
    path.moveTo(0, getY(0));
    fillPath.moveTo(0, size.height);
    fillPath.lineTo(0, getY(0));

    for (int i = 1; i <= stepCount; i++) {
      final t = i / stepCount;
      final x = t * size.width;
      final y = getY(t);
      path.lineTo(x, y);
      fillPath.lineTo(x, y);
    }

    fillPath.lineTo(size.width, size.height);
    fillPath.close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [curveColor.withValues(alpha: 0.18), Colors.transparent],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill;

    canvas.drawPath(fillPath, fillPaint);

    final strokePaint = Paint()
      ..color = curveColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;

    canvas.drawPath(path, strokePaint);

    final scrubberX = progress * size.width;
    final scrubberY = getY(progress);

    final scrubberLinePaint = Paint()
      ..color = scrubberColor.withValues(alpha: 0.75)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    canvas.drawLine(Offset(scrubberX, 0), Offset(scrubberX, size.height), scrubberLinePaint);

    final glowPaint = Paint()
      ..color = scrubberColor.withValues(alpha: 0.25)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(scrubberX, scrubberY), 10.0, glowPaint);

    final dotPaint = Paint()
      ..color = scrubberColor
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(scrubberX, scrubberY), 5.0, dotPaint);

    final dotBorderPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawCircle(Offset(scrubberX, scrubberY), 5.0, dotBorderPaint);
  }

  @override
  bool shouldRepaint(covariant _InteractiveForecastPainter oldDelegate) {
    return oldDelegate.progress != progress ||
        oldDelegate.liquidAssetsCents != liquidAssetsCents ||
        oldDelegate.netDailyCents != netDailyCents;
  }
}
