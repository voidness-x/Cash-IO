import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/security/hardware_vault_service.dart';

/// Modal sheet for securely rotating a vault's 6-Digit Master PIN with live verification,
/// salt rotation, and brute-force lockout awareness.
class ChangePinDialog extends StatefulWidget {
  final String profileId;

  const ChangePinDialog({super.key, required this.profileId});

  @override
  State<ChangePinDialog> createState() => _ChangePinDialogState();
}

class _ChangePinDialogState extends State<ChangePinDialog> {
  final _currentCtrl = TextEditingController();
  final _newCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();
  bool _obscure = true;
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void dispose() {
    _currentCtrl.dispose();
    _newCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final currentPin = _currentCtrl.text.trim();
    final newPin = _newCtrl.text.trim();
    final confirmPin = _confirmCtrl.text.trim();

    if (!RegExp(r'^\d{6}$').hasMatch(currentPin)) {
      setState(() => _errorMessage = 'Enter your current 6-digit PIN.');
      return;
    }
    if (!RegExp(r'^\d{6}$').hasMatch(newPin)) {
      setState(() => _errorMessage = 'New PIN must be exactly 6 numeric digits.');
      return;
    }
    if (newPin != confirmPin) {
      setState(() => _errorMessage = 'New PIN and confirmation do not match.');
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    final result = await HardwareVaultService.instance.changeProfilePin(
      profileId: widget.profileId,
      currentPin: currentPin,
      newPin: newPin,
    );

    if (!mounted) return;

    if (result.success) {
      HapticFeedback.mediumImpact();
      Navigator.pop(context, true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            result.message,
            style: GoogleFonts.mukta(fontWeight: FontWeight.w700),
          ),
          backgroundColor: context.tokens.statusIncome,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      HapticFeedback.heavyImpact();
      setState(() {
        _isSaving = false;
        _errorMessage = result.message;
      });
    }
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
                    color: tokens.accentGold.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(tokens.radiusSm),
                  ),
                  child: Icon(Icons.pin_outlined, color: tokens.accentGold, size: 22),
                ),
                SizedBox(width: tokens.space3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'CHANGE MASTER PIN',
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
                        'Rotates PBKDF2 salt & preserves your 12-word phrase',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.mukta(color: tokens.textSecondary, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                      size: 19, color: tokens.textSecondary),
                  tooltip: _obscure ? 'Show digits' : 'Hide digits',
                  onPressed: () => setState(() => _obscure = !_obscure),
                ),
              ],
            ),
            SizedBox(height: tokens.space4),

            TextField(
              key: const ValueKey('change_pin_current_field'),
              controller: _currentCtrl,
              obscureText: _obscure,
              keyboardType: TextInputType.number,
              maxLength: 6,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'Current 6-Digit PIN',
                counterText: '',
                prefixIcon: Icon(Icons.lock_outline, size: 20),
              ),
            ),
            SizedBox(height: tokens.space3),

            TextField(
              key: const ValueKey('change_pin_new_field'),
              controller: _newCtrl,
              obscureText: _obscure,
              keyboardType: TextInputType.number,
              maxLength: 6,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'New 6-Digit PIN',
                counterText: '',
                prefixIcon: Icon(Icons.key_outlined, size: 20),
              ),
            ),
            SizedBox(height: tokens.space3),

            TextField(
              key: const ValueKey('change_pin_confirm_field'),
              controller: _confirmCtrl,
              obscureText: _obscure,
              keyboardType: TextInputType.number,
              maxLength: 6,
              inputFormatters: [FilteringTextInputFormatter.digitsOnly],
              decoration: const InputDecoration(
                labelText: 'Confirm New 6-Digit PIN',
                counterText: '',
                prefixIcon: Icon(Icons.verified_user_outlined, size: 20),
              ),
            ),

            if (_errorMessage != null) ...[
              SizedBox(height: tokens.space3),
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(tokens.space3),
                decoration: BoxDecoration(
                  color: tokens.statusExpense.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(tokens.radiusSm),
                ),
                child: Text(
                  _errorMessage!,
                  style: GoogleFonts.mukta(
                    color: tokens.statusExpense,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],

            SizedBox(height: tokens.space4),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _isSaving ? null : () => Navigator.pop(context, false),
                    child: const Text('Cancel'),
                  ),
                ),
                SizedBox(width: tokens.space3),
                Expanded(
                  child: FilledButton(
                    key: const ValueKey('change_pin_submit_btn'),
                    onPressed: _isSaving ? null : _submit,
                    style: FilledButton.styleFrom(
                      backgroundColor: tokens.accentGold,
                      foregroundColor: tokens.bgPrimary,
                    ),
                    child: _isSaving
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text(
                            'Update PIN',
                            style: GoogleFonts.spaceGrotesk(fontWeight: FontWeight.w800),
                          ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
