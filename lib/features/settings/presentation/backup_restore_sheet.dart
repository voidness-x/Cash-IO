import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/backup/cashio_backup_manager.dart';
import '../../../core/theme/tokens.dart';

/// Passphrase-protected Encrypted Backup & Restore sheet (`.cashio` files + ASCII-armored bundles).
/// Eliminates hardcoded backup passwords and works seamlessly on Android, iOS, Desktop, and Web.
class BackupRestoreSheet extends StatefulWidget {
  final String profileId;

  const BackupRestoreSheet({super.key, required this.profileId});

  @override
  State<BackupRestoreSheet> createState() => _BackupRestoreSheetState();
}

class _BackupRestoreSheetState extends State<BackupRestoreSheet> {
  bool _isRestoreTab = false;
  bool _obscurePasswords = true;
  bool _isBusy = false;

  // Export state
  final _exportPassCtrl = TextEditingController();
  final _exportConfirmCtrl = TextEditingController();
  String? _exportedSummary;

  // Restore state
  final _restorePassCtrl = TextEditingController();
  final _armoredInputCtrl = TextEditingController();
  List<File> _localBackups = const [];
  File? _selectedBackupFile;
  String? _statusMessage;
  bool _statusIsError = false;

  @override
  void initState() {
    super.initState();
    _refreshLocalBackups();
  }

  Future<void> _refreshLocalBackups() async {
    final files = await CashIOBackupManager.instance.listLocalBackups();
    if (mounted) {
      setState(() {
        _localBackups = files;
        if (files.isNotEmpty && _selectedBackupFile == null) {
          _selectedBackupFile = files.first;
        }
      });
    }
  }

