import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/models/finance_models.dart';
import '../../../core/storage/vault_repository.dart';
import '../../../core/utils/currency_input_formatter.dart';
import '../../../core/utils/currency_utils.dart';
import '../../receipts/presentation/receipt_viewer_dialog.dart';

/// Inspect, Edit, or Delete any individual transaction with atomic double-entry balance adjustment.
class TransactionDetailSheet extends StatefulWidget {
  final TransactionModel transaction;
  final String baseCurrency;
  final String profileId;

  const TransactionDetailSheet({
    super.key,
    required this.transaction,
    required this.baseCurrency,
    required this.profileId,
  });

  @override
  State<TransactionDetailSheet> createState() => _TransactionDetailSheetState();
}

class _TransactionDetailSheetState extends State<TransactionDetailSheet> {
  bool _isEditing = false;
  late final TextEditingController _descCtrl;
  late final TextEditingController _amountCtrl;
  late final TextEditingController _noteCtrl;
  late DateTime _selectedDate;

  @override
  void initState() {
    super.initState();
    _descCtrl = TextEditingController(text: widget.transaction.description);
    _amountCtrl = TextEditingController(
      text: CurrencyUtils.formatInputAmount(
        widget.transaction.totalCents / 100.0,
        currency: widget.baseCurrency,
      ),
    );
    _noteCtrl = TextEditingController(text: widget.transaction.note ?? '');
    _selectedDate = widget.transaction.timestamp;
  }

