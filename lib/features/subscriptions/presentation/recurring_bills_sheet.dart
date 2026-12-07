import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/models/finance_models.dart';
import '../../../core/storage/vault_repository.dart';
import '../../../core/utils/currency_input_formatter.dart';
import '../../../core/utils/currency_utils.dart';

/// Modal sheet for managing recurring income (salary, stipends) and bills/subscriptions
/// with scheduled double-entry postings and optional auto-post on due date.
class RecurringBillsSheet extends StatefulWidget {
  final String baseCurrency;

  const RecurringBillsSheet({super.key, required this.baseCurrency});

  @override
  State<RecurringBillsSheet> createState() => _RecurringBillsSheetState();
}

class _RecurringBillsSheetState extends State<RecurringBillsSheet> {
  bool _isCreatingNew = false;
  bool _isExpense = true;
  bool _autoPost = false;
  final _titleCtrl = TextEditingController();
  final _amountCtrl = TextEditingController();
  RecurringInterval _selectedInterval = RecurringInterval.monthly;
  DateTime _nextDueDate = DateTime.now().add(const Duration(days: 30));
  String? _selectedSourceId;
  String? _selectedDestId;

  @override
  void initState() {
    super.initState();
    _syncDefaultAccounts();
  }

  void _syncDefaultAccounts() {
    final repo = VaultRepository.instance;
    final assets = repo.accounts.where((a) => a.type == AccountType.asset).toList();
    final expenses = repo.accounts.where((a) => a.type == AccountType.expense).toList();
    final incomes = repo.accounts.where((a) => a.type == AccountType.income).toList();

    if (_isExpense) {
      _selectedSourceId = assets.isNotEmpty ? assets.first.id : null;
      _selectedDestId = expenses.isNotEmpty ? expenses.first.id : null;
    } else {
      _selectedSourceId = incomes.isNotEmpty ? incomes.first.id : null;
      _selectedDestId = assets.isNotEmpty ? assets.first.id : null;
    }
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _amountCtrl.dispose();
    super.dispose();
  }

