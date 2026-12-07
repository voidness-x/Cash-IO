import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/theme/frosted_scaffold.dart';
import '../../../core/models/finance_models.dart';
import '../../../core/storage/vault_repository.dart';
import '../../../core/utils/currency_utils.dart';
import '../../transactions/presentation/record_transaction_sheet.dart';
import '../../transactions/presentation/transaction_detail_sheet.dart';
import '../../../core/widgets/cashio_logo.dart';
import '../../../core/widgets/animated_money_bar.dart';
import '../../../core/widgets/collapsible_section.dart';
import '../../../core/widgets/luminous_card.dart';
import 'cash_action_sheets.dart';
import '../../fx/presentation/fx_converter_sheet.dart';
import '../../profile_setup/presentation/quick_financial_setup_sheet.dart';
import '../../../core/services/ledger_search_service.dart';
import '../../../core/services/update_receiver_service.dart';
import '../../transactions/presentation/ledger_search_filter_bar.dart';
import '../../receipts/presentation/receipt_vault_gallery.dart';
import '../../settings/presentation/update_receiver_sheet.dart';
import '../../vaults/presentation/vault_switcher_sheet.dart';

class DashboardScreen extends StatefulWidget {
  final VoidCallback? onSwitchProfile;

  const DashboardScreen({super.key, this.onSwitchProfile});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _entranceController;
  late final Animation<double> _fadeAnimation;