  @override
  void dispose() {
    _descCtrl.dispose();
    _amountCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2015),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null && mounted) {
      setState(() {
        _selectedDate = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _selectedDate.hour,
          _selectedDate.minute,
        );
      });
    }
  }

  Future<void> _handleSaveEdit() async {
    final desc = _descCtrl.text.trim();
    final newAmountCents = CurrencyUtils.parseToCents(_amountCtrl.text.trim());
    if (desc.isEmpty || newAmountCents <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a description and valid amount.')),
      );
      return;
    }

    final oldPostings = widget.transaction.postings;
    late final List<PostingModel> newPostings;
    if (oldPostings.length == 2) {
      // Preserve exact sign direction of each leg
      newPostings = oldPostings.map((p) {
        final signed = p.amountCents >= 0 ? newAmountCents : -newAmountCents;
        return PostingModel(accountId: p.accountId, amountCents: signed);
      }).toList();
    } else {
      // Scale multi-leg postings proportionally if needed, preserving zero sum
      final oldTotal = widget.transaction.totalCents;
      if (oldTotal <= 0 || oldTotal == newAmountCents) {
        newPostings = oldPostings;
      } else {
        final ratio = newAmountCents / oldTotal;
        final scaled = oldPostings
            .map((p) => PostingModel(
                  accountId: p.accountId,
                  amountCents: (p.amountCents * ratio).round(),
                ))
            .toList();
        final remainder = scaled.fold<int>(0, (s, p) => s + p.amountCents);
        if (remainder != 0 && scaled.isNotEmpty) {
          final last = scaled.last;
          scaled[scaled.length - 1] = PostingModel(
            accountId: last.accountId,
            amountCents: last.amountCents - remainder,
          );
        }
        newPostings = scaled;
      }
    }

    HapticFeedback.mediumImpact();
    final note = _noteCtrl.text.trim();
    final ok = await VaultRepository.instance.updateTransaction(
      txId: widget.transaction.id,
      description: desc,
      postings: newPostings,
      timestamp: _selectedDate,
      note: note.isEmpty ? null : note,
    );

    if (!mounted) return;
    if (ok) {
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Transaction updated.', style: GoogleFonts.mukta(fontWeight: FontWeight.w600)),
          backgroundColor: context.tokens.statusIncome,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _handleDelete() async {
    final tokens = context.tokens;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: tokens.bgSurface,
        title: Text(
          'Delete Transaction?',
          style: GoogleFonts.spaceGrotesk(color: tokens.textPrimary, fontWeight: FontWeight.w800),
        ),
        content: Text(
          'Deleting "${widget.transaction.description}" will reverse its effect on your wallet balances.',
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
      HapticFeedback.heavyImpact();
      await VaultRepository.instance.deleteTransaction(widget.transaction.id);
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Transaction deleted & balances restored.',
              style: GoogleFonts.mukta(fontWeight: FontWeight.w600),
            ),
            backgroundColor: tokens.statusExpense,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.tokens;
    final repo = VaultRepository.instance;
    final tx = widget.transaction;
    final accountById = {for (final a in repo.accounts) a.id: a};
    final dateStr = '${_selectedDate.month}/${_selectedDate.day}/${_selectedDate.year}';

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
            // Header
            Row(
              children: [
                Container(
                  padding: EdgeInsets.all(tokens.space2),
                  decoration: BoxDecoration(
                    color: tokens.accentGold.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(tokens.radiusSm),
                  ),
                  child: Icon(
                    _isEditing ? Icons.edit_outlined : Icons.receipt_long_outlined,
                    color: tokens.accentGold,
                    size: 22,
                  ),
                ),
                SizedBox(width: tokens.space3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _isEditing ? 'EDIT TRANSACTION' : 'TRANSACTION DETAILS',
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
                        dateStr,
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

            if (!_isEditing) ...[
              // Read-only Inspection Card
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(tokens.space4),
                decoration: BoxDecoration(
                  color: tokens.bgSurfaceElevated,
                  borderRadius: BorderRadius.circular(tokens.radiusMd),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tx.description,
                      style: GoogleFonts.mukta(
                        color: tokens.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerLeft,
                      child: Text(
                        CurrencyUtils.format(tx.totalCents, currency: widget.baseCurrency),
                        style: tokens.numericStyle(
                          color: tokens.accentGold,
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (tx.note != null && tx.note!.trim().isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Text(
                        tx.note!,
                        style: GoogleFonts.mukta(color: tokens.textSecondary, fontSize: 12.5),
                      ),
                    ],
                  ],
                ),
              ),
              SizedBox(height: tokens.space3),

              // Double-Entry Ledger Legs
              Text(
                'LEDGER POSTINGS',
                style: GoogleFonts.spaceGrotesk(
                  color: tokens.textTertiary,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                ),
              ),
              const SizedBox(height: 6),
              ...tx.postings.map((p) {
                final acc = accountById[p.accountId];
                final accName = acc?.name ?? p.accountId;
                final isPositive = p.amountCents >= 0;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          accName,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.mukta(
                            color: tokens.textPrimary,
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${isPositive ? '+' : '-'}${CurrencyUtils.format(p.amountCents.abs(), currency: widget.baseCurrency)}',
                        style: tokens.numericStyle(
                          color: isPositive ? tokens.statusIncome : tokens.statusExpense,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                );
              }),

              if (tx.receiptPaths.isNotEmpty) ...[
                SizedBox(height: tokens.space3),
                OutlinedButton.icon(
                  onPressed: () {
                    showDialog(
                      context: context,
                      builder: (ctx) => ReceiptViewerDialog(
                        filename: tx.receiptPaths.first,
                        profileId: widget.profileId,
                        onDelete: () async {
                          await VaultRepository.instance.removeReceiptFromTransaction(
                            tx.id,
                            tx.receiptPaths.first,
                          );
                        },
                      ),
                    );
                  },
                  icon: Icon(Icons.attach_file_rounded, size: 16, color: tokens.accent),
                  label: Text('View Receipt (${tx.receiptPaths.length})'),
                ),
              ],

              SizedBox(height: tokens.space4),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      key: const ValueKey('tx_detail_delete_btn'),
                      onPressed: _handleDelete,
                      icon: Icon(Icons.delete_outline, size: 17, color: tokens.statusExpense),
                      label: Text(
                        'Delete',
                        style: GoogleFonts.spaceGrotesk(
                          color: tokens.statusExpense,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: tokens.statusExpense.withValues(alpha: 0.5)),
                      ),
                    ),
                  ),
                  SizedBox(width: tokens.space3),
                  Expanded(
                    child: FilledButton.icon(
                      key: const ValueKey('tx_detail_edit_btn'),
                      onPressed: () => setState(() => _isEditing = true),
                      icon: const Icon(Icons.edit_outlined, size: 17),
                      label: Text(
                        'Edit',
                        style: GoogleFonts.spaceGrotesk(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
            ] else ...[
              // Edit Form
              TextField(
                controller: _descCtrl,
                decoration: const InputDecoration(
                  labelText: 'Description',
                  prefixIcon: Icon(Icons.description_outlined, size: 20),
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
                  labelText: 'Amount',
                  prefixText: '${widget.baseCurrency} ',
                  prefixIcon: const Icon(Icons.payments_outlined, size: 20),
                ),
              ),
              SizedBox(height: tokens.space3),
              TextField(
                controller: _noteCtrl,
                decoration: const InputDecoration(
                  labelText: 'Note (Optional)',
                  prefixIcon: Icon(Icons.notes_outlined, size: 20),
                ),
              ),
              SizedBox(height: tokens.space3),
              InkWell(
                onTap: _pickDate,
                borderRadius: BorderRadius.circular(tokens.radiusSm),
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: tokens.space3, vertical: tokens.space3),
                  decoration: BoxDecoration(
                    color: tokens.bgSurfaceElevated,
                    borderRadius: BorderRadius.circular(tokens.radiusSm),
                    border: Border.all(color: tokens.borderSubtle),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.calendar_today_outlined, size: 16, color: tokens.accentGold),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Date: $dateStr',
                          style: GoogleFonts.mukta(color: tokens.textPrimary, fontSize: 13),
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
              SizedBox(height: tokens.space4),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => setState(() => _isEditing = false),
                      child: const Text('Cancel'),
                    ),
                  ),
                  SizedBox(width: tokens.space3),
                  Expanded(
                    child: FilledButton(
                      onPressed: _handleSaveEdit,
                      style: FilledButton.styleFrom(
                        backgroundColor: tokens.statusIncome,
                        foregroundColor: tokens.bgPrimary,
                      ),
                      child: const Text('Save Changes'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