  Future<void> _handlePostDue(RecurringTransactionModel item) async {
    HapticFeedback.mediumImpact();
    final success = await VaultRepository.instance.postDueRecurringTransaction(item.id);
    if (!mounted) return;
    if (success) {
      final sign = item.isExpense ? '-' : '+';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Posted "${item.title}" ($sign${CurrencyUtils.format(item.amountCents, currency: widget.baseCurrency)}) to ledger.',
            style: GoogleFonts.mukta(fontWeight: FontWeight.w600),
          ),
          backgroundColor: item.isExpense ? context.tokens.accentGold : context.tokens.statusIncome,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _pickDueDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _nextDueDate,
      firstDate: now.subtract(const Duration(days: 30)),
      lastDate: now.add(const Duration(days: 365 * 5)),
    );
    if (picked != null && mounted) {
      setState(() => _nextDueDate = picked);
    }
  }

  Future<void> _handleCreate() async {
    final title = _titleCtrl.text.trim();
    final cents = CurrencyUtils.parseToCents(_amountCtrl.text.trim());
    if (title.isEmpty || cents <= 0 || _selectedSourceId == null || _selectedDestId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill all required fields with a valid amount.')),
      );
      return;
    }

    HapticFeedback.lightImpact();
    await VaultRepository.instance.addRecurringTransaction(
      title: title,
      amountCents: cents,
      sourceAccountId: _selectedSourceId!,
      destinationAccountId: _selectedDestId!,
      interval: _selectedInterval,
      nextDueDate: _nextDueDate,
      isExpense: _isExpense,
      autoPost: _autoPost,
      icon: _isExpense ? Icons.receipt_long : Icons.work_outline_rounded,
    );

    if (!mounted) return;
    setState(() {
      _isCreatingNew = false;
      _titleCtrl.clear();
      _amountCtrl.clear();
      _autoPost = false;
      _nextDueDate = DateTime.now().add(const Duration(days: 30));
    });
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final repo = VaultRepository.instance;

    return ListenableBuilder(
      listenable: repo,
      builder: (context, _) {
        final recurringList = repo.recurringTransactions;
        final assets = repo.accounts.where((a) => a.type == AccountType.asset).toList();
        final expenses = repo.accounts.where((a) => a.type == AccountType.expense).toList();
        final incomes = repo.accounts.where((a) => a.type == AccountType.income).toList();

        final sourceOptions = _isExpense ? assets : incomes;
        final destOptions = _isExpense ? expenses : assets;

        final validSourceId = sourceOptions.any((a) => a.id == _selectedSourceId)
            ? _selectedSourceId
            : (sourceOptions.isNotEmpty ? sourceOptions.first.id : null);
        final validDestId = destOptions.any((a) => a.id == _selectedDestId)
            ? _selectedDestId
            : (destOptions.isNotEmpty ? destOptions.first.id : null);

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
                // Header Bar
                Row(
                  children: [
                    Container(
                      padding: EdgeInsets.all(tokens.space2),
                      decoration: BoxDecoration(
                        color: tokens.accentGold.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(tokens.radiusSm),
                      ),
                      child: Icon(Icons.repeat_rounded, color: tokens.accentGold, size: 24),
                    ),
                    SizedBox(width: tokens.space3),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'RECURRING INCOME & BILLS',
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
                            'Scheduled salaries, bills & subscriptions',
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

                if (!_isCreatingNew) ...[
                  if (recurringList.isEmpty) ...[
                    Container(
                      padding: EdgeInsets.all(tokens.space5),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: tokens.bgSurfaceElevated,
                        borderRadius: BorderRadius.circular(tokens.radiusMd),
                        border: Border.all(color: tokens.borderHairline),
                      ),
                      child: Column(
                        children: [
                          Icon(Icons.calendar_today_outlined, size: 34, color: tokens.textTertiary),
                          const SizedBox(height: 8),
                          Text(
                            'No recurring schedules yet',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.spaceGrotesk(
                              color: tokens.textPrimary,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Register monthly salaries, stipends, rent, or subscriptions for one-tap or automatic double-entry posting.',
                            textAlign: TextAlign.center,
                            style: GoogleFonts.mukta(color: tokens.textSecondary, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ] else ...[
                    ...recurringList.map((item) {
                      final isDue = item.isDue;
                      final accentColor = item.isExpense ? tokens.statusExpense : tokens.statusIncome;
                      final sign = item.isExpense ? '-' : '+';

                      return Container(
                        margin: EdgeInsets.only(bottom: tokens.space3),
                        padding: EdgeInsets.all(tokens.space4),
                        decoration: BoxDecoration(
                          color: tokens.bgSurfaceElevated,
                          borderRadius: BorderRadius.circular(tokens.radiusMd),
                          border: Border.all(
                            color: isDue ? accentColor.withValues(alpha: 0.6) : tokens.borderHairline,
                            width: isDue ? 1.4 : 1.0,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(
                                    color: accentColor.withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(tokens.radiusSm),
                                  ),
                                  child: Icon(item.icon, size: 19, color: accentColor),
                                ),
                                SizedBox(width: tokens.space3),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.mukta(
                                          color: tokens.textPrimary,
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Wrap(
                                        spacing: 6,
                                        runSpacing: 4,
                                        children: [
                                          _badge(
                                            item.isExpense ? 'BILL' : 'INCOME',
                                            accentColor,
                                            tokens,
                                          ),
                                          _badge(
                                            item.interval.name.toUpperCase(),
                                            isDue ? tokens.accentGold : tokens.textSecondary,
                                            tokens,
                                          ),
                                          if (item.autoPost)
                                            _badge('AUTO', tokens.statusIncome, tokens),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                ConstrainedBox(
                                  constraints: const BoxConstraints(maxWidth: 118),
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    alignment: Alignment.centerRight,
                                    child: Text(
                                      '$sign${CurrencyUtils.format(item.amountCents, currency: widget.baseCurrency)}',
                                      style: tokens.numericStyle(
                                        color: accentColor,
                                        fontWeight: FontWeight.w800,
                                        fontSize: 13.5,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            SizedBox(height: tokens.space3),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'Next: ${item.nextDueDate.month}/${item.nextDueDate.day}/${item.nextDueDate.year}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.mukta(
                                      color: isDue ? tokens.accentChampagne : tokens.textSecondary,
                                      fontSize: 11.5,
                                      fontWeight: isDue ? FontWeight.w700 : FontWeight.w500,
                                    ),
                                  ),
                                ),
                                InkWell(
                                  onTap: () => _handlePostDue(item),
                                  borderRadius: BorderRadius.circular(tokens.radiusPill),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: accentColor.withValues(alpha: 0.16),
                                      borderRadius: BorderRadius.circular(tokens.radiusPill),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.bolt, size: 13, color: accentColor),
                                        const SizedBox(width: 3),
                                        Text(
                                          'Post Now',
                                          style: GoogleFonts.mukta(
                                            color: accentColor,
                                            fontSize: 11.5,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                IconButton(
                                  icon: Icon(Icons.delete_outline, size: 17, color: tokens.textTertiary),
                                  tooltip: 'Delete schedule',
                                  onPressed: () {
                                    HapticFeedback.lightImpact();
                                    repo.removeRecurringTransaction(item.id);
                                  },
                                  visualDensity: VisualDensity.compact,
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                  SizedBox(height: tokens.space4),

                  SizedBox(
                    width: double.infinity,
                    height: 46,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        setState(() {
                          _isCreatingNew = true;
                          _syncDefaultAccounts();
                        });
                      },
                      icon: const Icon(Icons.add, size: 18),
                      label: Text(
                        'NEW RECURRING SCHEDULE',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.spaceGrotesk(
                          fontWeight: FontWeight.w800,
                          fontSize: 12,
                          letterSpacing: 0.6,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: tokens.accentGold,
                        side: BorderSide(color: tokens.accentGold.withValues(alpha: 0.5)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(tokens.radiusMd)),
                      ),
                    ),
                  ),
                ] else ...[
                  // Create New Form
                  Text(
                    'NEW RECURRING SCHEDULE',
                    style: GoogleFonts.spaceGrotesk(
                      color: tokens.accentGold,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                    ),
                  ),
                  SizedBox(height: tokens.space3),

                  // 2-Way Income / Salary vs Bill / Expense Toggle
                  Row(
                    children: [
                      Expanded(
                        child: _typeToggleButton(
                          key: const ValueKey('recurring_type_expense'),
                          label: 'Bill / Expense',
                          icon: Icons.north_east_rounded,
                          selected: _isExpense,
                          activeColor: tokens.statusExpense,
                          tokens: tokens,
                          onTap: () {
                            if (!_isExpense) {
                              setState(() {
                                _isExpense = true;
                                _syncDefaultAccounts();
                              });
                            }
                          },
                        ),
                      ),
                      SizedBox(width: tokens.space2),
                      Expanded(
                        child: _typeToggleButton(
                          key: const ValueKey('recurring_type_income'),
                          label: 'Income / Salary',
                          icon: Icons.south_west_rounded,
                          selected: !_isExpense,
                          activeColor: tokens.statusIncome,
                          tokens: tokens,
                          onTap: () {
                            if (_isExpense) {
                              setState(() {
                                _isExpense = false;
                                _syncDefaultAccounts();
                              });
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: tokens.space3),

                  TextField(
                    controller: _titleCtrl,
                    decoration: InputDecoration(
                      labelText: _isExpense ? 'Bill / Subscription Title' : 'Income / Salary Title',
                      hintText: _isExpense
                          ? 'e.g. Rent, Internet, Gym, Netflix'
                          : 'e.g. Monthly Salary, Freelance, Stipend',
                      prefixIcon: const Icon(Icons.label_outline, size: 20),
                    ),
                  ),
                  SizedBox(height: tokens.space3),

                  TextField(
                    controller: _amountCtrl,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [
                      CurrencyInputFormatter(currency: widget.baseCurrency),
                    ],
                    decoration: InputDecoration(
                      labelText: _isExpense ? 'Bill Amount' : 'Income Amount',
                      prefixText: '${widget.baseCurrency} ',
                      prefixIcon: const Icon(Icons.payments_outlined, size: 20),
                    ),
                  ),
                  SizedBox(height: tokens.space3),

                  // Frequency
                  Text(
                    'FREQUENCY',
                    style: GoogleFonts.spaceGrotesk(
                      color: tokens.textTertiary,
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: RecurringInterval.values.map((interval) {
                        final isSel = _selectedInterval == interval;
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(interval.name.toUpperCase()),
                            selected: isSel,
                            onSelected: (val) {
                              if (val) setState(() => _selectedInterval = interval);
                            },
                            selectedColor: tokens.accentGold,
                            labelStyle: GoogleFonts.spaceGrotesk(
                              color: isSel ? tokens.bgPrimary : tokens.textPrimary,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  SizedBox(height: tokens.space3),

                  // Next Due Date Picker
                  InkWell(
                    onTap: _pickDueDate,
                    borderRadius: BorderRadius.circular(tokens.radiusSm),
                    child: Container(
                      padding: EdgeInsets.symmetric(horizontal: tokens.space3, vertical: tokens.space3),
                      decoration: BoxDecoration(
                        color: tokens.bgSurfaceElevated,
                        borderRadius: BorderRadius.circular(tokens.radiusSm),
                        border: Border.all(color: tokens.borderHairline),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.event_outlined, size: 18, color: tokens.accentGold),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Next Due Date: ${_nextDueDate.month}/${_nextDueDate.day}/${_nextDueDate.year}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.mukta(
                                color: tokens.textPrimary,
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Text(
                            'Change',
                            style: GoogleFonts.spaceGrotesk(
                              color: tokens.accentGold,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: tokens.space3),

                  // Source Account Dropdown
                  if (sourceOptions.isNotEmpty) ...[
                    Text(
                      _isExpense ? 'PAY FROM WALLET' : 'INCOME SOURCE',
                      style: GoogleFonts.spaceGrotesk(
                        color: tokens.textTertiary,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    DropdownButtonFormField<String>(
                      key: ValueKey('src_${_isExpense}_${validSourceId ?? "none"}'),
                      initialValue: validSourceId,
                      isExpanded: true,
                      dropdownColor: tokens.bgSurfaceElevated,
                      decoration: const InputDecoration(isDense: true),
                      items: sourceOptions.map((a) {
                        return DropdownMenuItem(
                          value: a.id,
                          child: Text(a.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                        );
                      }).toList(),
                      onChanged: (val) => setState(() => _selectedSourceId = val),
                    ),
                    SizedBox(height: tokens.space3),
                  ],

                  // Destination Account Dropdown
                  if (destOptions.isNotEmpty) ...[
                    Text(
                      _isExpense ? 'EXPENSE CATEGORY' : 'DEPOSIT TO WALLET',
                      style: GoogleFonts.spaceGrotesk(
                        color: tokens.textTertiary,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    DropdownButtonFormField<String>(
                      key: ValueKey('dst_${_isExpense}_${validDestId ?? "none"}'),
                      initialValue: validDestId,
                      isExpanded: true,
                      dropdownColor: tokens.bgSurfaceElevated,
                      decoration: const InputDecoration(isDense: true),
                      items: destOptions.map((e) {
                        return DropdownMenuItem(
                          value: e.id,
                          child: Text(e.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                        );
                      }).toList(),
                      onChanged: (val) => setState(() => _selectedDestId = val),
                    ),
                    SizedBox(height: tokens.space3),
                  ],

                  // Auto-Post Switch
                  Material(
                    color: tokens.bgSurfaceElevated,
                    borderRadius: BorderRadius.circular(tokens.radiusSm),
                    clipBehavior: Clip.antiAlias,
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: tokens.space3),
                      child: SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          'Auto-post when due',
                          style: GoogleFonts.mukta(
                            color: tokens.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(
                          'Automatically record into ledger when you unlock your vault',
                          style: GoogleFonts.mukta(color: tokens.textSecondary, fontSize: 11),
                        ),
                        value: _autoPost,
                        activeTrackColor: tokens.statusIncome,
                        onChanged: (v) => setState(() => _autoPost = v),
                      ),
                    ),
                  ),
                  SizedBox(height: tokens.space4),

                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => setState(() => _isCreatingNew = false),
                          child: const Text('Cancel'),
                        ),
                      ),
                      SizedBox(width: tokens.space3),
                      Expanded(
                        child: FilledButton(
                          onPressed: _handleCreate,
                          style: FilledButton.styleFrom(
                            backgroundColor: _isExpense ? tokens.accentGold : tokens.statusIncome,
                            foregroundColor: tokens.bgPrimary,
                          ),
                          child: const Text('Save Schedule'),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _badge(String text, Color color, CashIOThemeExtension tokens) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(tokens.radiusXs),
      ),
      child: Text(
        text,
        style: GoogleFonts.spaceGrotesk(
          color: color,
          fontSize: 9,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _typeToggleButton({
    required Key key,
    required String label,
    required IconData icon,
    required bool selected,
    required Color activeColor,
    required CashIOThemeExtension tokens,
    required VoidCallback onTap,
  }) {
    return InkWell(
      key: key,
      onTap: onTap,
      borderRadius: BorderRadius.circular(tokens.radiusSm),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? activeColor.withValues(alpha: 0.18) : tokens.bgSurfaceElevated,
          borderRadius: BorderRadius.circular(tokens.radiusSm),
          border: Border.all(
            color: selected ? activeColor : tokens.borderHairline,
            width: selected ? 1.5 : 1.0,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 15, color: selected ? activeColor : tokens.textSecondary),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: GoogleFonts.spaceGrotesk(
                  color: selected ? activeColor : tokens.textSecondary,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
