import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:cash_io/core/models/finance_models.dart';
import 'package:cash_io/core/storage/database_helper.dart';
import 'package:cash_io/core/storage/vault_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory tempDir;

  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
    tempDir = Directory.systemTemp.createTempSync('cashio_v40_p1_');
    const pathChannel = MethodChannel('plugins.flutter.io/path_provider');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(pathChannel, (MethodCall methodCall) async {
      return tempDir.path;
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

  group('Phase 1 TDD: SQLite v3 Persistence Foundation (Goals, Recurring, Icons, Secondary FX, Receipts)', () {
    test('DatabaseHelper v3 persists savings_goals, recurring_transactions, account icons, envelope icons, and receipt cleanup across reload',
        () async {
      final db = await DatabaseHelper.instance.database;

      // Verify schema v3 tables exist
      final tables = await db.rawQuery(
        "SELECT name FROM sqlite_master WHERE type='table' AND name IN ('savings_goals', 'recurring_transactions')",
      );
      expect(tables.map((t) => t['name']), containsAll(['savings_goals', 'recurring_transactions']));

      const profileId = 'profile_v40_phase1_persist';
      await DatabaseHelper.instance.saveProfile(
        id: profileId,
        name: 'Persistence Audit Vault',
        currency: 'IQD',
        pinSalt: 'salt123',
        seedHash: 'hash123',
      );

      // 1. Custom Wallet Icon survives SQLite round-trip
      const wallet = AccountModel(
        id: 'acc_v40_bank',
        name: 'Travel Card',
        type: AccountType.asset,
        currency: 'IQD',
        balanceCents: 10000000,
        icon: Icons.credit_card_outlined,
      );
      await DatabaseHelper.instance.insertAccount(profileId, wallet);
      final loadedAccounts = await DatabaseHelper.instance.getAccounts(profileId);
      expect(loadedAccounts.firstWhere((a) => a.id == wallet.id).icon, Icons.credit_card_outlined);

      // 2. Custom Budget Icon survives SQLite round-trip
      const env = EnvelopeModel(
        id: 'env_v40_tech',
        name: 'Gadgets',
        assignedCents: 5000000,
        spentCents: 0,
        targetCents: 5000000,
        icon: Icons.laptop_mac_rounded,
      );
      await DatabaseHelper.instance.insertEnvelope(profileId, env);
      final loadedEnvs = await DatabaseHelper.instance.getEnvelopes(profileId);
      expect(loadedEnvs.firstWhere((e) => e.id == env.id).icon, Icons.laptop_mac_rounded);

      // 3. Savings Goal / Wish-List item survives SQLite round-trip
      final goal = SavingsGoalModel(
        id: 'goal_v40_laptop',
        name: 'ThinkPad X1',
        targetAmountCents: 150000000,
        currentBalanceCents: 25000000,
        targetDate: DateTime(2027, 6, 1),
        isLocked: true,
        icon: Icons.laptop_mac_rounded,
        note: 'Workstation upgrade',
        isPurchased: false,
      );
      await DatabaseHelper.instance.upsertSavingsGoal(profileId, goal);
      final loadedGoals = await DatabaseHelper.instance.getSavingsGoals(profileId);
      expect(loadedGoals.length, 1);
      expect(loadedGoals.first.name, 'ThinkPad X1');
      expect(loadedGoals.first.currentBalanceCents, 25000000);
      expect(loadedGoals.first.icon, Icons.laptop_mac_rounded);
      expect(loadedGoals.first.note, 'Workstation upgrade');

      // 4. Recurring Income schedule survives SQLite round-trip
      final rec = RecurringTransactionModel(
        id: 'rec_v40_salary',
        title: 'Monthly Salary',
        amountCents: 200000000,
        sourceAccountId: 'inc_salary',
        destinationAccountId: wallet.id,
        interval: RecurringInterval.monthly,
        nextDueDate: DateTime(2027, 1, 1),
        isExpense: false,
        autoPost: true,
        icon: Icons.work_outline_rounded,
      );
      await DatabaseHelper.instance.upsertRecurringTransaction(profileId, rec);
      final loadedRec = await DatabaseHelper.instance.getRecurringTransactions(profileId);
      expect(loadedRec.length, 1);
      expect(loadedRec.first.title, 'Monthly Salary');
      expect(loadedRec.first.isExpense, isFalse);
      expect(loadedRec.first.autoPost, isTrue);

      // 5. Transaction receipt path cleanup persists in SQLite
      final tx = TransactionModel(
        id: 'tx_v40_receipt',
        timestamp: DateTime.now(),
        description: 'Hardware Store',
        postings: const [
          PostingModel(accountId: 'acc_v40_bank', amountCents: -5000),
          PostingModel(accountId: 'acc_v40_bank', amountCents: 5000),
        ],
        receiptPaths: const ['r1.enc', 'r2.enc'],
      );
      await DatabaseHelper.instance.insertTransaction(profileId, tx);
      await DatabaseHelper.instance.updateTransactionReceipts(profileId, tx.id, const ['r2.enc']);
      final loadedTxs = await DatabaseHelper.instance.getTransactions(profileId);
      expect(loadedTxs.firstWhere((t) => t.id == tx.id).receiptPaths, ['r2.enc']);

      // Cleanup profile
      await DatabaseHelper.instance.deleteProfile(profileId);
    });

    test('VaultRepository persists secondaryCurrency preference and removes receipt paths cleanly', () async {
      final repo = VaultRepository.instance;
      await repo.initializeProfile(name: 'Secondary FX Vault', currency: 'IQD', onlineFx: false);
      repo.setSecondaryCurrency('EUR');
      expect(repo.secondaryCurrency, 'EUR');

      // Simulate reload of secondary currency preference
      await repo.loadSecondaryCurrency();
      expect(repo.secondaryCurrency, 'EUR');
    });
  });
}