  LedgerFilterCriteria _ledgerCriteria = const LedgerFilterCriteria();
  bool _isSearchExpanded = false;
  bool _promptedUpdateDialogThisSession = false;
  bool _dismissedQuickSetupCard = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 650),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _entranceController,
      curve: Curves.easeOutQuart,
    );
    _entranceController.forward();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAndPromptGitHubRelease();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkAndPromptGitHubRelease();
    }
  }

  Future<void> _checkAndPromptGitHubRelease() async {
    final update = await UpdateReceiverService.instance.checkForUpdatesOnStartupOrResume();
    if (!mounted || update == null || _promptedUpdateDialogThisSession) return;
    _promptedUpdateDialogThisSession = true;
    _openOtaUpdateSheet(context);
  }

  void _openOtaUpdateSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => const UpdateReceiverSheet(),
    );
  }

  void _openQuickFinancialSetup(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => const QuickFinancialSetupSheet(),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _entranceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final repo = VaultRepository.instance;
    final otaService = UpdateReceiverService.instance;
    final tokens = context.tokens;

    return ListenableBuilder(
      listenable: Listenable.merge([repo, otaService]),
      builder: (context, _) {
        final transactions = repo.transactions;
        final currency = repo.baseCurrency;
        final netWorth = repo.netWorthCents;
        final income30d = repo.last30DaysIncomeCents;
        final expense30d = repo.last30DaysExpenseCents;
        final showQuickSetupPrompt =
            !_dismissedQuickSetupCard && transactions.isEmpty && repo.totalAssetsCents == 0;

        return FrostedScaffold(
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                // Calm, Airy Top Bar (no heavy border capsule or duplicate vault icon)
                Padding(
                  key: const ValueKey('floating_top_bar'),
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
                  child: SizedBox(
                    height: 44,
                    child: Row(
                      children: [
                        const CashIOLogo(
                          fontSize: 17,
                          animateO: false,
                          showSubtitle: false,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: InkWell(
                              key: const ValueKey('top_bar_vault_pill'),
                              borderRadius: BorderRadius.circular(tokens.radiusPill),
                              onTap: () {
                                HapticFeedback.lightImpact();
                                showModalBottomSheet(
                                  context: context,
                                  isScrollControlled: true,
                                  backgroundColor: Colors.transparent,
                                  builder: (ctx) => VaultSwitcherSheet(
                                    onAllVaultsDeleted: widget.onSwitchProfile,
                                  ),
                                );
                              },
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: tokens.bgSurface,
                                  borderRadius: BorderRadius.circular(tokens.radiusPill),
                                  border: Border.all(color: tokens.borderSubtle),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      Icons.shield_outlined,
                                      size: 13,
                                      color: tokens.accentGold,
                                    ),
                                    const SizedBox(width: 5),
                                    Flexible(
                                      child: Text(
                                        repo.profileName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.spaceGrotesk(
                                          color: tokens.textPrimary,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 2),
                                    Icon(
                                      Icons.keyboard_arrow_down_rounded,
                                      color: tokens.textSecondary,
                                      size: 15,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        _buildTopBarIconButton(
                          tokens: tokens,
                          tooltip: 'Updates & Rollback',
                          hasBadge: otaService.hasUnreadUpdateBanner,
                          icon: Icons.system_update_alt_rounded,
                          iconColor: otaService.hasUnreadUpdateBanner
                              ? tokens.accentGold
                              : tokens.textSecondary,
                          onTap: () {
                            HapticFeedback.lightImpact();
                            _openOtaUpdateSheet(context);
                          },
                        ),
                      ],
                    ),
                  ),
                ),

                // Main Scrollable Dashboard Content
                Expanded(
                  child: FadeTransition(
                    opacity: _fadeAnimation,
                    child: ListView(
                      padding: EdgeInsets.fromLTRB(
                        tokens.space4,
                        tokens.space2,
                        tokens.space4,
                        tokens.space6,
                      ),
                      children: [
                // 0A. LIVE GITHUB RELEASE UPDATE BANNER
                if (otaService.hasUnreadUpdateBanner && otaService.availableUpdate != null) ...[
                  Container(
                    padding: EdgeInsets.all(tokens.space3),
                    decoration: BoxDecoration(
                      color: tokens.accent.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(tokens.radiusMd),
                      border: Border.all(color: tokens.accent.withValues(alpha: 0.45)),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.system_update_rounded, color: tokens.accent, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'NEW UPDATE • v${otaService.availableUpdate!.version}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.spaceGrotesk(
                                  color: tokens.accent,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                otaService.availableUpdate!.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.mukta(
                                  color: tokens.textPrimary,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: tokens.accent,
                            foregroundColor: Colors.black,
                            padding: const EdgeInsets.symmetric(horizontal: 12),
                            visualDensity: VisualDensity.compact,
                          ),
                          onPressed: () => _openOtaUpdateSheet(context),
                          child: Text(
                            'Update',
                            style: GoogleFonts.spaceGrotesk(fontSize: 11, fontWeight: FontWeight.w800),
                          ),
                        ),
                        IconButton(
                          icon: Icon(Icons.close, size: 16, color: tokens.textTertiary),
                          visualDensity: VisualDensity.compact,
                          tooltip: 'Dismiss update banner',
                          onPressed: otaService.dismissUpdateBanner,
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: tokens.space3),
                ],

                // 0B. GUIDED STARTING CASH CARD (For fresh or newly updated 0-balance vaults)
                if (showQuickSetupPrompt) ...[
                  Container(
                    padding: EdgeInsets.all(tokens.space4),
                    decoration: BoxDecoration(
                      color: tokens.bgSurface,
                      borderRadius: BorderRadius.circular(tokens.radiusMd),
                      border: Border.all(color: tokens.accent.withValues(alpha: 0.4)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(Icons.flag_outlined, color: tokens.accent, size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Quick Start: Add Your Starting Cash',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.spaceGrotesk(
                                  color: tokens.textPrimary,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            IconButton(
                              icon: Icon(Icons.close, size: 16, color: tokens.textTertiary),
                              visualDensity: VisualDensity.compact,
                              tooltip: 'Dismiss quick start',
                              onPressed: () => setState(() => _dismissedQuickSetupCard = true),
                            ),
                          ],
                        ),
                        Text(
                          'Set your current wallet cash, bank balance, and starter envelopes in one step.',
                          style: GoogleFonts.mukta(color: tokens.textSecondary, fontSize: 12),
                        ),
                        SizedBox(height: tokens.space3),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.icon(
                            onPressed: () => _openQuickFinancialSetup(context),
                            icon: const Icon(Icons.account_balance_wallet_outlined, size: 18),
                            label: const Text('Set Starting Cash & Budgets'),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: tokens.space4),
                ],

                // 1. LUMINOUS HERO BALANCE CARD
                _buildCurrentCashDeck(
                  tokens: tokens,
                  currentCashCents: repo.totalAssetsCents,
                  netWorthCents: netWorth,
                  currency: currency,
                  totalLiabilitiesCents: repo.totalLiabilitiesCents,
                  onAddCash: () => _openAddCashSheet(context, currency),
                  onSpendCash: () => _openSpendCashSheet(context, currency),
                  onMoveCash: () => _openMoveMoneySheet(context, currency),
                  onOpenFx: () => _openFxConverterSheet(context, currency),
                ),
                SizedBox(height: tokens.space4),

                // 2. COLLAPSIBLE UNIFIED 30-DAY SUMMARY (IN VS OUT)
                _buildCashewFlowCards(
                  tokens: tokens,
                  incomeCents: income30d,
                  expenseCents: expense30d,
                  currency: currency,
                ),
                SizedBox(height: tokens.space4),

                // 3. COLLAPSIBLE MONTHLY BUDGETS STRIP
                _buildCashewBudgetsStrip(
                  tokens: tokens,
                  envelopes: repo.envelopes,
                  currency: currency,
                ),
                SizedBox(height: tokens.space4),

                // 4. COLLAPSIBLE GROUPED RECENT ACTIVITY & SEARCH
                _buildRecentActivitySection(context, tokens, transactions, currency, repo.profileId),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildTopBarIconButton({
    required CashIOThemeExtension tokens,
    required String tooltip,
    required IconData icon,
    required Color iconColor,
    required VoidCallback onTap,
    bool hasBadge = false,
  }) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: tokens.bgSurfaceElevated,
        shape: CircleBorder(
          side: BorderSide(color: tokens.borderHairline, width: 1.0),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 34,
            height: 34,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Icon(icon, size: 17, color: iconColor),
                if (hasBadge)
                  Positioned(
                    right: 6,
                    top: 6,
                    child: Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: tokens.accentGold,
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: tokens.accentGold.withValues(alpha: 0.7),
                            blurRadius: 4,
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCashewFlowCards({
    required CashIOThemeExtension tokens,
    required int incomeCents,
    required int expenseCents,
    required String currency,
  }) {
    final summaryText =
        '+${CurrencyUtils.formatCompact(incomeCents, currency: currency)} / -${CurrencyUtils.formatCompact(expenseCents, currency: currency)}';

    return CollapsibleSection(
      storageKey: 'home_cashflow',
      title: 'LAST 30 DAYS',
      collapsedSummary: summaryText,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: tokens.bgSurface,
          borderRadius: BorderRadius.circular(tokens.radiusMd),
          border: Border.all(color: tokens.borderSubtle),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Container(
                key: const ValueKey('cashew_income_card'),
                padding: const EdgeInsets.only(right: 12),
                child: Row(
                  children: [
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: tokens.statusIncomeBg,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.south_west_rounded, size: 15, color: tokens.statusIncome),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Income',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.mukta(
                              color: tokens.textSecondary,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          SizedBox(
                            width: double.infinity,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                '+${CurrencyUtils.format(incomeCents, currency: currency)}',
                                style: tokens.numericStyle(
                                  color: tokens.statusIncome,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Container(width: 1, height: 32, color: tokens.borderSubtle),
            Expanded(
              child: Container(
                key: const ValueKey('cashew_spent_card'),
                padding: const EdgeInsets.only(left: 14),
                child: Row(
                  children: [
                    Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(
                        color: tokens.statusExpenseBg,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.north_east_rounded, size: 15, color: tokens.statusExpense),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Spent',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.mukta(
                              color: tokens.textSecondary,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          SizedBox(
                            width: double.infinity,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                '-${CurrencyUtils.format(expenseCents, currency: currency)}',
                                style: tokens.numericStyle(
                                  color: tokens.statusExpense,
                                  fontSize: 15,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCashewBudgetsStrip({
    required CashIOThemeExtension tokens,
    required List<EnvelopeModel> envelopes,
    required String currency,
  }) {
    return KeyedSubtree(
      key: const ValueKey('cashew_budgets_strip'),
      child: CollapsibleSection(
        storageKey: 'home_budgets',
        title: 'MONTHLY BUDGETS',
        collapsedSummary: envelopes.isEmpty ? 'None set' : '${envelopes.length} active',
        child: envelopes.isEmpty
            ? Container(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                decoration: BoxDecoration(
                  color: tokens.bgSurface,
                  borderRadius: BorderRadius.circular(tokens.radiusMd),
                  border: Border.all(color: tokens.borderSubtle),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        color: tokens.accentGold.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(Icons.pie_chart_outline_rounded, size: 15, color: tokens.accentGold),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Open Budgets tab to set monthly spending limits.',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.mukta(
                          color: tokens.textSecondary,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              )
            : SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: envelopes.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final env = entry.value;
                    final assigned = env.assignedCents;
                    final spent = env.spentCents;
                    final remaining = env.remainingCents;
                    final isOver = remaining < 0;
                    final ratio = assigned > 0 ? (spent / assigned).clamp(0.0, 1.0) : 0.0;
                    final barColor = isOver
                        ? tokens.statusExpense
                        : (ratio >= 0.8 ? tokens.accentChampagne : tokens.accentGold);

                    return Container(
                      key: ValueKey('home_budget_card_$idx'),
                      width: 224,
                      margin: const EdgeInsets.only(right: 12),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: tokens.bgSurface,
                        borderRadius: BorderRadius.circular(tokens.radiusMd),
                        border: Border.all(
                          color: isOver
                              ? tokens.statusExpense.withValues(alpha: 0.35)
                              : tokens.borderSubtle,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 28,
                                height: 28,
                                decoration: BoxDecoration(
                                  color: barColor.withValues(alpha: 0.14),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(env.icon, size: 14, color: barColor),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  env.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.spaceGrotesk(
                                    color: tokens.textPrimary,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            width: double.infinity,
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                '${CurrencyUtils.format(remaining.abs(), currency: currency)} ${isOver ? 'over' : 'left'}',
                                style: tokens.numericStyle(
                                  color: isOver ? tokens.statusExpense : tokens.textPrimary,
                                  fontSize: 14,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          AnimatedMoneyBar(
                            value: ratio,
                            height: 6,
                            fillColor: barColor,
                            glow: false,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Spent ${CurrencyUtils.formatCompact(spent, currency: currency)} of ${CurrencyUtils.formatCompact(assigned, currency: currency)}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.mukta(
                              color: tokens.textTertiary,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
      ),
    );
  }

  Widget _buildCurrentCashDeck({
    required CashIOThemeExtension tokens,
    required int currentCashCents,
    required int netWorthCents,
    required String currency,
    required int totalLiabilitiesCents,
    required VoidCallback onAddCash,
    required VoidCallback onSpendCash,
    required VoidCallback onMoveCash,
    required VoidCallback onOpenFx,
  }) {
    final isNegative = currentCashCents < 0;
    final hasDebt = totalLiabilitiesCents > 0;
    final repo = VaultRepository.instance;

    return LuminousCard(
      isHero: true,
      glowColor: isNegative ? tokens.statusExpense : tokens.accentGold,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsets.all(tokens.space4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.account_balance_wallet_outlined, size: 15, color: tokens.accentGold),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'TOTAL MONEY',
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
                    InkWell(
                      onTap: onOpenFx,
                      borderRadius: BorderRadius.circular(tokens.radiusPill),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        decoration: BoxDecoration(
                          color: tokens.bgSurfaceElevated.withValues(alpha: 0.75),
                          borderRadius: BorderRadius.circular(tokens.radiusPill),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.currency_exchange, size: 12, color: tokens.accentGold),
                            const SizedBox(width: 5),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 130),
                              child: Text(
                                '≈ ${CurrencyUtils.format(repo.convertCents(currentCashCents, currency, repo.secondaryCurrency), currency: repo.secondaryCurrency)}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: tokens.numericStyle(
                                  color: tokens.textSecondary,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Scale-safe Main Balance Display (Crisp Off-White Tabular Sans)
                SizedBox(
                  width: double.infinity,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      CurrencyUtils.format(currentCashCents, currency: currency),
                      style: tokens.numericStyle(
                        color: isNegative ? tokens.statusExpense : tokens.textPrimary,
                        fontSize: 34,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.6,
                      ),
                    ),
                  ),
                ),
                if (hasDebt) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Net Worth: ${CurrencyUtils.format(netWorthCents, currency: currency)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.mukta(
                      color: tokens.textTertiary,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                SizedBox(height: tokens.space4),

                // Harmonized 3-Way Primary Money Actions (+ Add Primary, - Spend & Move Tonal Secondary)
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: onAddCash,
                        icon: const Icon(Icons.add_rounded, size: 17),
                        label: const Text(
                          'Add',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: tokens.accentGold,
                          foregroundColor: tokens.bgPrimary,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(tokens.radiusPill),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 6),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton.tonalIcon(
                        onPressed: onSpendCash,
                        icon: Icon(Icons.remove_rounded, size: 17, color: tokens.statusExpense),
                        label: Text(
                          'Spend',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.spaceGrotesk(
                            color: tokens.textPrimary,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: tokens.bgSurfaceElevated,
                          foregroundColor: tokens.textPrimary,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(tokens.radiusPill),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 6),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton.tonalIcon(
                        key: const ValueKey('dashboard_move_button'),
                        onPressed: onMoveCash,
                        icon: Icon(Icons.swap_horiz_rounded, size: 17, color: tokens.accentGold),
                        label: Text(
                          'Move',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.spaceGrotesk(
                            color: tokens.textPrimary,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: tokens.bgSurfaceElevated,
                          foregroundColor: tokens.textPrimary,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(tokens.radiusPill),
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 6),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Progressive Disclosure: only show Cash & Debts split when user has active debt
          if (hasDebt)
            Container(
              padding: EdgeInsets.symmetric(horizontal: tokens.space4, vertical: tokens.space3),
              decoration: BoxDecoration(
                color: tokens.bgSurfaceElevated.withValues(alpha: 0.55),
                border: Border(top: BorderSide(color: tokens.borderSubtle)),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'CASH & BANK',
                          style: GoogleFonts.spaceGrotesk(
                            color: tokens.textTertiary,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            CurrencyUtils.format(currentCashCents, currency: currency),
                            style: tokens.numericStyle(
                              color: tokens.textPrimary,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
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
                          'DEBTS',
                          style: GoogleFonts.spaceGrotesk(
                            color: tokens.textTertiary,
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            CurrencyUtils.format(totalLiabilitiesCents, currency: currency),
                            style: tokens.numericStyle(
                              color: tokens.statusExpense,
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildRecentActivitySection(
    BuildContext context,
    CashIOThemeExtension tokens,
    List<TransactionModel> transactions,
    String currency,
    String profileId,
  ) {
    final repo = VaultRepository.instance;
    final receiptsCount = transactions.where((t) => t.receiptPaths.isNotEmpty).length;
    final filtered = LedgerSearchService.instance.filterTransactions(transactions, _ledgerCriteria, repo);
    final visibleList = filtered.take(20).toList();

    return CollapsibleSection(
      storageKey: 'home_activity',
      title: 'RECENT ACTIVITY',
      collapsedSummary: '${transactions.length} ${transactions.length == 1 ? 'item' : 'items'}',
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextButton.icon(
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              visualDensity: VisualDensity.compact,
            ),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (ctx) => const ReceiptVaultGallery()),
              );
            },
            icon: Icon(Icons.receipt_long_outlined, size: 15, color: tokens.accent),
            label: Text(
              receiptsCount > 0 ? 'Receipts ($receiptsCount)' : 'Receipts',
              style: GoogleFonts.mukta(color: tokens.accent, fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
          IconButton(
            icon: Icon(Icons.post_add_rounded, size: 18, color: tokens.accentGold),
            visualDensity: VisualDensity.compact,
            tooltip: 'Custom Ledger Entry',
            onPressed: () => _openRecordTransactionSheet(context),
          ),
          IconButton(
            icon: Icon(
              _isSearchExpanded || _ledgerCriteria.hasActiveFilters ? Icons.filter_alt : Icons.search,
              size: 18,
              color: _isSearchExpanded || _ledgerCriteria.hasActiveFilters
                  ? tokens.accent
                  : tokens.textSecondary,
            ),
            visualDensity: VisualDensity.compact,
            tooltip: 'Search & Filter Transactions',
            onPressed: () => setState(() => _isSearchExpanded = !_isSearchExpanded),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_isSearchExpanded || _ledgerCriteria.hasActiveFilters) ...[
            LedgerSearchFilterBar(
              criteria: _ledgerCriteria,
              onCriteriaChanged: (newCriteria) => setState(() => _ledgerCriteria = newCriteria),
              totalCount: transactions.length,
              filteredCount: filtered.length,
            ),
            SizedBox(height: tokens.space3),
          ],

          if (transactions.isEmpty)
            Container(
              padding: EdgeInsets.all(tokens.space5),
              decoration: BoxDecoration(
                color: tokens.bgSurface,
                borderRadius: BorderRadius.circular(tokens.radiusMd),
                border: Border.all(color: tokens.borderSubtle),
              ),
              child: Center(
                child: Text(
                  'No transactions yet. Tap "Add" or "Spend" to log your first transaction.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.mukta(color: tokens.textSecondary, fontSize: 13),
                ),
              ),
            )
          else if (filtered.isEmpty)
            Container(
              padding: EdgeInsets.all(tokens.space5),
              decoration: BoxDecoration(
                color: tokens.bgSurface,
                borderRadius: BorderRadius.circular(tokens.radiusMd),
                border: Border.all(color: tokens.borderSubtle),
              ),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.search_off_rounded, size: 32, color: tokens.textTertiary),
                    const SizedBox(height: 6),
                    Text(
                      'No transactions match your search filters.',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.mukta(color: tokens.textPrimary, fontSize: 13, fontWeight: FontWeight.w600),
                    ),
                    TextButton(
                      onPressed: () => setState(() => _ledgerCriteria = const LedgerFilterCriteria()),
                      child: const Text('Reset Filters'),
                    ),
                  ],
                ),
              ),
            )
          else
            Container(
              decoration: BoxDecoration(
                color: tokens.bgSurface,
                borderRadius: BorderRadius.circular(tokens.radiusMd),
                border: Border.all(color: tokens.borderSubtle),
              ),
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(tokens.radiusMd),
                clipBehavior: Clip.antiAlias,
                child: Column(
                  children: visibleList.asMap().entries.map((entry) {
                    final idx = entry.key;
                    final tx = entry.value;
                    final meta = _classifyTransaction(tx, repo, tokens);
                    final formattedAmount =
                        '${meta.prefix}${CurrencyUtils.format(tx.totalCents, currency: currency)}';
                    final dateLabel = _formatShortDate(tx.timestamp);

                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (idx > 0)
                          Divider(color: tokens.borderSubtle, height: 1, indent: 64),
                        ListTile(
                          key: ValueKey('tx_row_${tx.id}'),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
                          onTap: () {
                            HapticFeedback.selectionClick();
                            showModalBottomSheet(
                              context: context,
                              isScrollControlled: true,
                              backgroundColor: tokens.bgPrimary,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.vertical(top: Radius.circular(tokens.radiusLg)),
                              ),
                              builder: (ctx) => TransactionDetailSheet(
                                transaction: tx,
                                baseCurrency: currency,
                                profileId: profileId,
                              ),
                            );
                          },
                          leading: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: meta.tint.withValues(alpha: 0.14),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              tx.receiptPaths.isNotEmpty ? Icons.receipt_long_rounded : meta.icon,
                              color: meta.tint,
                              size: 18,
                            ),
                          ),
                          title: Text(
                            tx.description,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.mukta(
                              color: tokens.textPrimary,
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                          subtitle: Row(
                            children: [
                              Flexible(
                                child: Text(
                                  '${meta.categoryLabel} · $dateLabel',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.mukta(color: tokens.textSecondary, fontSize: 12),
                                ),
                              ),
                              if (tx.receiptPaths.isNotEmpty) ...[
                                const SizedBox(width: 6),
                                Icon(Icons.attach_file_rounded, size: 13, color: tokens.accent),
                              ],
                            ],
                          ),
                          trailing: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 138),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerRight,
                              child: Text(
                                formattedAmount,
                                style: tokens.numericStyle(
                                  color: meta.amountColor,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13.5,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ),
        ],
      ),
    );
  }

  String _formatShortDate(DateTime dt) {
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final m = months[(dt.month - 1).clamp(0, 11)];
    if (dt.year == DateTime.now().year) {
      return '$m ${dt.day}';
    }
    return '$m ${dt.day}, ${dt.year}';
  }

  String _cleanCategoryName(String raw) {
    return raw
        .replaceFirst(RegExp(r'^(Expenses|Income):\s*', caseSensitive: false), '')
        .trim();
  }

  ({String prefix, Color tint, Color amountColor, IconData icon, String categoryLabel}) _classifyTransaction(
    TransactionModel tx,
    VaultRepository repo,
    CashIOThemeExtension tokens,
  ) {
    final accountById = <String, AccountModel>{
      for (final acc in repo.accounts) acc.id: acc,
    };

    AccountModel? expenseAcc;
    AccountModel? incomeAcc;
    for (final posting in tx.postings) {
      final acc = accountById[posting.accountId];
      if (acc == null) continue;
      if (acc.type == AccountType.expense) expenseAcc ??= acc;
      if (acc.type == AccountType.income) incomeAcc ??= acc;
    }

    if (expenseAcc != null) {
      return (
        prefix: '-',
        tint: tokens.statusExpense,
        amountColor: tokens.statusExpense,
        icon: expenseAcc.icon,
        categoryLabel: _cleanCategoryName(expenseAcc.name),
      );
    }
    if (incomeAcc != null) {
      return (
        prefix: '+',
        tint: tokens.statusIncome,
        amountColor: tokens.statusIncome,
        icon: incomeAcc.icon,
        categoryLabel: _cleanCategoryName(incomeAcc.name),
      );
    }
    return (
      prefix: '',
      tint: tokens.accentGold,
      amountColor: tokens.textPrimary,
      icon: Icons.swap_horiz_rounded,
      categoryLabel: 'Transfer',
    );
  }

  void _openRecordTransactionSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.tokens.bgPrimary,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(context.tokens.radiusLg)),
      ),
      builder: (ctx) => const RecordTransactionSheet(),
    );
  }

  void _openAddCashSheet(BuildContext context, String currency) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.tokens.bgPrimary,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(context.tokens.radiusLg)),
      ),
      builder: (ctx) => AddCashSheet(baseCurrency: currency),
    );
  }

  void _openSpendCashSheet(BuildContext context, String currency) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.tokens.bgPrimary,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(context.tokens.radiusLg)),
      ),
      builder: (ctx) => SpendCashSheet(baseCurrency: currency),
    );
  }

  void _openMoveMoneySheet(BuildContext context, String currency) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.tokens.bgPrimary,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(context.tokens.radiusLg)),
      ),
      builder: (ctx) => MoveMoneySheet(baseCurrency: currency),
    );
  }

  void _openFxConverterSheet(BuildContext context, String currency) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.tokens.bgPrimary,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(context.tokens.radiusLg)),
      ),
      builder: (ctx) => FxConverterSheet(baseCurrency: currency),
    );
  }
}
