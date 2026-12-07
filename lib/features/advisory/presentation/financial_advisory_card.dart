import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/storage/vault_repository.dart';
import '../../../core/services/financial_advisory_service.dart';
import '../../../core/widgets/animated_money_bar.dart';

/// Privacy-first on-device financial advisory card with distinct 50/30/20 colors
/// and calm, plain-language guidance.
class FinancialAdvisoryCard extends StatelessWidget {
  final VoidCallback? onOpenAnalytics;
  final VoidCallback? onOpenSavingsGoals;
  final VoidCallback? onOpenMoveBudget;
  final bool showHeader;

  const FinancialAdvisoryCard({
    super.key,
    this.onOpenAnalytics,
    this.onOpenSavingsGoals,
    this.onOpenMoveBudget,
    this.showHeader = true,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final repo = VaultRepository.instance;
    final advisory = FinancialAdvisoryService.instance;

    final ruleResult = advisory.evaluate503020Rule(repo);
    final suggestions = advisory.generateSuggestions(repo);
    final topSuggestion = suggestions.isNotEmpty ? suggestions.first : null;

    final needsPct = (ruleResult.needsRatio * 100).toInt().clamp(0, 100);
    final wantsPct = (ruleResult.wantsRatio * 100).toInt().clamp(0, 100);
    final savingsPct = (100 - needsPct - wantsPct).clamp(0, 100);

    final needsColor = tokens.statusNeeds;
    final wantsColor = tokens.statusExpense;
    final savingsColor = tokens.statusIncome;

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
          if (showHeader) ...[
            Row(
              children: [
                Icon(Icons.auto_awesome, size: 15, color: tokens.accentGold),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'MONEY HEALTH',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.spaceGrotesk(
                      color: tokens.textSecondary,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: tokens.space3),
          ],

          // 50/30/20 Bar with 3 distinct colors (Needs Blue, Wants Coral, Savings Emerald)
          AnimatedSegmentedMoneyBar(
            height: 7,
            segments: [
              if (needsPct > 0) MoneyBarSegment(weight: needsPct.toDouble(), color: needsColor),
              if (wantsPct > 0) MoneyBarSegment(weight: wantsPct.toDouble(), color: wantsColor),
              if (savingsPct > 0 || (needsPct == 0 && wantsPct == 0))
                MoneyBarSegment(
                  weight: (savingsPct > 0 ? savingsPct : 100).toDouble(),
                  color: savingsColor,
                ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 14,
            runSpacing: 6,
            children: [
              _buildRatioDot('Needs $needsPct%', needsColor, tokens),
              _buildRatioDot('Wants $wantsPct%', wantsColor, tokens),
              _buildRatioDot('Savings $savingsPct%', savingsColor, tokens),
            ],
          ),

          if (topSuggestion != null) ...[
            SizedBox(height: tokens.space3),
            Container(
              padding: EdgeInsets.all(tokens.space3),
              decoration: BoxDecoration(
                color: _getSeverityColor(topSuggestion.severity, tokens).withValues(alpha: 0.09),
                borderRadius: BorderRadius.circular(tokens.radiusSm),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    topSuggestion.icon,
                    size: 18,
                    color: _getSeverityColor(topSuggestion.severity, tokens),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          topSuggestion.title,
                          style: GoogleFonts.spaceGrotesk(
                            color: tokens.textPrimary,
                            fontWeight: FontWeight.w700,
                            fontSize: 12.5,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          topSuggestion.description,
                          style: GoogleFonts.mukta(
                            color: tokens.textSecondary,
                            fontSize: 12.5,
                            height: 1.35,
                          ),
                        ),
                        if (topSuggestion.actionLabel != null) ...[
                          const SizedBox(height: 6),
                          InkWell(
                            onTap: () {
                              HapticFeedback.lightImpact();
                              if (topSuggestion.actionRoute == 'create_savings_goal' ||
                                  topSuggestion.actionRoute == 'savings_goals') {
                                onOpenSavingsGoals?.call();
                              } else if (topSuggestion.actionRoute == 'move_budget') {
                                onOpenMoveBudget?.call();
                              } else {
                                onOpenAnalytics?.call();
                              }
                            },
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Flexible(
                                  child: Text(
                                    topSuggestion.actionLabel!,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.spaceGrotesk(
                                      color: tokens.accentGold,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 11.5,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Icon(Icons.arrow_forward_rounded, size: 13, color: tokens.accentGold),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRatioDot(String label, Color color, CashIOThemeExtension tokens) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: GoogleFonts.mukta(
            color: tokens.textSecondary,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Color _getSeverityColor(SuggestionSeverity severity, CashIOThemeExtension tokens) {
    switch (severity) {
      case SuggestionSeverity.critical:
        return tokens.statusExpense;
      case SuggestionSeverity.warning:
        return tokens.accentGold;
      case SuggestionSeverity.tip:
        return tokens.statusIncome;
      case SuggestionSeverity.info:
        return tokens.accentChampagne;
    }
  }
}
