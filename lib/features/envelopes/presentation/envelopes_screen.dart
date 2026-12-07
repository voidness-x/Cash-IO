import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/theme/frosted_scaffold.dart';
import '../../../core/models/finance_models.dart';
import '../../../core/storage/vault_repository.dart';
import '../../../core/security/hardware_vault_service.dart';
import '../../../core/utils/cashio_icons.dart';
import '../../../core/utils/currency_input_formatter.dart';
import '../../../core/utils/currency_utils.dart';
import '../../../core/widgets/animated_money_bar.dart';
import '../../../core/widgets/collapsible_section.dart';
import '../../../core/widgets/luminous_card.dart';

class EnvelopesScreen extends StatefulWidget {
  const EnvelopesScreen({super.key});

  @override
  State<EnvelopesScreen> createState() => _EnvelopesScreenState();
}

class _EnvelopesScreenState extends State<EnvelopesScreen> {
  static const String _tipDismissedKey = 'cashio_budgets_tip_dismissed';
  bool _tipDismissed = false;

  @override
  void initState() {
    super.initState();
    _loadTipDismissedState();
  }

  Future<void> _loadTipDismissedState() async {
    final stored = await HardwareVaultService.instance.readPreference(_tipDismissedKey);
    if (mounted && stored == 'true') {
      setState(() => _tipDismissed = true);
    }
  }

  void _dismissTip() {
    HapticFeedback.selectionClick();
    setState(() => _tipDismissed = true);
    HardwareVaultService.instance.savePreference(_tipDismissedKey, 'true');
  }

