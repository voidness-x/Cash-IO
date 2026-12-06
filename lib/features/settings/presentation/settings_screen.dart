import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../core/theme/tokens.dart';
import '../../../core/theme/theme_controller.dart';
import '../../../core/theme/frosted_scaffold.dart';
import '../../../core/storage/vault_repository.dart';
import '../../../core/sync/google_drive_service.dart';
import '../../../core/security/clipboard_sanitizer.dart';
import '../../../core/security/hardware_vault_service.dart';
import '../../../core/services/update_receiver_service.dart';
import '../../profile_setup/presentation/quick_financial_setup_sheet.dart';
import '../../subscriptions/presentation/recurring_bills_sheet.dart';
import '../../fx/presentation/fx_converter_sheet.dart';
import '../../vaults/presentation/vault_switcher_sheet.dart';
import 'backup_restore_sheet.dart';
import 'change_pin_dialog.dart';
import 'theme_customizer_sheet.dart';
import 'update_receiver_sheet.dart';

class SettingsScreen extends StatefulWidget {
  final VoidCallback? onSwitchProfile;

  const SettingsScreen({super.key, this.onSwitchProfile});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _biometricsEnabled = true;

  @override
  void initState() {
    super.initState();
    _loadBiometricsPref();
  }

  Future<void> _loadBiometricsPref() async {
    final enabled = await HardwareVaultService.instance.getBiometricsEnabled();
    if (mounted) {
      setState(() => _biometricsEnabled = enabled);
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = VaultRepository.instance;
    final tokens = context.tokens;

    return ListenableBuilder(
      listenable: Listenable.merge([repo, ThemeController.instance]),
      builder: (context, _) {
        final activePreset = ThemeController.instance.activePreset;
        return FrostedScaffold(
          appBar: AppBar(
            title: Text(
              'SETTINGS & SECURITY',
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
              tokens.space4,
              tokens.space4,
              MediaQuery.paddingOf(context).bottom + 112,
            ),
            children: [
              // Active Profile Card (with subtle Hero Glow)
              StaggeredEntrance(
                index: 0,
                child: Container(
                  decoration: tokens.heroGlowDecoration(),
                  padding: EdgeInsets.all(tokens.space4),
                  child: Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: tokens.accentGold.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(tokens.radiusSm),
                          border: Border.all(color: tokens.accentGold.withValues(alpha: 0.4)),
                        ),
                        child: Center(
                          child: Icon(Icons.person_outline, color: tokens.accentChampagne, size: 24),
                        ),
                      ),
                      SizedBox(width: tokens.space4),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              repo.profileName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.mukta(
                                color: tokens.textPrimary,
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              'Base Currency: ${repo.baseCurrency} • Encrypted Vault',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.mukta(color: tokens.textSecondary, fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      OutlinedButton(
                        onPressed: () {
                          showModalBottomSheet(
                            context: context,
                            isScrollControlled: true,
                            backgroundColor: Colors.transparent,
                            builder: (ctx) => VaultSwitcherSheet(
                              onAllVaultsDeleted: widget.onSwitchProfile,
                            ),
                          );
                        },
                        style: OutlinedButton.styleFrom(
                          padding: EdgeInsets.symmetric(horizontal: tokens.space3),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(tokens.radiusPill),
                          ),
                        ),
                        child: Text(
                          'Switch',
                          style: GoogleFonts.mukta(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: tokens.space5),

              // Section 0: Appearance & Theme Studio
              StaggeredEntrance(
                index: 1,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSectionHeader('APPEARANCE & THEME', tokens.textSecondary),
                    Container(
                      decoration: BoxDecoration(
                        color: tokens.bgSurface,
                        borderRadius: BorderRadius.circular(tokens.radiusMd),
                        border: Border.all(color: tokens.borderHairline),
                      ),
                      child: Material(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(tokens.radiusMd),
                        clipBehavior: Clip.antiAlias,
                        child: ListTile(
                          leading: Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: activePreset.accentColor.withValues(alpha: 0.18),
                              shape: BoxShape.circle,
                              border: Border.all(color: activePreset.accentColor, width: 1.5),
                            ),
                            child: Icon(Icons.palette_rounded, color: activePreset.accentColor, size: 18),
                          ),
                          title: Text(
                            'Theme & Colors',
                            style: GoogleFonts.mukta(
                              color: tokens.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          subtitle: Text(
                            '${activePreset.name} • Tap to pick presets or custom colors',
                            style: GoogleFonts.mukta(color: tokens.textSecondary, fontSize: 12),
                          ),
                          trailing: Icon(Icons.chevron_right, color: tokens.textTertiary),
                          onTap: () {
                            showModalBottomSheet(
                              context: context,
                              isScrollControlled: true,
                              backgroundColor: Colors.transparent,
                              builder: (ctx) => const ThemeCustomizerSheet(),
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: tokens.space5),

              // Section 1: Google Drive Sync & CRDTs
              StaggeredEntrance(
                index: 1,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSectionHeader('CLOUD BACKUP & CRDT SYNC', tokens.textSecondary),
                    ListenableBuilder(
                      listenable: GoogleDriveService.instance,
                      builder: (context, _) {
                        final drive = GoogleDriveService.instance;
                        final isSyncing = drive.status == SyncStatus.syncing;

                        return Container(
                          decoration: BoxDecoration(
                            color: tokens.bgSurface,
                            borderRadius: BorderRadius.circular(tokens.radiusMd),
                            border: Border.all(color: tokens.borderHairline),
                          ),
                          child: Material(
                            color: Colors.transparent,
                            borderRadius: BorderRadius.circular(tokens.radiusMd),
                            clipBehavior: Clip.antiAlias,
                            child: Column(
                              children: [
                              ListTile(
                                leading: Icon(
                                  drive.isCloudConfigured && drive.isConnected
                                      ? Icons.cloud_done
                                      : Icons.cloud_queue,
                                  color: drive.isCloudConfigured && drive.isConnected
                                      ? tokens.statusIncome
                                      : tokens.accentGold,
                                ),
                                title: Text(
                                  'Google Drive E2EE Sync',
                                  style: GoogleFonts.mukta(
                                    color: tokens.textPrimary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Text(
                                  drive.statusSummary,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: GoogleFonts.mukta(
                                    color: isSyncing ? tokens.accentChampagne : tokens.textSecondary,
                                    fontSize: 12,
                                  ),
                                ),
                                trailing: FilledButton.tonal(
                                  style: FilledButton.styleFrom(
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(tokens.radiusPill),
                                    ),
                                  ),
                                  onPressed: isSyncing
                                      ? null
                                      : () async {
                                          if (!drive.isCloudConfigured) {
                                            await _showDriveOAuthDialog(context, tokens);
                                          } else if (!drive.isConnected) {
                                            await drive.connectGoogleDrive();
                                          } else {
                                            await drive.syncNow();
                                          }
                                        },
                                  child: Text(
                                    isSyncing
                                        ? 'Syncing...'
                                        : (!drive.isCloudConfigured
                                            ? 'Setup'
                                            : (drive.isConnected ? 'Sync Now' : 'Connect')),
                                    style: GoogleFonts.mukta(fontWeight: FontWeight.w700),
                                  ),
                                ),
                              ),
                              Divider(height: 1, color: tokens.borderSubtle),
                              ListTile(
                                leading: Icon(Icons.hub_outlined, color: tokens.statusIncome),
                                title: Text(
                                  'CRDT Sync & Mutation Inspector',
                                  style: GoogleFonts.mukta(
                                    color: tokens.textPrimary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Text(
                                  'Inspect Lamport logical clocks & mutation events',
                                  style: GoogleFonts.mukta(color: tokens.textSecondary, fontSize: 12),
                                ),
                                trailing: Icon(Icons.chevron_right, color: tokens.textTertiary),
                                onTap: () => _showCrdtInspectorSheet(context),
                              ),
                            ],
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),
              SizedBox(height: tokens.space5),

              // Section 2: Vault Security
              StaggeredEntrance(
                index: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSectionHeader('VAULT SECURITY & RECOVERY', tokens.textSecondary),
                    Container(
                      decoration: BoxDecoration(
                        color: tokens.bgSurface,
                        borderRadius: BorderRadius.circular(tokens.radiusMd),
                        border: Border.all(color: tokens.borderHairline),
                      ),
                      child: Material(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(tokens.radiusMd),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          children: [
                          SwitchListTile(
                            secondary: Icon(Icons.fingerprint_rounded, color: tokens.accentGold),
                            title: Text(
                              'Fingerprint & Biometric Sign-In',
                              style: GoogleFonts.mukta(
                                color: tokens.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              'Prompt fingerprint sensor automatically on lock screen',
                              style: GoogleFonts.mukta(color: tokens.textSecondary, fontSize: 12),
                            ),
                            value: _biometricsEnabled,
                            activeTrackColor: tokens.accentGold,
                            onChanged: (val) async {
                              setState(() {
                                _biometricsEnabled = val;
                              });
                              await HardwareVaultService.instance.setBiometricsEnabled(val);
                            },
                          ),
                          Divider(height: 1, color: tokens.borderSubtle),
                          ListTile(
                            leading: Icon(Icons.account_balance_wallet_outlined, color: tokens.statusIncome),
                            title: Text(
                              'Quick Setup: Starting Cash & Budgets',
                              style: GoogleFonts.mukta(
                                color: tokens.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              'Set opening cash, bank balance, and starter envelopes',
                              style: GoogleFonts.mukta(color: tokens.textSecondary, fontSize: 12),
                            ),
                            trailing: Icon(Icons.chevron_right, color: tokens.textTertiary),
                            onTap: () {
                              showModalBottomSheet(
                                context: context,
                                isScrollControlled: true,
                                backgroundColor: Colors.transparent,
                                builder: (ctx) => const QuickFinancialSetupSheet(),
                              );
                            },
                          ),
                          Divider(height: 1, color: tokens.borderSubtle),
                          ListTile(
                            key: const ValueKey('settings_change_pin_tile'),
                            leading: Icon(Icons.pin_outlined, color: tokens.accentGold),
                            title: Text(
                              'Change 6-Digit Master PIN',
                              style: GoogleFonts.mukta(
                                color: tokens.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              'Verify current PIN & rotate hardware enclave salt',
                              style: GoogleFonts.mukta(color: tokens.textSecondary, fontSize: 12),
                            ),
                            trailing: Icon(Icons.chevron_right, color: tokens.textTertiary),
                            onTap: () {
                              showModalBottomSheet(
                                context: context,
                                isScrollControlled: true,
                                backgroundColor: tokens.bgPrimary,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.vertical(top: Radius.circular(tokens.radiusLg)),
                                ),
                                builder: (ctx) => ChangePinDialog(profileId: repo.profileId),
                              );
                            },
                          ),
                          Divider(height: 1, color: tokens.borderSubtle),
                          ListTile(
                            leading: Icon(Icons.vpn_key_outlined, color: tokens.statusIncome),
                            title: Text(
                              'View 12-Word Recovery Phrase',
                              style: GoogleFonts.mukta(
                                color: tokens.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              'Requires Master PIN verification',
                              style: GoogleFonts.mukta(color: tokens.textSecondary, fontSize: 12),
                            ),
                            trailing: Icon(Icons.chevron_right, color: tokens.textTertiary),
                            onTap: () => _showRecoveryPhraseSheet(context),
                          ),
                        ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: tokens.space5),

              // Section 3: Data Export & Portability
              StaggeredEntrance(
                index: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSectionHeader('DATA PORTABILITY', tokens.textSecondary),
                    Container(
                      decoration: BoxDecoration(
                        color: tokens.bgSurface,
                        borderRadius: BorderRadius.circular(tokens.radiusMd),
                        border: Border.all(color: tokens.borderHairline),
                      ),
                      child: Material(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(tokens.radiusMd),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          children: [
                          ListTile(
                            leading: Icon(Icons.file_download_outlined, color: tokens.accentGold),
                            title: Text(
                              'Export Ledger (CSV)',
                              style: GoogleFonts.mukta(
                                color: tokens.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              'Standard format for tax preparation & audit',
                              style: GoogleFonts.mukta(color: tokens.textSecondary, fontSize: 12),
                            ),
                            trailing: Icon(Icons.chevron_right, color: tokens.textTertiary),
                            onTap: () {
                              final csv = repo.exportTransactionsToCsv();
                              Clipboard.setData(ClipboardData(text: csv));
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Ledger CSV generated & copied to clipboard!',
                                    style: GoogleFonts.mukta(fontWeight: FontWeight.w600),
                                  ),
                                  backgroundColor: tokens.statusIncome,
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            },
                          ),
                          Divider(height: 1, color: tokens.borderSubtle),
                          ListTile(
                            key: const ValueKey('settings_backup_restore_tile'),
                            leading: Icon(Icons.shield_outlined, color: tokens.accentChampagne),
                            title: Text(
                              'Encrypted Backup & Restore (.cashio)',
                              style: GoogleFonts.mukta(
                                color: tokens.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              'Passphrase-protected export & instant vault restore',
                              style: GoogleFonts.mukta(color: tokens.textSecondary, fontSize: 12),
                            ),
                            trailing: Icon(Icons.chevron_right, color: tokens.textTertiary),
                            onTap: () {
                              showModalBottomSheet(
                                context: context,
                                isScrollControlled: true,
                                backgroundColor: tokens.bgPrimary,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.vertical(top: Radius.circular(tokens.radiusLg)),
                                ),
                                builder: (ctx) => BackupRestoreSheet(profileId: repo.profileId),
                              );
                            },
                          ),
                          Divider(height: 1, color: tokens.borderSubtle),
                          ListTile(
                            leading: Icon(Icons.system_update_alt_rounded, color: tokens.accent),
                            title: Text(
                              'Automated Updates & Rollback',
                              style: GoogleFonts.mukta(
                                color: tokens.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              'Store-independent OTA receiver with emergency rollback',
                              style: GoogleFonts.mukta(color: tokens.textSecondary, fontSize: 12),
                            ),
                            trailing: Icon(Icons.chevron_right, color: tokens.textTertiary),
                            onTap: () {
                              showModalBottomSheet(
                                context: context,
                                isScrollControlled: true,
                                backgroundColor: Colors.transparent,
                                builder: (ctx) => const UpdateReceiverSheet(),
                              );
                            },
                          ),
                          Divider(height: 1, color: tokens.borderSubtle),
                          ListTile(
                            leading: Icon(Icons.repeat_rounded, color: tokens.statusIncome),
                            title: Text(
                              'Recurring Income & Bills',
                              style: GoogleFonts.mukta(
                                color: tokens.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              'Manage salaries, bills & auto-post schedules (${repo.recurringTransactions.length} active)',
                              style: GoogleFonts.mukta(color: tokens.textSecondary, fontSize: 12),
                            ),
                            trailing: Icon(Icons.chevron_right, color: tokens.textTertiary),
                            onTap: () {
                              showModalBottomSheet(
                                context: context,
                                isScrollControlled: true,
                                backgroundColor: tokens.bgPrimary,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.vertical(top: Radius.circular(tokens.radiusLg)),
                                ),
                                builder: (ctx) => RecurringBillsSheet(baseCurrency: repo.baseCurrency),
                              );
                            },
                          ),
                          Divider(height: 1, color: tokens.borderSubtle),
                          ListTile(
                            leading: Icon(Icons.currency_exchange, color: tokens.statusIncome),
                            title: Text(
                              'Multi-Currency FX Matrix',
                              style: GoogleFonts.mukta(
                                color: tokens.textPrimary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            subtitle: Text(
                              'Offline currency rates & secondary display valuation',
                              style: GoogleFonts.mukta(color: tokens.textSecondary, fontSize: 12),
                            ),
                            trailing: Icon(Icons.chevron_right, color: tokens.textTertiary),
                            onTap: () {
                              showModalBottomSheet(
                                context: context,
                                isScrollControlled: true,
                                backgroundColor: tokens.bgPrimary,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.vertical(top: Radius.circular(tokens.radiusLg)),
                                ),
                                builder: (ctx) => FxConverterSheet(baseCurrency: repo.baseCurrency),
                              );
                            },
                          ),
                        ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: tokens.space5),

              // Section 4: Danger Zone (Delete Account / Vault)
              StaggeredEntrance(
                index: 4,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSectionHeader('DANGER ZONE', tokens.statusExpense),
                    Container(
                      decoration: BoxDecoration(
                        color: tokens.bgSurface,
                        borderRadius: BorderRadius.circular(tokens.radiusMd),
                        border: Border.all(color: tokens.statusExpense.withValues(alpha: 0.35)),
                      ),
                      child: Material(
                        color: Colors.transparent,
                        borderRadius: BorderRadius.circular(tokens.radiusMd),
                        clipBehavior: Clip.antiAlias,
                        child: ListTile(
                          key: const ValueKey('settings_delete_vault_tile'),
                          leading: Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: tokens.statusExpense.withValues(alpha: 0.14),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(Icons.delete_forever_rounded, color: tokens.statusExpense, size: 19),
                          ),
                          title: Text(
                            'Delete Vault / Account',
                            style: GoogleFonts.mukta(
                              color: tokens.statusExpense,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          subtitle: Text(
                            'Permanently erase "${repo.profileName}", ledger & encryption keys',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: GoogleFonts.mukta(color: tokens.textSecondary, fontSize: 12),
                          ),
                          trailing: Icon(Icons.chevron_right, color: tokens.statusExpense),
                          onTap: () async {
                            final result = await VaultSwitcherSheet.showDeleteVaultDialog(
                              context,
                              profileId: repo.profileId,
                              profileName: repo.profileName,
                              onAllVaultsDeleted: widget.onSwitchProfile,
                            );
                            if (result != null && result.success && result.hasRemainingVaults && context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    result.message,
                                    style: GoogleFonts.mukta(fontWeight: FontWeight.bold),
                                  ),
                                  backgroundColor: tokens.statusExpense,
                                ),
                              );
                            }
                          },
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(height: tokens.space6),

              // App Info & Compliance Footer
              StaggeredEntrance(
                index: 4,
                child: Center(
                  child: Column(
                    children: [
                      Text(
                        'Cash-IO v${UpdateReceiverService.instance.currentVersion} (Air-Gapped Edition)',
                        style: GoogleFonts.spaceGrotesk(
                          color: tokens.textTertiary,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Zero Telemetry • Zero Trackers • E2EE AES-256-GCM',
                        style: GoogleFonts.mukta(color: tokens.textTertiary, fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(height: tokens.space8),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSectionHeader(String title, Color color) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title,
        style: GoogleFonts.spaceGrotesk(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.0,
        ),
      ),
    );
  }

  void _showCrdtInspectorSheet(BuildContext context) {
    final repo = VaultRepository.instance;
    final tokens = context.tokens;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: tokens.bgSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(tokens.radiusLg)),
      ),
      builder: (ctx) {
        return DraggableScrollableSheet(
          initialChildSize: 0.75,
          maxChildSize: 0.95,
          minChildSize: 0.5,
          expand: false,
          builder: (context, scrollController) {
            return Padding(
              padding: EdgeInsets.all(tokens.space5),
              child: ListView(
                controller: scrollController,
                children: [
                  Row(
                    children: [
                      Icon(Icons.hub_outlined, color: tokens.statusIncome, size: 22),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'CRDT SYNC INSPECTOR',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.spaceGrotesk(
                            color: tokens.textPrimary,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.0,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: tokens.statusIncome.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(tokens.radiusPill),
                          border: Border.all(color: tokens.statusIncome.withValues(alpha: 0.3)),
                        ),
                        child: Text(
                          'Lamport Ordering',
                          style: GoogleFonts.mukta(color: tokens.statusIncome, fontSize: 10, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: tokens.space2),
                  Text(
                    'Immutable append-only CRDT mutation event log with deterministic conflict resolution.',
                    style: GoogleFonts.mukta(fontSize: 12, color: tokens.textSecondary),
                  ),
                  SizedBox(height: tokens.space4),

                  // Event Log Future
                  FutureBuilder<List<Map<String, dynamic>>>(
                    future: repo.getCrdtEvents(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return const Center(
                          child: Padding(
                            padding: EdgeInsets.all(32.0),
                            child: CircularProgressIndicator(),
                          ),
                        );
                      }

                      final events = snapshot.data ?? [];
                      if (events.isEmpty) {
                        return Container(
                          padding: EdgeInsets.all(tokens.space6),
                          decoration: BoxDecoration(
                            color: tokens.bgSurfaceElevated,
                            borderRadius: BorderRadius.circular(tokens.radiusMd),
                            border: Border.all(color: tokens.borderHairline),
                          ),
                          child: Center(
                            child: Column(
                              children: [
                                Icon(Icons.check_circle_outline, color: tokens.statusIncome, size: 36),
                                const SizedBox(height: 8),
                                Text(
                                  'Clean Event Log',
                                  style: GoogleFonts.spaceGrotesk(
                                    color: tokens.textPrimary,
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'New transactions and account actions will record with deterministic Lamport timestamps.',
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.mukta(color: tokens.textSecondary, fontSize: 12),
                                ),
                              ],
                            ),
                          ),
                        );
                      }

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'RECENT MUTATION EVENTS (${events.length})',
                            style: GoogleFonts.spaceGrotesk(
                              color: tokens.textTertiary,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                            ),
                          ),
                          SizedBox(height: tokens.space2),
                          ...events.map((ev) {
                            final clock = ev['lamport_clock'] ?? 0;
                            final entityType = (ev['entity_type'] ?? 'unknown').toString().toUpperCase();
                            final action = (ev['action'] ?? 'mutation').toString().toUpperCase();
                            final timeMs = ev['timestamp_ms'] as int? ?? 0;
                            final date = DateTime.fromMillisecondsSinceEpoch(timeMs);
                            final deviceId = (ev['device_id'] ?? 'local').toString();

                            return Container(
                              margin: EdgeInsets.only(bottom: tokens.space2),
                              padding: EdgeInsets.symmetric(horizontal: tokens.space4, vertical: tokens.space3),
                              decoration: BoxDecoration(
                                color: tokens.bgSurfaceElevated,
                                borderRadius: BorderRadius.circular(tokens.radiusSm),
                                border: Border.all(color: tokens.borderHairline),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: tokens.statusIncome.withValues(alpha: 0.15),
                                      borderRadius: BorderRadius.circular(tokens.radiusXs),
                                      border: Border.all(color: tokens.statusIncome.withValues(alpha: 0.4)),
                                    ),
                                    child: Text(
                                      'L#$clock',
                                      style: GoogleFonts.jetBrainsMono(
                                        color: tokens.statusIncome,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                  SizedBox(width: tokens.space3),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            Text(
                                              '$action $entityType',
                                              style: GoogleFonts.spaceGrotesk(
                                                color: tokens.textPrimary,
                                                fontWeight: FontWeight.w700,
                                                fontSize: 12,
                                              ),
                                            ),
                                          ],
                                        ),
                                        Text(
                                          'Device: ${deviceId.length > 12 ? deviceId.substring(0, 12) : deviceId} • ${date.hour}:${date.minute.toString().padLeft(2, '0')}:${date.second.toString().padLeft(2, '0')}',
                                          style: GoogleFonts.mukta(color: tokens.textTertiary, fontSize: 11),
                                        ),
                                      ],
                                    ),
                                  ),
                                  Icon(Icons.lock_outline, size: 14, color: tokens.textTertiary),
                                ],
                              ),
                            );
                          }),
                        ],
                      );
                    },
                  ),

                  // Merge Audit History
                  if (repo.mergeLogs.isNotEmpty) ...[
                    SizedBox(height: tokens.space4),
                    Text(
                      'MERGE CONFLICT AUDIT RESOLUTIONS (${repo.mergeLogs.length})',
                      style: GoogleFonts.spaceGrotesk(
                        color: tokens.textTertiary,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                      ),
                    ),
                    SizedBox(height: tokens.space2),
                    ...repo.mergeLogs.map((log) {
                      return ListTile(
                        dense: true,
                        leading: Icon(Icons.check_circle_outline, color: tokens.statusIncome),
                        title: Text(
                          log.entityName,
                          style: GoogleFonts.mukta(fontWeight: FontWeight.w700, color: tokens.textPrimary),
                        ),
                        subtitle: Text(
                          '${log.conflictType} • ${log.resolution}',
                          style: GoogleFonts.mukta(color: tokens.textSecondary),
                        ),
                        trailing: Text(
                          '${log.timestamp.hour}:${log.timestamp.minute.toString().padLeft(2, '0')}',
                          style: GoogleFonts.jetBrainsMono(fontSize: 11, color: tokens.textTertiary),
                        ),
                      );
                    }),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showRecoveryPhraseSheet(BuildContext context) {
    final tokens = context.tokens;

    showModalBottomSheet(
      context: context,
      backgroundColor: tokens.bgSurface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(tokens.radiusLg)),
      ),
      builder: (ctx) {
        return FutureBuilder<String>(
          future: VaultRepository.instance.getRecoveryMnemonic(),
          builder: (context, snapshot) {
            final phrase = snapshot.data ?? '';
            final words = phrase.split(' ').where((w) => w.isNotEmpty).toList();

            return Padding(
              padding: EdgeInsets.all(tokens.space5),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '12-WORD BIP-39 RECOVERY SEED',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.spaceGrotesk(
                            color: tokens.textPrimary,
                            fontSize: 15,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                        decoration: BoxDecoration(
                          color: tokens.accentGold.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(tokens.radiusPill),
                          border: Border.all(color: tokens.accentGold.withValues(alpha: 0.3)),
                        ),
                        child: Text(
                          '2048 Dictionary',
                          style: GoogleFonts.mukta(color: tokens.accentChampagne, fontSize: 10, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: tokens.space2),
                  Text(
                    'Cryptographically generated with 128-bit entropy (3.4 × 10³⁸ combinations). Store privately offline.',
                    style: GoogleFonts.mukta(fontSize: 12, color: tokens.textSecondary),
                  ),
                  SizedBox(height: tokens.space4),
                  if (snapshot.connectionState == ConnectionState.waiting)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24.0),
                        child: CircularProgressIndicator(),
                      ),
                    )
                  else ...[
                    Container(
                      width: double.infinity,
                      padding: EdgeInsets.all(tokens.space4),
                      decoration: BoxDecoration(
                        color: tokens.bgSurfaceElevated,
                        borderRadius: BorderRadius.circular(tokens.radiusMd),
                        border: Border.all(color: tokens.borderHairline),
                      ),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: words.asMap().entries.map((entry) {
                          final idx = entry.key + 1;
                          final word = entry.value;
                          return Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color: tokens.bgSurface,
                              borderRadius: BorderRadius.circular(tokens.radiusSm),
                              border: Border.all(color: tokens.borderHairline),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  '$idx. ',
                                  style: GoogleFonts.jetBrainsMono(
                                    color: tokens.accentGold,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  word,
                                  style: GoogleFonts.jetBrainsMono(
                                    color: tokens.textPrimary,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    SizedBox(height: tokens.space4),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () {
                              ClipboardSanitizer.copySensitive(
                                text: phrase,
                                timeout: const Duration(seconds: 30),
                              );
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    '12-word recovery phrase copied! (Auto-clears in 30s for security)',
                                    style: GoogleFonts.mukta(fontWeight: FontWeight.w600),
                                  ),
                                  backgroundColor: tokens.statusIncome,
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            },
                            icon: const Icon(Icons.copy, size: 16),
                            label: const Text('Copy Words'),
                          ),
                        ),
                        SizedBox(width: tokens.space3),
                        Expanded(
                          child: FilledButton(
                            onPressed: () => Navigator.pop(ctx),
                            child: const Text('Done'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _showDriveOAuthDialog(BuildContext context, CashIOThemeExtension tokens) async {
    final tokenCtrl = TextEditingController();
    final drive = GoogleDriveService.instance;

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: tokens.bgSurface,
        title: Text(
          'Google Drive E2EE Sync Setup',
          style: GoogleFonts.spaceGrotesk(
            color: tokens.textPrimary,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Cash-IO is air-gapped by default and ships without third-party cloud tracking keys. To sync directly to your private Google Drive appDataFolder, paste a Google OAuth 2.0 bearer token scoped to drive.appdata—or use Encrypted Backup & Restore (.cashio) for offline cross-device transfer.',
                style: GoogleFonts.mukta(color: tokens.textSecondary, fontSize: 12.5, height: 1.35),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: tokenCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'OAuth 2.0 Access Token (Optional)',
                  hintText: 'ya29....',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              await drive.syncNow();
            },
            child: const Text('Stage Locally'),
          ),
          FilledButton(
            onPressed: () async {
              final token = tokenCtrl.text.trim();
              if (token.isNotEmpty) {
                drive.configureOAuthAccessToken(token);
                Navigator.pop(ctx);
                await drive.syncNow();
              } else {
                Navigator.pop(ctx);
              }
            },
            style: FilledButton.styleFrom(
              backgroundColor: tokens.accentGold,
              foregroundColor: tokens.bgPrimary,
            ),
            child: const Text('Connect & Sync'),
          ),
        ],
      ),
    );
    tokenCtrl.dispose();
  }
}