  @override
  void dispose() {
    _exportPassCtrl.dispose();
    _exportConfirmCtrl.dispose();
    _restorePassCtrl.dispose();
    _armoredInputCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleExport({required bool copyArmored}) async {
    final pass = _exportPassCtrl.text.trim();
    final confirm = _exportConfirmCtrl.text.trim();
    if (pass.length < 6) {
      setState(() {
        _statusMessage = 'Choose a passphrase with at least 6 characters.';
        _statusIsError = true;
      });
      return;
    }
    if (pass != confirm) {
      setState(() {
        _statusMessage = 'Passphrase and confirmation do not match.';
        _statusIsError = true;
      });
      return;
    }

    setState(() {
      _isBusy = true;
      _statusMessage = null;
    });

    try {
      if (copyArmored || kIsWeb) {
        final armored = await CashIOBackupManager.instance.exportArmoredBackupString(
          profileId: widget.profileId,
          backupPassword: pass,
        );
        await Clipboard.setData(ClipboardData(text: armored));
        if (!mounted) return;
        HapticFeedback.mediumImpact();
        setState(() {
          _isBusy = false;
          _exportedSummary = 'Encrypted CASHIO-E2EE-V2 bundle copied to clipboard (${armored.length} chars).';
          _statusMessage = _exportedSummary;
          _statusIsError = false;
        });
      } else {
        final file = await CashIOBackupManager.instance.exportEncryptedBackup(
          profileId: widget.profileId,
          backupPassword: pass,
        );
        await _refreshLocalBackups();
        if (!mounted) return;
        HapticFeedback.mediumImpact();
        final fileName = file.path.split(RegExp(r'[/\\]')).last;
        setState(() {
          _isBusy = false;
          _exportedSummary = 'Saved encrypted archive: $fileName';
          _statusMessage = _exportedSummary;
          _statusIsError = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isBusy = false;
        _statusMessage = 'Export failed: $e';
        _statusIsError = true;
      });
    }
  }

  Future<void> _handleRestore() async {
    final pass = _restorePassCtrl.text.trim();
    final pastedArmored = _armoredInputCtrl.text.trim();

    if (pass.isEmpty) {
      setState(() {
        _statusMessage = 'Enter the backup decryption passphrase.';
        _statusIsError = true;
      });
      return;
    }

    if (pastedArmored.isEmpty && _selectedBackupFile == null) {
      setState(() {
        _statusMessage = 'Select a saved .cashio file or paste a CASHIO-E2EE-V2 backup bundle.';
        _statusIsError = true;
      });
      return;
    }

    setState(() {
      _isBusy = true;
      _statusMessage = null;
    });

    ({bool success, String message, String? profileId}) result;
    if (pastedArmored.isNotEmpty) {
      result = await CashIOBackupManager.instance.importArmoredBackupString(
        armoredBundle: pastedArmored,
        backupPassword: pass,
      );
    } else {
      final bytes = await _selectedBackupFile!.readAsBytes();
      result = await CashIOBackupManager.instance.importEncryptedBackupBytes(
        encryptedBytes: bytes,
        backupPassword: pass,
      );
    }

    if (!mounted) return;
    setState(() {
      _isBusy = false;
      _statusMessage = result.message;
      _statusIsError = !result.success;
    });

    if (result.success) {
      HapticFeedback.mediumImpact();
      Navigator.pop(context, true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(result.message, style: const TextStyle(fontWeight: FontWeight.w700)),
          backgroundColor: context.tokens.statusIncome,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      HapticFeedback.heavyImpact();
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
                  child: Icon(Icons.shield_outlined, color: tokens.accentGold, size: 22),
                ),
                SizedBox(width: tokens.space3),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'ENCRYPTED BACKUP & RESTORE',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: tokens.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.7,
                        ),
                      ),
                      Text(
                        'Passphrase-protected .cashio v2 vault archive',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: tokens.textSecondary, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(_obscurePasswords ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                      size: 19, color: tokens.textSecondary),
                  tooltip: _obscurePasswords ? 'Show passphrases' : 'Hide passphrases',
                  onPressed: () => setState(() => _obscurePasswords = !_obscurePasswords),
                ),
                IconButton(
                  icon: Icon(Icons.close, size: 20, color: tokens.textSecondary),
                  tooltip: 'Close',
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            SizedBox(height: tokens.space4),

            // Mode Switcher
            Row(
              children: [
                Expanded(
                  child: _tabButton(
                    key: const ValueKey('backup_tab_export'),
                    label: 'Create Backup',
                    icon: Icons.upload_file_outlined,
                    selected: !_isRestoreTab,
                    tokens: tokens,
                    onTap: () => setState(() {
                      _isRestoreTab = false;
                      _statusMessage = null;
                    }),
                  ),
                ),
                SizedBox(width: tokens.space2),
                Expanded(
                  child: _tabButton(
                    key: const ValueKey('backup_tab_restore'),
                    label: 'Restore Backup',
                    icon: Icons.restore_outlined,
                    selected: _isRestoreTab,
                    tokens: tokens,
                    onTap: () {
                      setState(() {
                        _isRestoreTab = true;
                        _statusMessage = null;
                      });
                      _refreshLocalBackups();
                    },
                  ),
                ),
              ],
            ),
            SizedBox(height: tokens.space4),

            if (!_isRestoreTab) ...[
              TextField(
                key: const ValueKey('export_passphrase_field'),
                controller: _exportPassCtrl,
                obscureText: _obscurePasswords,
                decoration: const InputDecoration(
                  labelText: 'Backup Passphrase (min 6 chars)',
                  prefixIcon: Icon(Icons.lock_outline, size: 20),
                ),
              ),
              SizedBox(height: tokens.space3),
              TextField(
                key: const ValueKey('export_confirm_field'),
                controller: _exportConfirmCtrl,
                obscureText: _obscurePasswords,
                decoration: const InputDecoration(
                  labelText: 'Confirm Passphrase',
                  prefixIcon: Icon(Icons.verified_user_outlined, size: 20),
                ),
              ),
              SizedBox(height: tokens.space4),
              Row(
                children: [
                  if (!kIsWeb) ...[
                    Expanded(
                      child: FilledButton.icon(
                        onPressed: _isBusy ? null : () => _handleExport(copyArmored: false),
                        icon: const Icon(Icons.save_alt, size: 17),
                        label: const Text('Save .cashio', maxLines: 1, overflow: TextOverflow.ellipsis),
                        style: FilledButton.styleFrom(
                          backgroundColor: tokens.accentGold,
                          foregroundColor: tokens.bgPrimary,
                        ),
                      ),
                    ),
                    SizedBox(width: tokens.space2),
                  ],
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _isBusy ? null : () => _handleExport(copyArmored: true),
                      icon: const Icon(Icons.copy_rounded, size: 16),
                      label: const Text('Copy Bundle', maxLines: 1, overflow: TextOverflow.ellipsis),
                    ),
                  ),
                ],
              ),
            ] else ...[
              if (_localBackups.isNotEmpty) ...[
                Text(
                  'SAVED LOCAL .CASHIO ARCHIVES',
                  style: TextStyle(
                    color: tokens.textTertiary,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 6),
                DropdownButtonFormField<File>(
                  initialValue: _selectedBackupFile,
                  isExpanded: true,
                  dropdownColor: tokens.bgSurfaceElevated,
                  decoration: const InputDecoration(isDense: true),
                  items: _localBackups.map((f) {
                    final name = f.path.split(RegExp(r'[/\\]')).last;
                    return DropdownMenuItem(
                      value: f,
                      child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
                    );
                  }).toList(),
                  onChanged: (f) => setState(() => _selectedBackupFile = f),
                ),
                SizedBox(height: tokens.space3),
              ],

              TextField(
                controller: _armoredInputCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Or Paste Encrypted Bundle (CASHIO-E2EE-V2:...)',
                  hintText: 'CASHIO-E2EE-V2:...',
                ),
              ),
              SizedBox(height: tokens.space3),

              TextField(
                key: const ValueKey('restore_passphrase_field'),
                controller: _restorePassCtrl,
                obscureText: _obscurePasswords,
                decoration: const InputDecoration(
                  labelText: 'Decryption Passphrase',
                  prefixIcon: Icon(Icons.key_outlined, size: 20),
                ),
              ),
              SizedBox(height: tokens.space4),

              SizedBox(
                width: double.infinity,
                height: 46,
                child: FilledButton.icon(
                  onPressed: _isBusy ? null : _handleRestore,
                  icon: const Icon(Icons.restore_rounded, size: 18),
                  label: Text(
                    _isBusy ? 'Decrypting & Restoring...' : 'Decrypt & Restore Vault',
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  style: FilledButton.styleFrom(
                    backgroundColor: tokens.statusIncome,
                    foregroundColor: tokens.bgPrimary,
                  ),
                ),
              ),
            ],

            if (_statusMessage != null) ...[
              SizedBox(height: tokens.space3),
              Container(
                width: double.infinity,
                padding: EdgeInsets.all(tokens.space3),
                decoration: BoxDecoration(
                  color: (_statusIsError ? tokens.statusExpense : tokens.statusIncome)
                      .withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(tokens.radiusSm),
                ),
                child: Text(
                  _statusMessage!,
                  style: TextStyle(
                    color: _statusIsError ? tokens.statusExpense : tokens.statusIncome,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _tabButton({
    required Key key,
    required String label,
    required IconData icon,
    required bool selected,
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
          color: selected ? tokens.accentGold.withValues(alpha: 0.18) : tokens.bgSurfaceElevated,
          borderRadius: BorderRadius.circular(tokens.radiusSm),
          border: Border.all(
            color: selected ? tokens.accentGold : tokens.borderHairline,
            width: selected ? 1.4 : 1.0,
          ),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 15, color: selected ? tokens.accentGold : tokens.textSecondary),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: selected ? tokens.accentGold : tokens.textSecondary,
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