  @override
  Widget build(BuildContext context) {
    final repo = VaultRepository.instance;
    final tokens = context.tokens;
    final currency = repo.baseCurrency;

    return ListenableBuilder(
      listenable: repo,
      builder: (context, _) {
        final envelopes = repo.envelopes;
        final availableCents = repo.availableToAssignCents;
        final totalAssigned = envelopes.fold<int>(0, (sum, e) => sum + e.assignedCents);
        final totalSpent = envelopes.fold<int>(0, (sum, e) => sum + e.spentCents);

        return FrostedScaffold(
          appBar: AppBar(
            title: Text(
              'MONTHLY BUDGETS',
              style: GoogleFonts.spaceGrotesk(
                color: tokens.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.0,
              ),
            ),
          ),
          body: ListView(
            padding: EdgeInsets.fromLTRB(
              tokens.space4,
              tokens.space3,
              tokens.space4,
              tokens.space6,
            ),
            children: [
              // 1. Calm Luminous Safe to Budget Hero
              StaggeredEntrance(
                index: 0,
                child: LuminousCard(
                  isHero: true,
                  glowColor: availableCents < 0 ? tokens.statusExpense : tokens.accentGold,
                  padding: EdgeInsets.all(tokens.space4),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              color: (availableCents < 0
                                      ? tokens.statusExpense
                                      : tokens.statusIncome)
                                  .withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(tokens.radiusSm),
                            ),
                            child: Icon(
                              availableCents < 0
                                  ? Icons.warning_amber_rounded
                                  : (availableCents == 0 ? Icons.task_alt : Icons.savings_outlined),
                              color: availableCents < 0 ? tokens.statusExpense : tokens.statusIncome,
                              size: 24,
                            ),
                          ),
                          SizedBox(width: tokens.space4),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        'SAFE TO BUDGET',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.spaceGrotesk(
                                          color: tokens.textSecondary,
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 1.0,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                                      decoration: BoxDecoration(
                                        color: availableCents < 0
                                            ? tokens.statusExpenseBg
                                            : tokens.statusIncomeBg,
                                        borderRadius: BorderRadius.circular(tokens.radiusXs),
                                      ),
                                      child: Text(
                                        availableCents == 0
                                            ? 'ALL PLANNED'
                                            : (availableCents > 0 ? 'UNALLOCATED' : 'OVER LIMIT'),
                                        style: GoogleFonts.spaceGrotesk(
                                          color: availableCents < 0 ? tokens.statusExpense : tokens.statusIncome,
                                          fontSize: 9,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    CurrencyUtils.format(availableCents, currency: currency),
                                    style: tokens.numericStyle(
                                      color: availableCents < 0 ? tokens.statusExpense : tokens.textPrimary,
                                      fontSize: 26,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.5,
                                    ),
                                  ),
                                ),
                                Text(
                                  availableCents == 0
                                      ? 'All your cash is planned across your monthly budgets'
                                      : (availableCents > 0
                                          ? 'Cash left over that you can assign to any category below'
                                          : 'Your budget caps exceed your cash — lower a limit to balance'),
                                  style: GoogleFonts.mukta(
                                    color: availableCents < 0 ? tokens.statusExpense : tokens.textTertiary,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      SizedBox(height: tokens.space4),

                      // Quick Stats Strip
                      Divider(color: tokens.borderSubtle, height: 1),
                      SizedBox(height: tokens.space3),
                      Row(
                        children: [
                          Expanded(child: _buildMiniStat('BUDGETED', CurrencyUtils.formatCompact(totalAssigned, currency: currency), tokens)),
                          Container(width: 1, height: 24, color: tokens.borderSubtle),
                          Expanded(child: _buildMiniStat('SPENT', CurrencyUtils.formatCompact(totalSpent, currency: currency), tokens)),
                          Container(width: 1, height: 24, color: tokens.borderSubtle),
                          Expanded(child: _buildMiniStat('LIMITS', '${envelopes.length}', tokens)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: tokens.space3),

              // Dismissible borderless explanation banner for Monthly Budgets
              if (!_tipDismissed) ...[
                Container(
                  key: const ValueKey('budgets_tip_banner'),
                  padding: EdgeInsets.fromLTRB(tokens.space3, tokens.space2, 4, tokens.space2),
                  decoration: BoxDecoration(
                    color: tokens.bgSurfaceElevated.withValues(alpha: 0.72),
                    borderRadius: BorderRadius.circular(tokens.radiusSm),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.lightbulb_outline_rounded, size: 16, color: tokens.accentGold),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Divide your money into monthly spending caps (Food, Bills, Fun). Link a budget when spending to watch bars update live.',
                          style: GoogleFonts.mukta(color: tokens.textSecondary, fontSize: 11.5, height: 1.3),
                        ),
                      ),
                      IconButton(
                        key: const ValueKey('dismiss_budgets_tip_button'),
                        icon: Icon(Icons.close_rounded, size: 16, color: tokens.textTertiary),
                        tooltip: 'Dismiss tip',
                        visualDensity: VisualDensity.compact,
                        onPressed: _dismissTip,
                      ),
                    ],
                  ),
                ),
                SizedBox(height: tokens.space3),
              ],
              SizedBox(height: tokens.space1),

              // 2. Action Strip
              if (envelopes.isNotEmpty) ...[
                StaggeredEntrance(
                  index: 1,
                  child: Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () => _showAddEnvelopeSheet(context, currency),
                          icon: const Icon(Icons.add, size: 16),
                          label: Text(
                            'Add Budget',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.spaceGrotesk(fontWeight: FontWeight.w700, fontSize: 12.5),
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor: tokens.accentGold,
                            foregroundColor: tokens.bgPrimary,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(tokens.radiusPill)),
                            padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 10),
                          ),
                        ),
                      ),
                      if (envelopes.length >= 2) ...[
                        SizedBox(width: tokens.space3),
                        Expanded(
                          child: FilledButton.tonalIcon(
                            onPressed: () => _showQuickMoveSheet(context, envelopes, currency),
                            icon: Icon(Icons.sync_alt_rounded, size: 16, color: tokens.accentGold),
                            label: Text(
                              'Move Limit',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.spaceGrotesk(
                                color: tokens.textPrimary,
                                fontWeight: FontWeight.w700,
                                fontSize: 12.5,
                              ),
                            ),
                            style: FilledButton.styleFrom(
                              backgroundColor: tokens.bgSurfaceElevated,
                              foregroundColor: tokens.textPrimary,
                              elevation: 0,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(tokens.radiusPill)),
                              padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 10),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                SizedBox(height: tokens.space4),
              ],

              // 3. Budget Cards List
              if (envelopes.isEmpty) ...[
                StaggeredEntrance(
                  index: 1,
                  child: Container(
                    padding: EdgeInsets.all(tokens.space6),
                    decoration: BoxDecoration(
                      color: tokens.bgSurface,
                      borderRadius: BorderRadius.circular(tokens.radiusMd),
                      border: Border.all(color: tokens.borderSubtle),
                    ),
                    child: Column(
                      children: [
                        Icon(Icons.pie_chart_outline_rounded, size: 42, color: tokens.textTertiary),
                        SizedBox(height: tokens.space3),
                        Text(
                          'No Monthly Budgets Yet',
                          style: GoogleFonts.spaceGrotesk(
                            color: tokens.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        SizedBox(height: tokens.space2),
                        Text(
                          'Set simple monthly caps like Groceries, Bills, or Fun so you always know how much is safe to spend.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.mukta(color: tokens.textSecondary, fontSize: 13),
                        ),
                        SizedBox(height: tokens.space5),
                        FilledButton.icon(
                          onPressed: () => _showAddEnvelopeSheet(context, currency),
                          icon: const Icon(Icons.add, size: 18),
                          label: Text(
                            'Create First Budget',
                            style: GoogleFonts.spaceGrotesk(fontWeight: FontWeight.w800),
                          ),
                          style: FilledButton.styleFrom(
                            backgroundColor: tokens.accentGold,
                            foregroundColor: tokens.bgPrimary,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(tokens.radiusPill)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ] else ...[
                CollapsibleSection(
                  storageKey: 'budgets_list',
                  title: 'CATEGORY LIMITS',
                  collapsedSummary: '${envelopes.length} active',
                  child: Column(
                    children: envelopes.asMap().entries.map((entry) {
                      final idx = entry.key;
                      final env = entry.value;
                      return StaggeredEntrance(
                        index: 2 + idx,
                        child: _buildEnvelopeCard(
                          env: env,
                          currency: currency,
                          tokens: tokens,
                          envelopes: envelopes,
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _buildMiniStat(String label, String value, CashIOThemeExtension tokens) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.spaceGrotesk(
              color: tokens.textTertiary,
              fontSize: 9,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 2),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: tokens.numericStyle(
                color: tokens.textPrimary,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEnvelopeCard({
    required EnvelopeModel env,
    required String currency,
    required CashIOThemeExtension tokens,
    required List<EnvelopeModel> envelopes,
  }) {
    final assigned = env.assignedCents;
    final spent = env.spentCents;
    final remaining = env.remainingCents;
    final isOverspent = remaining < 0;
    final progress = assigned > 0 ? (spent / assigned).clamp(0.0, 1.0) : 0.0;

    return Container(
      margin: EdgeInsets.only(bottom: tokens.space3),
      padding: EdgeInsets.all(tokens.space4),
      decoration: BoxDecoration(
        color: tokens.bgSurface,
        borderRadius: BorderRadius.circular(tokens.radiusMd),
        border: Border.all(
          color: isOverspent ? tokens.statusExpense.withValues(alpha: 0.45) : tokens.borderSubtle,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: (isOverspent ? tokens.statusExpense : tokens.statusIncome)
                      .withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(tokens.radiusSm),
                ),
                child: Icon(
                  env.icon,
                  size: 18,
                  color: isOverspent ? tokens.statusExpense : tokens.statusIncome,
                ),
              ),
              SizedBox(width: tokens.space3),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      env.name,
                      style: GoogleFonts.mukta(
                        color: tokens.textPrimary,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (env.targetCents > 0)
                      Text(
                        'Target: ${CurrencyUtils.format(env.targetCents, currency: currency)} / mo',
                        style: GoogleFonts.mukta(color: tokens.textTertiary, fontSize: 11),
                      ),
                  ],
                ),
              ),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 120),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Text(
                        CurrencyUtils.format(remaining, currency: currency),
                        style: tokens.numericStyle(
                          color: isOverspent ? tokens.statusExpense : tokens.statusIncome,
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                    ),
                    Text(
                      isOverspent ? 'OVER BUDGET' : 'LEFT TO SPEND',
                      style: GoogleFonts.spaceGrotesk(
                        color: isOverspent ? tokens.statusExpense : tokens.textTertiary,
                        fontSize: 9,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.4,
                      ),
                    ),
                  ],
                ),
              ),
              PopupMenuButton<String>(
                icon: Icon(Icons.more_vert, size: 18, color: tokens.textTertiary),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                color: tokens.bgSurfaceElevated,
                onSelected: (action) {
                  if (action == 'edit') {
                    _showEditEnvelopeSheet(context, env, currency);
                  } else if (action == 'delete') {
                    _confirmDeleteEnvelope(context, env);
                  }
                },
                itemBuilder: (ctx) => [
                  const PopupMenuItem(value: 'edit', child: Text('Edit Budget')),
                  PopupMenuItem(
                    value: 'delete',
                    child: Text('Delete Budget', style: TextStyle(color: tokens.statusExpense)),
                  ),
                ],
              ),
            ],
          ),
          SizedBox(height: tokens.space3),

          // Left-to-Right Animated Budget Progress Bar
          AnimatedMoneyBar(
            value: progress,
            height: 7,
            fillColor: isOverspent ? tokens.statusExpense : tokens.statusIncome,
            glow: !isOverspent && progress > 0,
          ),
          SizedBox(height: tokens.space3),

          // Footer Breakdown & Action Buttons
          Row(
            children: [
              Expanded(
                child: Text(
                  'Spent: ${CurrencyUtils.formatCompact(spent, currency: currency)} • Assigned: ${CurrencyUtils.formatCompact(assigned, currency: currency)}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.mukta(color: tokens.textTertiary, fontSize: 11),
                ),
              ),
              const SizedBox(width: 8),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (envelopes.length >= 2 && remaining > 0) ...[
                    InkWell(
                      onTap: () => _showQuickMoveSheet(context, envelopes, currency, fromEnvelope: env),
                      borderRadius: BorderRadius.circular(tokens.radiusPill),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: tokens.bgSurfaceElevated,
                          border: Border.all(color: tokens.borderHairline),
                          borderRadius: BorderRadius.circular(tokens.radiusPill),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.sync_alt_rounded, size: 11, color: tokens.textSecondary),
                            const SizedBox(width: 4),
                            Text(
                              'Move',
                              style: GoogleFonts.mukta(color: tokens.textSecondary, fontSize: 11, fontWeight: FontWeight.w700),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                  ],
                  InkWell(
                    onTap: () => _showAssignFundsSheet(context, env, currency),
                    borderRadius: BorderRadius.circular(tokens.radiusPill),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: tokens.statusIncome.withValues(alpha: 0.15),
                        border: Border.all(color: tokens.statusIncome.withValues(alpha: 0.4)),
                        borderRadius: BorderRadius.circular(tokens.radiusPill),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.add, size: 12, color: tokens.statusIncome),
                          const SizedBox(width: 4),
                          Text(
                            'Set Limit',
                            style: GoogleFonts.mukta(
                              color: tokens.statusIncome,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Quick Move / Reallocate Sheet
  // ---------------------------------------------------------------------------
  void _showQuickMoveSheet(
    BuildContext context,
    List<EnvelopeModel> envelopes,
    String baseCurrency, {
    EnvelopeModel? fromEnvelope,
  }) {
    if (envelopes.length < 2) return;

    final fromEnv = fromEnvelope ?? envelopes.first;
    EnvelopeModel toEnv = envelopes.firstWhere(
      (e) => e.id != fromEnv.id,
      orElse: () => envelopes.last,
    );

    final amountCtrl = TextEditingController();
    final tokens = context.tokens;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: tokens.bgSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(tokens.radiusLg)),
      ),
      builder: (ctx) {
        EnvelopeModel currentFrom = fromEnv;
        EnvelopeModel currentTo = toEnv;

        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: tokens.space5,
                right: tokens.space5,
                top: tokens.space5,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + tokens.space6,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.sync_alt_rounded, color: tokens.statusIncome, size: 24),
                        const SizedBox(width: 8),
                        Text(
                          'MOVE BUDGET ALLOCATION',
                          style: GoogleFonts.spaceGrotesk(
                            color: tokens.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Reallocate surplus budget from one envelope to another',
                      style: GoogleFonts.mukta(color: tokens.textSecondary, fontSize: 12),
                    ),
                    SizedBox(height: tokens.space4),

                    // From Envelope
                    Text('MOVE FROM', style: GoogleFonts.spaceGrotesk(color: tokens.textTertiary, fontSize: 10, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    DropdownButtonFormField<EnvelopeModel>(
                      initialValue: currentFrom,
                      isExpanded: true,
                      dropdownColor: tokens.bgSurfaceElevated,
                      decoration: const InputDecoration(isDense: true),
                      items: envelopes.map((e) {
                        return DropdownMenuItem(
                          value: e,
                          child: Text(
                            '${e.name} (${CurrencyUtils.format(e.remainingCents, currency: baseCurrency)} left)',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setSheetState(() => currentFrom = val);
                        }
                      },
                    ),
                    SizedBox(height: tokens.space3),

                    // To Envelope
                    Text('MOVE TO', style: GoogleFonts.spaceGrotesk(color: tokens.textTertiary, fontSize: 10, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    DropdownButtonFormField<EnvelopeModel>(
                      initialValue: currentTo,
                      isExpanded: true,
                      dropdownColor: tokens.bgSurfaceElevated,
                      decoration: const InputDecoration(isDense: true),
                      items: envelopes.where((e) => e.id != currentFrom.id).map((e) {
                        return DropdownMenuItem(
                          value: e,
                          child: Text(
                            '${e.name} (${CurrencyUtils.format(e.remainingCents, currency: baseCurrency)} left)',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        );
                      }).toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setSheetState(() => currentTo = val);
                        }
                      },
                    ),
                    SizedBox(height: tokens.space3),

                    // Amount
                    TextField(
                      controller: amountCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      inputFormatters: [
                        CurrencyInputFormatter(currency: baseCurrency),
                      ],
                      decoration: InputDecoration(
                        labelText: 'Amount to Reallocate',
                        prefixText: '$baseCurrency ',
                      ),
                    ),
                    SizedBox(height: tokens.space5),

                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: FilledButton(
                        onPressed: () async {
                          final cents = CurrencyUtils.parseToCents(amountCtrl.text.trim());
                          if (cents <= 0) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Please enter an amount greater than zero.')),
                            );
                            return;
                          }

                          HapticFeedback.mediumImpact();
                          await VaultRepository.instance.reallocateBudget(
                            fromEnvelopeId: currentFrom.id,
                            toEnvelopeId: currentTo.id,
                            cents: cents,
                          );

                          if (ctx.mounted) {
                            Navigator.pop(ctx);
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  'Moved ${CurrencyUtils.format(cents, currency: baseCurrency)} from ${currentFrom.name} to ${currentTo.name}',
                                ),
                                backgroundColor: tokens.statusIncome,
                              ),
                            );
                          }
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: tokens.statusIncome,
                          foregroundColor: tokens.bgPrimary,
                        ),
                        child: Text(
                          'CONFIRM MOVE',
                          style: GoogleFonts.spaceGrotesk(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // Assign Funds Sheet
  // ---------------------------------------------------------------------------
  void _showAssignFundsSheet(BuildContext context, EnvelopeModel env, String baseCurrency) {
    final amountCtrl = TextEditingController();
    final tokens = context.tokens;
    final available = VaultRepository.instance.availableToAssignCents;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: tokens.bgSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(tokens.radiusLg)),
      ),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.only(
            left: tokens.space5,
            right: tokens.space5,
            top: tokens.space5,
            bottom: MediaQuery.of(ctx).viewInsets.bottom + tokens.space6,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Assign Funds to ${env.name}',
                style: GoogleFonts.spaceGrotesk(
                  color: tokens.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Available to assign: ${CurrencyUtils.format(available, currency: baseCurrency)}',
                style: GoogleFonts.mukta(color: tokens.statusIncome, fontSize: 13, fontWeight: FontWeight.w600),
              ),
              SizedBox(height: tokens.space4),

              TextField(
                controller: amountCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  CurrencyInputFormatter(currency: baseCurrency),
                ],
                autofocus: true,
                decoration: InputDecoration(
                  prefixText: '$baseCurrency ',
                  labelText: 'Amount to Assign',
                ),
              ),
              SizedBox(height: tokens.space3),

              // Quick Chips (currency-aware)
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  if (available > 0)
                    ActionChip(
                      label: Text('All Available (${CurrencyUtils.formatCompact(available, currency: baseCurrency, showSymbol: true)})'),
                      onPressed: () {
                        amountCtrl.text = CurrencyUtils.formatInputAmount(
                          available / 100.0,
                          currency: baseCurrency,
                        );
                      },
                    ),
                  ...(baseCurrency == 'IQD'
                          ? const [10000, 25000, 50000, 100000]
                          : const [25, 50, 100, 250])
                      .map((inc) => ActionChip(
                            label: Text('+${CurrencyUtils.formatInputAmount(inc.toDouble(), currency: baseCurrency)}'),
                            onPressed: () => amountCtrl.text = CurrencyUtils.formatInputAmount(
                              inc.toDouble(),
                              currency: baseCurrency,
                            ),
                          )),
                ],
              ),
              SizedBox(height: tokens.space5),

              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton(
                  onPressed: () {
                    final cents = CurrencyUtils.parseToCents(amountCtrl.text);
                    if (cents != 0) {
                      HapticFeedback.lightImpact();
                      VaultRepository.instance.assignToEnvelope(env.id, cents);
                      Navigator.pop(ctx);
                    }
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: tokens.statusIncome,
                    foregroundColor: tokens.bgPrimary,
                  ),
                  child: Text('CONFIRM ASSIGNMENT', style: GoogleFonts.spaceGrotesk(fontWeight: FontWeight.w800)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  // ---------------------------------------------------------------------------
  // Add Envelope Sheet
  // ---------------------------------------------------------------------------
  void _showAddEnvelopeSheet(BuildContext context, String baseCurrency) {
    final nameCtrl = TextEditingController();
    final targetCtrl = TextEditingController();
    IconData selectedIcon = Icons.folder_outlined;
    final tokens = context.tokens;

    final icons = [
      Icons.folder_outlined,
      Icons.shopping_bag_outlined,
      Icons.restaurant_outlined,
      Icons.home_outlined,
      Icons.directions_car_outlined,
      Icons.local_hospital_outlined,
      Icons.flight_outlined,
      Icons.sports_esports_outlined,
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: tokens.bgSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(tokens.radiusLg)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: tokens.space5,
                right: tokens.space5,
                top: tokens.space5,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + tokens.space6,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'CREATE NEW BUDGET ENVELOPE',
                      style: GoogleFonts.spaceGrotesk(
                        color: tokens.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Give your cash a clear target for spending or saving',
                      style: GoogleFonts.mukta(color: tokens.textSecondary, fontSize: 12),
                    ),
                    SizedBox(height: tokens.space4),

                    TextField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Envelope Name (e.g. Groceries, Rent, Vacation)',
                      ),
                    ),
                    SizedBox(height: tokens.space3),

                    TextField(
                      controller: targetCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      inputFormatters: [
                        CurrencyInputFormatter(currency: baseCurrency),
                      ],
                      decoration: InputDecoration(
                        prefixText: '$baseCurrency ',
                        labelText: 'Monthly Target (Optional)',
                      ),
                    ),
                    SizedBox(height: tokens.space3),

                    Text('CHOOSE ICON', style: GoogleFonts.spaceGrotesk(color: tokens.textTertiary, fontSize: 10, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 10,
                      children: icons.map((icon) {
                        final isSel = selectedIcon == icon;
                        return InkWell(
                          onTap: () => setSheetState(() => selectedIcon = icon),
                          borderRadius: BorderRadius.circular(tokens.radiusSm),
                          child: Container(
                            padding: const EdgeInsets.all(10),
                            decoration: BoxDecoration(
                              color: isSel ? tokens.statusIncome.withValues(alpha: 0.25) : tokens.bgSurfaceElevated,
                              borderRadius: BorderRadius.circular(tokens.radiusSm),
                              border: Border.all(color: isSel ? tokens.statusIncome : tokens.borderHairline),
                            ),
                            child: Icon(icon, color: isSel ? tokens.statusIncome : tokens.textSecondary, size: 20),
                          ),
                        );
                      }).toList(),
                    ),
                    SizedBox(height: tokens.space5),

                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: FilledButton(
                        onPressed: () {
                          final name = nameCtrl.text.trim();
                          final target = CurrencyUtils.parseToCents(targetCtrl.text);
                          if (name.isNotEmpty) {
                            VaultRepository.instance.addEnvelope(
                              name: name,
                              targetCents: target,
                              icon: selectedIcon,
                            );
                            Navigator.pop(ctx);
                          }
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: tokens.statusIncome,
                          foregroundColor: tokens.bgPrimary,
                        ),
                        child: Text(
                          'CREATE ENVELOPE',
                          style: GoogleFonts.spaceGrotesk(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showEditEnvelopeSheet(BuildContext context, EnvelopeModel env, String currency) {
    final nameCtrl = TextEditingController(text: env.name);
    final targetCtrl = TextEditingController(
      text: CurrencyUtils.formatInputAmount(env.targetCents / 100.0, currency: currency),
    );
    IconData selectedIcon = env.icon;
    final tokens = context.tokens;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: tokens.bgSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(tokens.radiusLg)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return Padding(
              padding: EdgeInsets.only(
                left: tokens.space5,
                right: tokens.space5,
                top: tokens.space5,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + tokens.space6,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'EDIT BUDGET',
                      style: GoogleFonts.spaceGrotesk(
                        color: tokens.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: tokens.space4),
                    TextField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(labelText: 'Budget Name'),
                    ),
                    SizedBox(height: tokens.space3),
                    TextField(
                      controller: targetCtrl,
                      keyboardType: const TextInputType.numberWithOptions(decimal: true),
                      inputFormatters: [
                        CurrencyInputFormatter(currency: currency),
                      ],
                      decoration: InputDecoration(
                        labelText: 'Monthly Target',
                        prefixText: '$currency ',
                      ),
                    ),
                    SizedBox(height: tokens.space3),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: CashIOIcons.budgetIcons.map((icon) {
                        final isSel = selectedIcon == icon;
                        return InkWell(
                          onTap: () => setSheetState(() => selectedIcon = icon),
                          borderRadius: BorderRadius.circular(tokens.radiusSm),
                          child: Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: isSel ? tokens.statusIncome.withValues(alpha: 0.25) : tokens.bgSurfaceElevated,
                              borderRadius: BorderRadius.circular(tokens.radiusSm),
                              border: Border.all(color: isSel ? tokens.statusIncome : tokens.borderHairline),
                            ),
                            child: Icon(icon, color: isSel ? tokens.statusIncome : tokens.textSecondary, size: 20),
                          ),
                        );
                      }).toList(),
                    ),
                    SizedBox(height: tokens.space5),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: FilledButton(
                        onPressed: () async {
                          final name = nameCtrl.text.trim();
                          if (name.isEmpty) return;
                          final target = CurrencyUtils.parseToCents(targetCtrl.text);
                          await VaultRepository.instance.updateEnvelope(
                            envelopeId: env.id,
                            name: name,
                            targetCents: target,
                            icon: selectedIcon,
                          );
                          if (ctx.mounted) Navigator.pop(ctx);
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: tokens.statusIncome,
                          foregroundColor: tokens.bgPrimary,
                        ),
                        child: Text('SAVE CHANGES', style: GoogleFonts.spaceGrotesk(fontWeight: FontWeight.w800)),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _confirmDeleteEnvelope(BuildContext context, EnvelopeModel env) async {
    final tokens = context.tokens;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: tokens.bgSurface,
        title: Text(
          'Delete "${env.name}"?',
          style: GoogleFonts.spaceGrotesk(color: tokens.textPrimary, fontWeight: FontWeight.w800),
        ),
        content: Text(
          'Any assigned limit in this budget will return to your Safe to Budget pool.',
          style: GoogleFonts.mukta(color: tokens.textSecondary, fontSize: 13),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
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
      await VaultRepository.instance.deleteEnvelope(env.id);
    }
  }
}
