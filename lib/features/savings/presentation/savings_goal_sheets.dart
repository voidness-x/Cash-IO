import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/models/finance_models.dart';
import '../../../core/storage/vault_repository.dart';
import '../../../core/utils/cashio_icons.dart';
import '../../../core/utils/currency_input_formatter.dart';
import '../../../core/utils/currency_utils.dart';

/// Modal sheet to create or edit a Wish-List Item / Savings Goal Vault
class CreateSavingsGoalSheet extends StatefulWidget {
  final String baseCurrency;
  final SavingsGoalModel? existingGoal;

  const CreateSavingsGoalSheet({
    super.key,
    required this.baseCurrency,
    this.existingGoal,
  });

  @override
  State<CreateSavingsGoalSheet> createState() => _CreateSavingsGoalSheetState();
}

class _CreateSavingsGoalSheetState extends State<CreateSavingsGoalSheet> {
  final _nameCtrl = TextEditingController();
  final _targetCtrl = TextEditingController();
  final _initialDepositCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();
  bool _isLocked = false;
  IconData _selectedIcon = Icons.shopping_bag_outlined;
  int _targetDays = 90;

  bool get _isEditing => widget.existingGoal != null;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingGoal;
    if (existing != null) {
      _nameCtrl.text = existing.name;
      _targetCtrl.text = CurrencyUtils.formatInputAmount(
        existing.targetAmountCents / 100.0,
        currency: widget.baseCurrency,
      );
      _noteCtrl.text = existing.note ?? '';
      _isLocked = existing.isLocked;
      _selectedIcon = existing.icon;
      final days = existing.targetDate.difference(DateTime.now()).inDays;
      _targetDays = [30, 60, 90, 180, 365].reduce(
        (a, b) => (a - days).abs() < (b - days).abs() ? a : b,
      );
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _targetCtrl.dispose();
    _initialDepositCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleSave() async {
    final name = _nameCtrl.text.trim();
    final targetCents = CurrencyUtils.parseToCents(_targetCtrl.text.trim());
    final initialCents = CurrencyUtils.parseToCents(_initialDepositCtrl.text.trim());
    final note = _noteCtrl.text.trim();

    if (name.isEmpty || targetCents <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a goal name and valid target amount.')),
      );
      return;
    }

    HapticFeedback.mediumImpact();
    if (_isEditing) {
      final updated = widget.existingGoal!.copyWith(
        name: name,
        targetAmountCents: targetCents,
        targetDate: DateTime.now().add(Duration(days: _targetDays)),
        isLocked: _isLocked,
        icon: _selectedIcon,
        note: note.isEmpty ? null : note,
      );
      await VaultRepository.instance.updateSavingsGoal(updated);
    } else {
      await VaultRepository.instance.addSavingsGoal(
        name: name,
        targetAmountCents: targetCents,
        targetDate: DateTime.now().add(Duration(days: _targetDays)),
        isLocked: _isLocked,
        icon: _selectedIcon,
        initialDepositCents: initialCents,
        note: note.isEmpty ? null : note,
      );
    }

    if (!mounted) return;
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          _isEditing ? 'Updated goal "$name".' : 'Added "$name" to Wish List & Goals.',
          style: GoogleFonts.mukta(fontWeight: FontWeight.w600),
        ),
        backgroundColor: context.tokens.statusIncome,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;

    return Padding(
      padding: EdgeInsets.only(
        left: tokens.space5,
        right: tokens.space5,
        top: tokens.space5,
        bottom: MediaQuery.of(context).viewInsets.bottom + tokens.space6,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: EdgeInsets.all(tokens.space2),
                  decoration: BoxDecoration(
                    color: tokens.statusIncome.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(tokens.radiusSm),
                  ),
                  child: Icon(_selectedIcon, color: tokens.statusIncome, size: 24),
                ),
                SizedBox(width: tokens.space3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _isEditing ? 'EDIT WISH-LIST GOAL' : 'NEW WISH-LIST / SAVINGS GOAL',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.spaceGrotesk(
                          color: tokens.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.8,
                        ),
                      ),
                      Text(
                        'Save up for items to buy or emergency reserves',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.mukta(color: tokens.textSecondary, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.close, color: tokens.textSecondary, size: 20),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            SizedBox(height: tokens.space4),

            TextField(
              controller: _nameCtrl,
              decoration: const InputDecoration(
                labelText: 'Item or Goal Name',
                hintText: 'e.g. New Laptop, Headphones, Emergency Fund',
                prefixIcon: Icon(Icons.label_outline, size: 20),
              ),
            ),
            SizedBox(height: tokens.space3),

            TextField(
              controller: _targetCtrl,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                CurrencyInputFormatter(currency: widget.baseCurrency),
              ],
              decoration: InputDecoration(
                labelText: 'Target Price / Amount',
                prefixText: '${widget.baseCurrency} ',
                prefixIcon: const Icon(Icons.track_changes, size: 20),
              ),
            ),
            SizedBox(height: tokens.space3),

            if (!_isEditing) ...[
              TextField(
                controller: _initialDepositCtrl,
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  CurrencyInputFormatter(currency: widget.baseCurrency),
                ],
                decoration: InputDecoration(
                  labelText: 'Already Saved (Optional)',
                  prefixText: '${widget.baseCurrency} ',
                  prefixIcon: const Icon(Icons.account_balance_wallet_outlined, size: 20),
                ),
              ),
              SizedBox(height: tokens.space3),
            ],

