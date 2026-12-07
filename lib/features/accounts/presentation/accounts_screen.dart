import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/theme/frosted_scaffold.dart';
import '../../../core/models/finance_models.dart';
import '../../../core/storage/vault_repository.dart';
import '../../../core/utils/cashio_icons.dart';
import '../../../core/utils/currency_input_formatter.dart';
import '../../../core/utils/currency_utils.dart';
import '../../../core/widgets/collapsible_section.dart';
import '../../../core/widgets/luminous_card.dart';
import '../../savings/presentation/savings_goals_deck.dart';

class AccountsScreen extends StatefulWidget {
  const AccountsScreen({super.key});

  @override
  State<AccountsScreen> createState() => _AccountsScreenState();
}

class _AccountsScreenState extends State<AccountsScreen> {
  bool _showGoalsTab = false;

  @override
  Widget build(BuildContext context) {
    final repo = VaultRepository.instance;
    final tokens = context.tokens;
    final currency = repo.baseCurrency;

    return ListenableBuilder(
      listenable: repo,
      builder: (context, _) {
        final allAccounts = repo.accounts;
        final assetAccounts = allAccounts.where((a) => a.type == AccountType.asset).toList();
        final liabilityAccounts = allAccounts.where((a) => a.type == AccountType.liability).toList();
        final incomeAccounts = allAccounts.where((a) => a.type == AccountType.income).toList();
        final expenseAccounts = allAccounts.where((a) => a.type == AccountType.expense).toList();
        final categoryAccounts = [...incomeAccounts, ...expenseAccounts];

        final totalAssets = repo.totalAssetsCents;
        final totalLiabilities = repo.totalLiabilitiesCents;
        final netWorth = totalAssets - totalLiabilities;
        final hasDebt = totalLiabilities > 0;
        final disableAnim = MediaQuery.disableAnimationsOf(context);

        return FrostedScaffold(
          appBar: AppBar(
            title: Text(
              'WALLETS',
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
              // 1. Calm Luminous Summary Card
              StaggeredEntrance(
                index: 0,
                child: LuminousCard(
                  isHero: true,
                  glowColor: netWorth >= 0 ? tokens.accentGold : tokens.statusExpense,
                  padding: EdgeInsets.all(tokens.space4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (!hasDebt) ...[
                        Text(
                          'TOTAL IN WALLETS',
                          style: GoogleFonts.spaceGrotesk(
                            color: tokens.textSecondary,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                          ),
                        ),
                        const SizedBox(height: 6),
                        SizedBox(
                          width: double.infinity,
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            alignment: Alignment.centerLeft,
                            child: Text(
                              CurrencyUtils.format(totalAssets, currency: currency),
                              style: tokens.numericStyle(
                                color: tokens.textPrimary,
                                fontSize: 30,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.5,
                              ),
                            ),
                          ),
                        ),
                      ] else ...[
                        Row(
                          children: [
                            Expanded(
                              child: _buildSummaryColumn(
                                'CASH & BANK',
                                CurrencyUtils.format(totalAssets, currency: currency),
                                tokens.textPrimary,
                                tokens.textSecondary,
                                Icons.account_balance_wallet_outlined,
                                tokens,
                              ),
                            ),
                            Container(width: 1, height: 42, color: tokens.borderSubtle),
                            Expanded(
                              child: _buildSummaryColumn(
                                'DEBTS',
                                CurrencyUtils.format(totalLiabilities, currency: currency),
                                tokens.statusExpense,
                                tokens.textSecondary,
                                Icons.credit_card_outlined,
                                tokens,
                              ),
                            ),
                            Container(width: 1, height: 42, color: tokens.borderSubtle),
                            Expanded(
                              child: _buildSummaryColumn(
                                'NET WORTH',
                                CurrencyUtils.format(netWorth, currency: currency),
                                netWorth >= 0 ? tokens.statusIncome : tokens.statusExpense,
                                tokens.textSecondary,
                                Icons.shield_outlined,
                                tokens,
                              ),
                            ),
                          ],
                        ),
                      ],
                      SizedBox(height: tokens.space4),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: () => _showAddAccountSheet(context, currency),
                              icon: const Icon(Icons.add_rounded, size: 17),
                              label: const Text('Add Wallet', maxLines: 1, overflow: TextOverflow.ellipsis),
                              style: FilledButton.styleFrom(
                                backgroundColor: tokens.accentGold,
                                foregroundColor: tokens.bgPrimary,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(tokens.radiusPill),
                                ),
                                padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 10),
                              ),
                            ),
                          ),
                          if (assetAccounts.length >= 2) ...[
                            SizedBox(width: tokens.space2),
                            Expanded(
                              child: FilledButton.tonalIcon(
                                onPressed: () => _showTransferSheet(context, assetAccounts, currency),
                                icon: Icon(Icons.sync_alt_rounded, size: 17, color: tokens.accentGold),
                                label: Text(
                                  'Move Money',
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
                                  padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 10),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: tokens.space4),

              // 2. Clean 2-Tab Segmented Switcher (Accounts | Goals)
              StaggeredEntrance(
                index: 1,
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
                        child: _buildSegmentTab(
                          label: 'Accounts (${assetAccounts.length + liabilityAccounts.length})',
                          isSelected: !_showGoalsTab,
                          tokens: tokens,
                          onTap: () {
                            if (_showGoalsTab) {
                              HapticFeedback.selectionClick();
                              setState(() => _showGoalsTab = false);
                            }
                          },
                        ),
                      ),
                      Expanded(
                        child: _buildSegmentTab(
                          label: 'Goals (${repo.savingsGoals.length})',
                          isSelected: _showGoalsTab,
                          tokens: tokens,
                          onTap: () {
                            if (!_showGoalsTab) {
                              HapticFeedback.selectionClick();
                              setState(() => _showGoalsTab = true);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: tokens.space4),

              // 3. Smooth Switch between Accounts and Savings Goals
              AnimatedSwitcher(
                duration: disableAnim ? Duration.zero : const Duration(milliseconds: 360),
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
                child: _showGoalsTab
                    ? KeyedSubtree(
                        key: const ValueKey('wallets_goals_view'),
                        child: SavingsGoalsDeck(currency: currency),
                      )
                    : KeyedSubtree(
                        key: const ValueKey('wallets_accounts_view'),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            if (assetAccounts.isNotEmpty)
                              _buildAccountSection(
                                storageKey: 'wallets_cash_bank',
                                title: 'CASH & BANK',
                                summary: CurrencyUtils.format(totalAssets, currency: currency),
                                accounts: assetAccounts,
                                tokens: tokens,
                                onTransferTap: assetAccounts.length >= 2
                                    ? (acc) => _showTransferSheet(context, assetAccounts, currency, sourceAccount: acc)
                                    : null,
                              ),
                            if (liabilityAccounts.isNotEmpty) ...[
                              SizedBox(height: tokens.space4),
                              _buildAccountSection(
                                storageKey: 'wallets_debts',
                                title: 'DEBTS & CREDIT',
                                summary: CurrencyUtils.format(totalLiabilities, currency: currency),
                                accounts: liabilityAccounts,
                                tokens: tokens,
                              ),
                            ],
                            if (categoryAccounts.isNotEmpty) ...[
                              SizedBox(height: tokens.space4),
                              _buildAccountSection(
                                storageKey: 'wallets_categories',
                                title: 'CATEGORIES',
                                summary: '${categoryAccounts.length} categories',
                                accounts: categoryAccounts,
                                tokens: tokens,
                                initiallyExpanded: false,
                              ),
                            ],
                          ],
                        ),
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSegmentTab({
    required String label,
    required bool isSelected,
    required CashIOThemeExtension tokens,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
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
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.spaceGrotesk(
            color: isSelected ? tokens.bgPrimary : tokens.textSecondary,
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryColumn(
    String label,
    String value,
    Color valueColor,
    Color labelColor,
    IconData icon,
    CashIOThemeExtension tokens,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        children: [
          Icon(icon, size: 15, color: labelColor),
          const SizedBox(height: 4),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.spaceGrotesk(
              color: labelColor,
              fontSize: 9,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: tokens.numericStyle(
                color: valueColor,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAccountSection({
    required String storageKey,
    required String title,
    required String summary,
    required List<AccountModel> accounts,
    required CashIOThemeExtension tokens,
    bool initiallyExpanded = true,
    Function(AccountModel)? onTransferTap,
  }) {
    return CollapsibleSection(
      storageKey: storageKey,
      title: title,
      collapsedSummary: summary,
      initiallyExpanded: initiallyExpanded,
      child: Container(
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
            children: accounts.asMap().entries.map((entry) {
              final idx = entry.key;
              final acc = entry.value;
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (idx > 0)
                    Divider(color: tokens.borderSubtle, height: 1, indent: 62),
                  _buildAccountRow(
                    account: acc,
                    tokens: tokens,
                    onTransfer: onTransferTap != null ? () => onTransferTap(acc) : null,
                  ),
                ],
              );
            }).toList(),
          ),
        ),
      ),
    );
  }

  Widget _buildAccountRow({
    required AccountModel account,
    required CashIOThemeExtension tokens,
    VoidCallback? onTransfer,
  }) {
    final tint = _getAccountColor(account.type, tokens);
    final isLiability = account.type == AccountType.liability || account.type == AccountType.expense;

    return ListTile(
      contentPadding: const EdgeInsets.fromLTRB(14, 4, 6, 4),
      horizontalTitleGap: 12,
      leading: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: tint.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(tokens.radiusSm),
        ),
        child: Icon(account.icon, color: tint, size: 19),
      ),
      title: Text(
        account.name,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: GoogleFonts.mukta(
          color: tokens.textPrimary,
          fontWeight: FontWeight.w700,
          fontSize: 14.5,
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 118),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(
                CurrencyUtils.format(account.balanceCents, currency: account.currency),
                style: tokens.numericStyle(
                  color: isLiability && account.balanceCents != 0
                      ? tokens.statusExpense
                      : tokens.textPrimary,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
          SizedBox(
            width: 30,
            height: 30,
            child: PopupMenuButton<String>(
              icon: Icon(Icons.more_vert, size: 17, color: tokens.textTertiary),
              padding: EdgeInsets.zero,
              color: tokens.bgSurfaceElevated,
              onSelected: (action) {
                if (action == 'transfer' && onTransfer != null) {
                  HapticFeedback.lightImpact();
                  onTransfer();
                } else if (action == 'edit') {
                  _showEditAccountSheet(context, account);
                } else if (action == 'delete') {
                  _confirmDeleteAccount(context, account);
                }
              },
              itemBuilder: (ctx) => [
                if (onTransfer != null)
                  const PopupMenuItem(value: 'transfer', child: Text('Move Money')),
                const PopupMenuItem(value: 'edit', child: Text('Rename / Icon')),
                PopupMenuItem(
                  value: 'delete',
                  child: Text('Delete Wallet', style: TextStyle(color: tokens.statusExpense)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Color _getAccountColor(AccountType type, CashIOThemeExtension tokens) {
    switch (type) {
      case AccountType.asset:
        return tokens.accentGold;
      case AccountType.liability:
        return tokens.statusExpense;
      case AccountType.income:
        return tokens.statusIncome;
      case AccountType.expense:
        return tokens.statusExpense;
    }
  }

  // ---------------------------------------------------------------------------
  // Double-Entry Transfer Sheet
  // ---------------------------------------------------------------------------
  void _showTransferSheet(
    BuildContext context,
    List<AccountModel> assetAccounts,
    String baseCurrency, {
    AccountModel? sourceAccount,
  }) {
    if (assetAccounts.length < 2) return;

    final fromAcc = sourceAccount ?? assetAccounts.first;
    AccountModel toAcc = assetAccounts.firstWhere(
      (a) => a.id != fromAcc.id,
      orElse: () => assetAccounts.last,
    );

    final amountCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    final tokens = context.tokens;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: tokens.bgSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(tokens.radiusLg)),
      ),
      builder: (ctx) {
        AccountModel currentFrom = fromAcc;
        AccountModel currentTo = toAcc;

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
                        Icon(Icons.swap_horiz_rounded, color: tokens.statusIncome, size: 24),
                        const SizedBox(width: 8),
                        Text(
                          'TRANSFER FUNDS',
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
                      'Move balance between air-gapped asset accounts',
                      style: GoogleFonts.mukta(color: tokens.textSecondary, fontSize: 12),
                    ),
                    SizedBox(height: tokens.space4),

                    // From Account Selector
                    Text('FROM ACCOUNT', style: GoogleFonts.spaceGrotesk(color: tokens.textTertiary, fontSize: 10, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    DropdownButtonFormField<AccountModel>(
                      initialValue: currentFrom,
                      isExpanded: true,
                      dropdownColor: tokens.bgSurfaceElevated,
                      decoration: const InputDecoration(isDense: true),
                      items: assetAccounts.map((a) {
                        return DropdownMenuItem(
                          value: a,
                          child: Text(
                            '${a.name} (${CurrencyUtils.format(a.balanceCents, currency: a.currency)})',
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

                    // To Account Selector
                    Text('TO ACCOUNT', style: GoogleFonts.spaceGrotesk(color: tokens.textTertiary, fontSize: 10, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    DropdownButtonFormField<AccountModel>(
                      initialValue: currentTo,
                      isExpanded: true,
                      dropdownColor: tokens.bgSurfaceElevated,
                      decoration: const InputDecoration(isDense: true),
                      items: assetAccounts.where((a) => a.id != currentFrom.id).map((a) {
                        return DropdownMenuItem(
                          value: a,
                          child: Text(
                            '${a.name} (${CurrencyUtils.format(a.balanceCents, currency: a.currency)})',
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
                        labelText: 'Transfer Amount',
                        prefixText: '$baseCurrency ',
                      ),
                    ),
                    SizedBox(height: tokens.space3),

                    // Note
                    TextField(
                      controller: noteCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Note (Optional)',
                        hintText: 'e.g. ATM cash withdrawal',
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
                          final note = noteCtrl.text.trim();
                          final desc = note.isNotEmpty
                              ? note
                              : 'Transfer: ${currentFrom.name} -> ${currentTo.name}';

                          // Double-entry transfer:
                          // Debit recipient account (+cents)
                          // Credit source account (-cents)
                          // Sum = (+cents) + (-cents) = 0
                          final success = await VaultRepository.instance.recordTransaction(
                            description: desc,
                            postings: [
                              PostingModel(accountId: currentTo.id, amountCents: cents),
                              PostingModel(accountId: currentFrom.id, amountCents: -cents),
                            ],
                            note: 'Internal Account Transfer',
                          );

                          if (ctx.mounted) {
                            Navigator.pop(ctx);
                            if (success) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Transferred ${CurrencyUtils.format(cents, currency: baseCurrency)} from ${currentFrom.name} to ${currentTo.name}',
                                  ),
                                  backgroundColor: tokens.statusIncome,
                                ),
                              );
                            }
                          }
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: tokens.statusIncome,
                          foregroundColor: tokens.bgPrimary,
                        ),
                        child: Text(
                          'CONFIRM TRANSFER',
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
  // Add Account Sheet
  // ---------------------------------------------------------------------------
  void _showAddAccountSheet(BuildContext context, String baseCurrency) {
    final nameCtrl = TextEditingController();
    final balanceCtrl = TextEditingController();
    AccountType selectedType = AccountType.asset;
    IconData selectedIcon = Icons.account_balance_wallet_outlined;
    final tokens = context.tokens;

    final icons = [
      Icons.account_balance_wallet_outlined,
      Icons.account_balance_outlined,
      Icons.credit_card_outlined,
      Icons.savings_outlined,
      Icons.attach_money_rounded,
      Icons.shopping_bag_outlined,
      Icons.directions_car_outlined,
      Icons.home_outlined,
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
                      'CREATE NEW ACCOUNT',
                      style: GoogleFonts.spaceGrotesk(
                        color: tokens.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.0,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Add an asset, liability, income, or expense category to the ledger',
                      style: GoogleFonts.mukta(color: tokens.textSecondary, fontSize: 12),
                    ),
                    SizedBox(height: tokens.space4),

                    // Type Segmented Switcher
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: AccountType.values.map((type) {
                          final isSelected = selectedType == type;
                          return Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: ChoiceChip(
                              label: Text(type.name.toUpperCase()),
                              selected: isSelected,
                              onSelected: (val) {
                                if (val) {
                                  setSheetState(() => selectedType = type);
                                }
                              },
                              selectedColor: tokens.statusIncome,
                              labelStyle: GoogleFonts.spaceGrotesk(
                                color: isSelected ? tokens.bgPrimary : tokens.textPrimary,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    SizedBox(height: tokens.space4),

                    // Name
                    TextField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Account Name (e.g. Checking, Savings, Dining)',
                      ),
                    ),
                    SizedBox(height: tokens.space3),

                    // Initial Balance
                    if (selectedType == AccountType.asset || selectedType == AccountType.liability) ...[
                      TextField(
                        controller: balanceCtrl,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        inputFormatters: [
                          CurrencyInputFormatter(currency: baseCurrency),
                        ],
                        decoration: InputDecoration(
                          prefixText: '$baseCurrency ',
                          labelText: 'Opening Balance (Optional)',
                        ),
                      ),
                      SizedBox(height: tokens.space3),
                    ],

                    // Icon Picker
                    Text('CHOOSE ICON', style: GoogleFonts.spaceGrotesk(color: tokens.textTertiary, fontSize: 10, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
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

                    // Create Button
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: FilledButton(
                        onPressed: () {
                          final name = nameCtrl.text.trim();
                          if (name.isNotEmpty) {
                            final cents = CurrencyUtils.parseToCents(balanceCtrl.text);
                            VaultRepository.instance.addAccount(
                              name: name,
                              type: selectedType,
                              currency: baseCurrency,
                              initialBalanceCents: cents,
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
                          'CREATE ACCOUNT',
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

  void _showEditAccountSheet(BuildContext context, AccountModel account) {
    final nameCtrl = TextEditingController(text: account.name);
    IconData selectedIcon = account.icon;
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
                      'EDIT WALLET / ACCOUNT',
                      style: GoogleFonts.spaceGrotesk(
                        color: tokens.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: tokens.space4),
                    TextField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(labelText: 'Account Name'),
                    ),
                    SizedBox(height: tokens.space3),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: CashIOIcons.walletIcons.map((icon) {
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
                          await VaultRepository.instance.updateAccount(
                            accountId: account.id,
                            name: name,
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

  Future<void> _confirmDeleteAccount(BuildContext context, AccountModel account) async {
    final tokens = context.tokens;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: tokens.bgSurface,
        title: Text(
          'Delete "${account.name}"?',
          style: GoogleFonts.spaceGrotesk(color: tokens.textPrimary, fontWeight: FontWeight.w800),
        ),
        content: Text(
          account.balanceCents != 0
              ? 'This wallet still has a balance of ${CurrencyUtils.format(account.balanceCents, currency: account.currency)}. Move or clear the balance before deleting.'
              : 'Remove this empty wallet from your vault?',
          style: GoogleFonts.mukta(color: tokens.textSecondary, fontSize: 13),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          if (account.balanceCents == 0)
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
      final result = await VaultRepository.instance.deleteAccount(account.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result.message, style: GoogleFonts.mukta(fontWeight: FontWeight.w600)),
            backgroundColor: result.success ? tokens.statusIncome : tokens.statusExpense,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }
}
