import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/models/finance_models.dart';
import '../../../core/storage/vault_repository.dart';
import '../../../core/services/financial_advisory_service.dart';
import '../../../core/utils/currency_utils.dart';
import '../../../core/widgets/animated_money_bar.dart';
import '../../../core/widgets/collapsible_section.dart';
import 'savings_goal_sheets.dart';

/// Interactive Wish-List & Savings Goals deck + Spare-Change Round-Up Simulator (100% Overflow Safe)
class SavingsGoalsDeck extends StatelessWidget {
  final String currency;

  const SavingsGoalsDeck({super.key, required this.currency});

  void _openCreateOrEditGoalSheet(BuildContext context, {SavingsGoalModel? existingGoal}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.tokens.bgPrimary,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(context.tokens.radiusLg)),
      ),
      builder: (ctx) => CreateSavingsGoalSheet(
        baseCurrency: currency,
        existingGoal: existingGoal,
      ),
    );
  }

  void _openDepositSheet(BuildContext context, SavingsGoalModel goal) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.tokens.bgPrimary,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(context.tokens.radiusLg)),
      ),
      builder: (ctx) => DepositToGoalSheet(goal: goal, baseCurrency: currency),
    );
  }

  void _openPurchasedSheet(BuildContext context, SavingsGoalModel goal) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.tokens.bgPrimary,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(context.tokens.radiusLg)),
      ),
      builder: (ctx) => MarkGoalPurchasedSheet(goal: goal, baseCurrency: currency),
    );
  }

  Future<void> _confirmDeleteGoal(BuildContext context, SavingsGoalModel goal) async {
    final tokens = context.tokens;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: tokens.bgSurface,
        title: Text(
          'Delete "${goal.name}"?',
          style: GoogleFonts.spaceGrotesk(color: tokens.textPrimary, fontWeight: FontWeight.w800),
        ),
        content: Text(
          'This removes the goal from your wish list. Your wallet balances remain untouched.',
          style: GoogleFonts.mukta(color: tokens.textSecondary, fontSize: 13),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(
              backgroundColor: tokens.statusExpense,
              foregroundColor: Colors.white,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await VaultRepository.instance.deleteSavingsGoal(goal.id);
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final repo = VaultRepository.instance;

    return ListenableBuilder(
      listenable: repo,
      builder: (context, _) {
        final goals = repo.savingsGoals;
        final activeGoals = goals.where((g) => !g.isPurchased).toList();
        final totalTargetCents = activeGoals.fold<int>(0, (sum, g) => sum + g.targetAmountCents);
        final totalSavedCents = activeGoals.fold<int>(0, (sum, g) => sum + g.currentBalanceCents);
        final overallProgress = totalTargetCents > 0
            ? (totalSavedCents / totalTargetCents).clamp(0.0, 1.0)
            : 0.0;
        final simulatedRoundUps =
            FinancialAdvisoryService.instance.calculateSimulatedRoundUpsCents(repo);

        return CollapsibleSection(
          storageKey: 'wallets_goals',
          title: 'WISH LIST & SAVINGS GOALS',
          collapsedSummary: '${goals.length} ${goals.length == 1 ? 'goal' : 'goals'}',
          trailing: goals.isNotEmpty
              ? TextButton.icon(
                  onPressed: () => _openCreateOrEditGoalSheet(context),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    visualDensity: VisualDensity.compact,
                  ),
                  icon: Icon(Icons.add, size: 15, color: tokens.accentGold),
                  label: Text(
                    'New Goal',
                    style: GoogleFonts.spaceGrotesk(
                      color: tokens.accentGold,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                )
              : null,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (goals.isEmpty) ...[
                Container(
                  key: const ValueKey('savings_empty_card'),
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
                          Icon(Icons.shopping_bag_outlined, size: 26, color: tokens.textTertiary),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Start your Wish List & Savings Goals',
                                  style: GoogleFonts.spaceGrotesk(
                                    color: tokens.textPrimary,
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  'Save up for things you want to buy or an emergency reserve.',
                                  style: GoogleFonts.mukta(color: tokens.textSecondary, fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.tonalIcon(
                          onPressed: () => _openCreateOrEditGoalSheet(context),
                          icon: Icon(Icons.add, size: 16, color: tokens.accentGold),
                          label: Text(
                            'Add First Goal',
                            style: GoogleFonts.spaceGrotesk(
                              color: tokens.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor: tokens.bgSurfaceElevated,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ] else ...[
                // Overall Wish-List Progress Summary Banner
                Container(
                  key: const ValueKey('wishlist_summary_banner'),
                  margin: EdgeInsets.only(bottom: tokens.space3),
                  padding: EdgeInsets.all(tokens.space3),
                  decoration: BoxDecoration(
                    color: tokens.bgSurfaceElevated,
                    borderRadius: BorderRadius.circular(tokens.radiusMd),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'WISH LIST PROGRESS (${activeGoals.length} active)',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.spaceGrotesk(
                                color: tokens.textSecondary,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.7,
                              ),
                            ),
                          ),
                          Text(
                            '${(overallProgress * 100).toStringAsFixed(0)}%',
                            style: tokens.numericStyle(
                              color: tokens.statusIncome,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      AnimatedMoneyBar(
                        value: overallProgress,
                        height: 6,
                        fillColor: tokens.statusIncome,
                        glow: false,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Saved ${CurrencyUtils.format(totalSavedCents, currency: currency)} of ${CurrencyUtils.format(totalTargetCents, currency: currency)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.mukta(color: tokens.textSecondary, fontSize: 11.5),
                      ),
                    ],
                  ),
                ),

                // Individual Goal Cards
                ...goals.map((goal) {
                  final progress = goal.progressPercentage;
                  final isFullyFunded = goal.currentBalanceCents >= goal.targetAmountCents;

                  return Container(
                    margin: EdgeInsets.only(bottom: tokens.space3),
                    padding: EdgeInsets.all(tokens.space4),
                    decoration: BoxDecoration(
                      color: tokens.bgSurface,
                      borderRadius: BorderRadius.circular(tokens.radiusMd),
                      border: Border.all(
                        color: goal.isPurchased
                            ? tokens.accentGold.withValues(alpha: 0.35)
                            : (isFullyFunded
                                ? tokens.statusIncome.withValues(alpha: 0.45)
                                : tokens.borderSubtle),
                        width: 1.0,
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: tokens.bgSurfaceElevated,
                                borderRadius: BorderRadius.circular(tokens.radiusSm),
                              ),
                              child: Icon(
                                goal.isPurchased ? Icons.check_circle_rounded : goal.icon,
                                color: goal.isPurchased ? tokens.accentGold : tokens.statusIncome,
                                size: 18,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Flexible(
                                        child: Text(
                                          goal.name,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: GoogleFonts.mukta(
                                            color: tokens.textPrimary,
                                            fontWeight: FontWeight.w700,
                                            fontSize: 14,
                                            decoration: goal.isPurchased
                                                ? TextDecoration.lineThrough
                                                : TextDecoration.none,
                                          ),
                                        ),
                                      ),
                                      if (goal.isPurchased) ...[
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                          decoration: BoxDecoration(
                                            color: tokens.accentGold.withValues(alpha: 0.16),
                                            borderRadius: BorderRadius.circular(tokens.radiusXs),
                                          ),
                                          child: Text(
                                            'BOUGHT',
                                            style: GoogleFonts.spaceGrotesk(
                                              color: tokens.accentGold,
                                              fontSize: 8.5,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                        ),
                                      ] else if (goal.isLocked) ...[
                                        const SizedBox(width: 6),
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                                          decoration: BoxDecoration(
                                            color: tokens.accentGold.withValues(alpha: 0.15),
                                            borderRadius: BorderRadius.circular(tokens.radiusXs),
                                          ),
                                          child: Icon(Icons.lock, size: 11, color: tokens.accentGold),
                                        ),
                                      ],
                                    ],
                                  ),
                                  Text(
                                    'Target: ${CurrencyUtils.format(goal.targetAmountCents, currency: currency)} • ${goal.daysRemaining}d left',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.mukta(color: tokens.textSecondary, fontSize: 11),
                                  ),
                                  if (goal.note != null && goal.note!.trim().isNotEmpty)
                                    Text(
                                      goal.note!,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: GoogleFonts.mukta(color: tokens.textTertiary, fontSize: 11),
                                    ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 110),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.end,
                                children: [
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerRight,
                                    child: Text(
                                      CurrencyUtils.format(goal.currentBalanceCents, currency: currency),
                                      style: tokens.numericStyle(
                                        color: goal.isPurchased ? tokens.accentGold : tokens.statusIncome,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13.5,
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '${(progress * 100).toStringAsFixed(0)}%',
                                    style: tokens.numericStyle(
                                      color: tokens.textTertiary,
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: tokens.space3),
                        AnimatedMoneyBar(
                          value: progress,
                          height: 7,
                          fillColor: goal.isPurchased ? tokens.accentGold : tokens.statusIncome,
                          glow: isFullyFunded && !goal.isPurchased,
                        ),
                        SizedBox(height: tokens.space2),
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                goal.isPurchased
                                    ? 'Completed wish-list item'
                                    : 'Pace: ${CurrencyUtils.formatCompact(goal.requiredMonthlyCents, currency: currency)}/mo',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.mukta(color: tokens.textTertiary, fontSize: 11),
                              ),
                            ),
                            IconButton(
                              icon: Icon(Icons.edit_outlined, size: 16, color: tokens.textSecondary),
                              tooltip: 'Edit goal',
                              onPressed: () => _openCreateOrEditGoalSheet(context, existingGoal: goal),
                              visualDensity: VisualDensity.compact,
                              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                              padding: EdgeInsets.zero,
                            ),
                            if (!goal.isPurchased)
                              IconButton(
                                icon: Icon(Icons.check_circle_outline, size: 16, color: tokens.statusIncome),
                                tooltip: 'Mark purchased',
                                onPressed: () => _openPurchasedSheet(context, goal),
                                visualDensity: VisualDensity.compact,
                                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                                padding: EdgeInsets.zero,
                              ),
                            IconButton(
                              icon: Icon(Icons.delete_outline, size: 16, color: tokens.textTertiary),
                              tooltip: 'Delete goal',
                              onPressed: () => _confirmDeleteGoal(context, goal),
                              visualDensity: VisualDensity.compact,
                              constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                              padding: EdgeInsets.zero,
                            ),
                            if (!goal.isPurchased) ...[
                              const SizedBox(width: 4),
                              FilledButton.tonal(
                                onPressed: () => _openDepositSheet(context, goal),
                                style: FilledButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  visualDensity: VisualDensity.compact,
                                ),
                                child: const Text('+ Save', style: TextStyle(fontSize: 11)),
                              ),
                            ],
                          ],
                        ),
                      ],
                    ),
                  );
                }),
              ],

              // Spare-Change Round-Up Simulator Card (shown only when active goals exist)
              if (activeGoals.isNotEmpty)
                Container(
                  key: const ValueKey('savings_roundups_card'),
                  padding: EdgeInsets.all(tokens.space3),
                  decoration: BoxDecoration(
                    color: tokens.bgSurfaceElevated,
                    borderRadius: BorderRadius.circular(tokens.radiusMd),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.auto_awesome, color: tokens.accentGold, size: 18),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'SPARE-CHANGE ROUND-UPS',
                              style: GoogleFonts.spaceGrotesk(
                                color: tokens.accentGold,
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            Text(
                              'Estimated +${CurrencyUtils.format(simulatedRoundUps > 0 ? simulatedRoundUps : (currency == 'IQD' ? 500000 : 1500), currency: currency)} in spare change.',
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.mukta(color: tokens.textSecondary, fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      FilledButton.tonal(
                        onPressed: () {
                          HapticFeedback.lightImpact();
                          final depositAmt = simulatedRoundUps > 0
                              ? simulatedRoundUps
                              : (currency == 'IQD' ? 500000 : 1500);
                          repo.depositToGoal(activeGoals.first.id, depositAmt);
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Saved +${CurrencyUtils.format(depositAmt, currency: currency)} into "${activeGoals.first.name}"!',
                              ),
                              backgroundColor: tokens.statusIncome,
                            ),
                          );
                        },
                        style: FilledButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          visualDensity: VisualDensity.compact,
                        ),
                        child: const Text('Save', style: TextStyle(fontSize: 11)),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