            TextField(
              controller: _noteCtrl,
              decoration: const InputDecoration(
                labelText: 'Note / Store (Optional)',
                hintText: 'e.g. Store name, model, or target link note',
                prefixIcon: Icon(Icons.notes_outlined, size: 20),
              ),
            ),
            SizedBox(height: tokens.space3),

            // Target Horizon Chips
            Text(
              'TARGET TIMEFRAME',
              style: GoogleFonts.spaceGrotesk(
                color: tokens.textTertiary,
                fontSize: 10,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [30, 60, 90, 180, 365].map((days) {
                final isSel = _targetDays == days;
                final label = days < 365 ? '$days Days' : '1 Year';
                return ChoiceChip(
                  label: Text(label),
                  selected: isSel,
                  onSelected: (val) {
                    if (val) setState(() => _targetDays = days);
                  },
                  selectedColor: tokens.statusIncome,
                  labelStyle: GoogleFonts.spaceGrotesk(
                    color: isSel ? tokens.bgPrimary : tokens.textPrimary,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                );
              }).toList(),
            ),
            SizedBox(height: tokens.space3),

            // Lock Switch
            Material(
              color: tokens.bgSurfaceElevated,
              borderRadius: BorderRadius.circular(tokens.radiusSm),
              clipBehavior: Clip.antiAlias,
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: tokens.space3, vertical: tokens.space2),
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  secondary: Icon(
                    _isLocked ? Icons.lock_outline : Icons.lock_open_outlined,
                    color: _isLocked ? tokens.accentGold : tokens.textTertiary,
                  ),
                  title: Text(
                    'Lock Goal (Discipline Protection)',
                    style: GoogleFonts.spaceGrotesk(
                      color: tokens.textPrimary,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  subtitle: Text(
                    'Requires unlocking before withdrawing saved money',
                    style: GoogleFonts.mukta(color: tokens.textSecondary, fontSize: 11),
                  ),
                  value: _isLocked,
                  activeTrackColor: tokens.statusIncome,
                  onChanged: (val) => setState(() => _isLocked = val),
                ),
              ),
            ),
            SizedBox(height: tokens.space4),

            // Wish-List Icon Picker
            Text(
              'ITEM / GOAL ICON',
              style: GoogleFonts.spaceGrotesk(
                color: tokens.textTertiary,
                fontSize: 10,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: CashIOIcons.wishListIcons.map((icon) {
                final isSel = _selectedIcon == icon;
                return InkWell(
                  onTap: () => setState(() => _selectedIcon = icon),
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
                onPressed: _handleSave,
                style: FilledButton.styleFrom(
                  backgroundColor: tokens.statusIncome,
                  foregroundColor: tokens.bgPrimary,
                ),
                child: Text(
                  _isEditing ? 'SAVE CHANGES' : 'ADD GOAL TO WISH LIST',
                  style: GoogleFonts.spaceGrotesk(fontWeight: FontWeight.w800),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Deposit or Transfer Funds into a Goal Vault
class DepositToGoalSheet extends StatefulWidget {
  final SavingsGoalModel goal;
  final String baseCurrency;

  const DepositToGoalSheet({super.key, required this.goal, required this.baseCurrency});

  @override
  State<DepositToGoalSheet> createState() => _DepositToGoalSheetState();
}

class _DepositToGoalSheetState extends State<DepositToGoalSheet> {
  final _amountCtrl = TextEditingController();

  @override
  void dispose() {
    _amountCtrl.dispose();
    super.dispose();
  }

  void _handleDeposit() {
    final cents = CurrencyUtils.parseToCents(_amountCtrl.text.trim());
    if (cents <= 0) return;

    HapticFeedback.mediumImpact();
    VaultRepository.instance.depositToGoal(widget.goal.id, cents);
    Navigator.pop(context);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Added ${CurrencyUtils.format(cents, currency: widget.baseCurrency)} to ${widget.goal.name}',
          style: GoogleFonts.mukta(fontWeight: FontWeight.w600),
        ),
        backgroundColor: context.tokens.statusIncome,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final quickIncrements = widget.baseCurrency == 'IQD'
        ? const [10000, 25000, 50000, 100000]
        : const [25, 50, 100, 250];

    return Padding(
      padding: EdgeInsets.only(
        left: tokens.space5,
        right: tokens.space5,
        top: tokens.space5,
        bottom: MediaQuery.of(context).viewInsets.bottom + tokens.space6,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Save into ${widget.goal.name}',
            style: GoogleFonts.spaceGrotesk(
              color: tokens.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Target: ${CurrencyUtils.format(widget.goal.targetAmountCents, currency: widget.baseCurrency)} • Saved: ${CurrencyUtils.format(widget.goal.currentBalanceCents, currency: widget.baseCurrency)}',
            style: GoogleFonts.mukta(color: tokens.textSecondary, fontSize: 12),
          ),
          SizedBox(height: tokens.space4),

          TextField(
            controller: _amountCtrl,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            inputFormatters: [
              CurrencyInputFormatter(currency: widget.baseCurrency),
            ],
            autofocus: true,
            decoration: InputDecoration(
              labelText: 'Amount to Save',
              prefixText: '${widget.baseCurrency} ',
            ),
          ),
          SizedBox(height: tokens.space3),

          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: quickIncrements.map((inc) {
              return ActionChip(
                label: Text('+${CurrencyUtils.formatInputAmount(inc.toDouble(), currency: widget.baseCurrency)}'),
                onPressed: () {
                  final cur = CurrencyUtils.parseToDouble(_amountCtrl.text);
                  _amountCtrl.text = CurrencyUtils.formatInputAmount(
                    cur + inc,
                    currency: widget.baseCurrency,
                  );
                },
              );
            }).toList(),
          ),
          SizedBox(height: tokens.space5),

          SizedBox(
            width: double.infinity,
            height: 48,
            child: FilledButton(
              onPressed: _handleDeposit,
              style: FilledButton.styleFrom(
                backgroundColor: tokens.statusIncome,
                foregroundColor: tokens.bgPrimary,
              ),
              child: Text('CONFIRM DEPOSIT', style: GoogleFonts.spaceGrotesk(fontWeight: FontWeight.w800)),
            ),
          ),
        ],
      ),
    );
  }
}

/// Confirm marking a wish-list goal as purchased (optionally recording an expense transaction)
class MarkGoalPurchasedSheet extends StatefulWidget {
  final SavingsGoalModel goal;
  final String baseCurrency;

  const MarkGoalPurchasedSheet({
    super.key,
    required this.goal,
    required this.baseCurrency,
  });

  @override
  State<MarkGoalPurchasedSheet> createState() => _MarkGoalPurchasedSheetState();
}

class _MarkGoalPurchasedSheetState extends State<MarkGoalPurchasedSheet> {
  bool _recordExpense = false;
  String? _selectedWalletId;

  @override
  void initState() {
    super.initState();
    final assets = VaultRepository.instance.accounts
        .where((a) => a.type == AccountType.asset)
        .toList();
    if (assets.isNotEmpty) {
      _selectedWalletId = assets.first.id;
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final assets = VaultRepository.instance.accounts
        .where((a) => a.type == AccountType.asset)
        .toList();

    return Padding(
      padding: EdgeInsets.only(
        left: tokens.space5,
        right: tokens.space5,
        top: tokens.space5,
        bottom: MediaQuery.of(context).viewInsets.bottom + tokens.space6,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.check_circle_outline_rounded, color: tokens.statusIncome, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Mark "${widget.goal.name}" Purchased',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.spaceGrotesk(
                    color: tokens.textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Celebrate hitting your goal! You can also log this purchase in your transaction ledger.',
            style: GoogleFonts.mukta(color: tokens.textSecondary, fontSize: 12.5),
          ),
          SizedBox(height: tokens.space3),
          Material(
            color: tokens.bgSurfaceElevated,
            borderRadius: BorderRadius.circular(tokens.radiusSm),
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: tokens.space3),
              child: SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(
                  'Also record as Expense in ledger',
                  style: GoogleFonts.mukta(
                    color: tokens.textPrimary,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                value: _recordExpense,
                activeTrackColor: tokens.accentGold,
                onChanged: (v) => setState(() => _recordExpense = v),
              ),
            ),
          ),
          if (_recordExpense && assets.isNotEmpty) ...[
            SizedBox(height: tokens.space3),
            DropdownButtonFormField<String>(
              initialValue: _selectedWalletId,
              isExpanded: true,
              dropdownColor: tokens.bgSurfaceElevated,
              decoration: const InputDecoration(
                labelText: 'Pay From Wallet',
                isDense: true,
              ),
              items: assets
                  .map((a) => DropdownMenuItem(value: a.id, child: Text(a.name)))
                  .toList(),
              onChanged: (v) => setState(() => _selectedWalletId = v),
            ),
          ],
          SizedBox(height: tokens.space4),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Cancel'),
                ),
              ),
              SizedBox(width: tokens.space3),
              Expanded(
                child: FilledButton(
                  onPressed: () async {
                    HapticFeedback.mediumImpact();
                    await VaultRepository.instance.markGoalPurchased(
                      widget.goal.id,
                      recordExpense: _recordExpense,
                      walletId: _selectedWalletId,
                    );
                    if (context.mounted) Navigator.pop(context);
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: tokens.statusIncome,
                    foregroundColor: tokens.bgPrimary,
                  ),
                  child: const Text('Mark Purchased'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
