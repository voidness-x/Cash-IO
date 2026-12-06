import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:cash_io/core/backup/cashio_backup_manager.dart';
import 'package:cash_io/core/models/finance_models.dart';
import 'package:cash_io/core/storage/database_helper.dart';
import 'package:cash_io/core/storage/vault_repository.dart';
import 'package:cash_io/core/sync/google_drive_service.dart';
import 'package:cash_io/core/theme/tokens.dart';
import 'package:cash_io/features/settings/presentation/backup_restore_sheet.dart';

Widget _wrapMobile(Widget child) {
  return MaterialApp(
    theme: ThemeData.dark().copyWith(
      extensions: [CashIOThemeExtension.dark],
    ),
    home: MediaQuery(
      data: const MediaQueryData(
        size: Size(360, 640),
        textScaler: TextScaler.linear(1.2),
      ),
      child: Scaffold(body: child),
    ),
  );
}

class _FakeCloudTransport implements CloudSyncTransport {
  final Map<String, Uint8List> remoteStore = {};

  @override
  bool get isRemoteConfigured => true;

  @override
  String get providerLabel => 'Google Drive appDataFolder (Test)';

  @override
  Future<Uint8List?> downloadVaultBlob(String filename) async => remoteStore[filename];

  @override
  Future<void> uploadVaultBlob(String filename, Uint8List encryptedBytes) async {
    remoteStore[filename] = encryptedBytes;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory tempDir;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    tempDir = Directory.systemTemp.createTempSync('cashio_v40_p5_');
    const pathChannel = MethodChannel('plugins.flutter.io/path_provider');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathChannel, (MethodCall methodCall) async {
      if (methodCall.method == 'getApplicationDocumentsDirectory') {
        return tempDir.path;
      }
      throw MissingPluginException();
    });
  });

  tearDownAll(() async {
    try {
      final db = await DatabaseHelper.instance.database;
      await db.close();
    } catch (_) {}
    if (tempDir.existsSync()) {
      try {
        tempDir.deleteSync(recursive: true);
      } catch (_) {}
    }
  });

  group('Phase 5 TDD: Passphrase-Protected Backup/Restore & Honest E2EE Cloud Sync', () {
    test('exportEncryptedBackupBytes & importEncryptedBackupBytes round-trip full vault (accounts, txs, budgets, goals, recurring)',
        () async {
      final repo = VaultRepository.instance;
      await repo.initializeProfile(
        name: 'Backup Source Vault',
        currency: 'IQD',
        onlineFx: false,
      );
      final profileId = repo.profileId;

      final cash = repo.accounts.firstWhere((a) => a.type == AccountType.asset);
      final exp = repo.accounts.firstWhere((a) => a.type == AccountType.expense);
      final inc = repo.accounts.firstWhere((a) => a.type == AccountType.income);

      await repo.recordTransaction(
        description: 'Backup Test Salary',
        postings: [
          PostingModel(accountId: cash.id, amountCents: 100000000),
          PostingModel(accountId: inc.id, amountCents: -100000000),
        ],
      );
      await repo.recordTransaction(
        description: 'Backup Test Coffee',
        postings: [
          PostingModel(accountId: exp.id, amountCents: 500000),
          PostingModel(accountId: cash.id, amountCents: -500000),
        ],
      );
      await repo.addEnvelope(name: 'Food Budget', targetCents: 30000000, icon: Icons.restaurant_outlined);
      await repo.addSavingsGoal(
        name: 'Studio Monitor',
        targetAmountCents: 80000000,
        targetDate: DateTime(2027, 8, 1),
        initialDepositCents: 10000000,
        note: '4K display',
      );
      await repo.addRecurringTransaction(
        title: 'Monthly Salary',
        amountCents: 100000000,
        sourceAccountId: inc.id,
        destinationAccountId: cash.id,
        interval: RecurringInterval.monthly,
        nextDueDate: DateTime(2027, 2, 1),
        isExpense: false,
        autoPost: true,
      );

      // Export encrypted bytes with strong user passphrase
      const passphrase = 'MyStrongVaultPassphrase!2026';
      final encryptedBytes = await CashIOBackupManager.instance.exportEncryptedBackupBytes(
        profileId: profileId,
        backupPassword: passphrase,
      );
      expect(encryptedBytes.isNotEmpty, isTrue);

      // Wrong passphrase MUST fail without corrupting state
      final wrongPassResult = await CashIOBackupManager.instance.importEncryptedBackupBytes(
        encryptedBytes: encryptedBytes,
        backupPassword: 'WrongPassword123',
      );
      expect(wrongPassResult.success, isFalse);

      // Tampered ciphertext MUST fail HMAC check
      final tampered = Uint8List.fromList(encryptedBytes);
      tampered[tampered.length - 5] ^= 0xAA;
      final tamperedResult = await CashIOBackupManager.instance.importEncryptedBackupBytes(
        encryptedBytes: tampered,
        backupPassword: passphrase,
      );
      expect(tamperedResult.success, isFalse);

      // Wipe profile from SQLite & reset memory, then restore from encrypted backup
      await DatabaseHelper.instance.deleteProfile(profileId);
      await repo.initializeProfile(name: 'Empty Temp', currency: 'USD', onlineFx: false);

      final restored = await CashIOBackupManager.instance.importEncryptedBackupBytes(
        encryptedBytes: encryptedBytes,
        backupPassword: passphrase,
      );
      expect(restored.success, isTrue);
      expect(restored.profileId, profileId);

      // Verify full vault state reloaded into VaultRepository
      expect(repo.profileId, profileId);
      expect(repo.transactions.any((t) => t.description == 'Backup Test Salary'), isTrue);
      expect(repo.transactions.any((t) => t.description == 'Backup Test Coffee'), isTrue);
      expect(repo.envelopes.any((e) => e.name == 'Food Budget'), isTrue);
      expect(repo.savingsGoals.any((g) => g.name == 'Studio Monitor'), isTrue);
      expect(repo.recurringTransactions.any((r) => r.title == 'Monthly Salary' && !r.isExpense), isTrue);
    });

    test('GoogleDriveService reports honest local staging when OAuth is unconfigured, and syncs via pluggable CloudSyncTransport',
        () async {
      final drive = GoogleDriveService.instance;
      drive.setTransport(LocalStagingCloudTransport());
      expect(drive.isCloudConfigured, isFalse);
      expect(drive.statusSummary.toLowerCase(), contains('local'));

      // Plug in a configured cloud transport -> real E2EE push/pull
      final fakeTransport = _FakeCloudTransport();
      drive.setTransport(fakeTransport);
      expect(drive.isCloudConfigured, isTrue);

      await drive.connectGoogleDrive();
      expect(drive.isConnected, isTrue);
      await drive.syncNow();
      expect(fakeTransport.remoteStore.isNotEmpty, isTrue);
      expect(drive.status, SyncStatus.synced);

      // Reset to honest default
      drive.setTransport(LocalStagingCloudTransport());
      drive.disconnect();
    });

    testWidgets('BackupRestoreSheet renders Export & Restore modes cleanly at 360x640 @ 1.2x', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _wrapMobile(const BackupRestoreSheet(profileId: 'profile_backup_ui')),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('backup_tab_export')), findsOneWidget);
      expect(find.byKey(const ValueKey('backup_tab_restore')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('backup_tab_restore')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('restore_passphrase_field')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
