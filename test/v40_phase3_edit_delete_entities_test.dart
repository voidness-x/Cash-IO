import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cash_io/core/models/finance_models.dart';
import 'package:cash_io/core/storage/vault_repository.dart';
import 'package:cash_io/core/theme/tokens.dart';
import 'package:cash_io/features/transactions/presentation/transaction_detail_sheet.dart';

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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    await VaultRepository.instance.initializeProfile(
      name: 'Phase 3 CRUD Vault',
      currency: 'IQD',
      onlineFx: false,
    );
  });

  group('Phase 3 TDD: Edit & Delete Individual Transactions, Budgets & Wallets', () {
    test('deleteTransaction atomically reverses double-entry balances and removes transaction', () async {
      final repo = VaultRepository.instance;
      final cash = repo.accounts.firstWhere((a) => a.type == AccountType.asset);
      final expense = repo.accounts.firstWhere((a) => a.type == AccountType.expense);

      final startCash = cash.balanceCents;
      final startExp = expense.balanceCents;

      await repo.recordTransaction(
        description: 'Coffee Shop',
        postings: [
          PostingModel(accountId: expense.id, amountCents: 750000),
          PostingModel(accountId: cash.id, amountCents: -750000),
        ],
      );

      final tx = repo.transactions.first;
      expect(repo.accounts.firstWhere((a) => a.id == cash.id).balanceCents, startCash - 750000);
      expect(repo.accounts.firstWhere((a) => a.id == expense.id).balanceCents, startExp + 750000);

      final deleted = await repo.deleteTransaction(tx.id);
      expect(deleted, isTrue);
      expect(repo.transactions.any((t) => t.id == tx.id), isFalse);
      expect(repo.accounts.firstWhere((a) => a.id == cash.id).balanceCents, startCash);
      expect(repo.accounts.firstWhere((a) => a.id == expense.id).balanceCents, startExp);
    });

    test('updateTransaction adjusts balances by exact delta and enforces zero-sum postings', () async {
      final repo = VaultRepository.instance;
      final cash = repo.accounts.firstWhere((a) => a.type == AccountType.asset);
      final expense = repo.accounts.firstWhere((a) => a.type == AccountType.expense);
      final startCash = cash.balanceCents;

      await repo.recordTransaction(
        description: 'Lunch',
        postings: [
          PostingModel(accountId: expense.id, amountCents: 1000000),
          PostingModel(accountId: cash.id, amountCents: -1000000),
        ],
      );
      final tx = repo.transactions.first;

      // Reject unbalanced edit
      final badEdit = await repo.updateTransaction(
        txId: tx.id,
        description: 'Broken',
        postings: [
          PostingModel(accountId: expense.id, amountCents: 1500000),
          PostingModel(accountId: cash.id, amountCents: -1000000),
        ],
      );
      expect(badEdit, isFalse);

      // Valid edit from 10,000 IQD to 25,000 IQD
      final ok = await repo.updateTransaction(
        txId: tx.id,
        description: 'Team Lunch',
        note: 'With colleagues',
        postings: [
          PostingModel(accountId: expense.id, amountCents: 2500000),
          PostingModel(accountId: cash.id, amountCents: -2500000),
        ],
      );
      expect(ok, isTrue);
      expect(repo.transactions.firstWhere((t) => t.id == tx.id).description, 'Team Lunch');
      expect(repo.accounts.firstWhere((a) => a.id == cash.id).balanceCents, startCash - 2500000);
      expect(repo.accounts.firstWhere((a) => a.id == expense.id).balanceCents, 2500000);
    });

    test('updateEnvelope and deleteEnvelope preserve Safe-to-Budget funds', () async {
      final repo = VaultRepository.instance;
      await repo.addAccount(
        name: 'Bank Reserve',
        type: AccountType.asset,
        currency: 'IQD',
        initialBalanceCents: 50000000,
      );
      await repo.addEnvelope(name: 'Groceries', targetCents: 20000000);
      final env = repo.envelopes.first;
      await repo.assignToEnvelope(env.id, 15000000);
      final availAfterAssign = repo.availableToAssignCents;

      final renamed = await repo.updateEnvelope(
        envelopeId: env.id,
        name: 'Market & Groceries',
        targetCents: 25000000,
        icon: Icons.shopping_cart_outlined,
      );
      expect(renamed, isTrue);
      expect(repo.envelopes.firstWhere((e) => e.id == env.id).name, 'Market & Groceries');
      expect(repo.envelopes.firstWhere((e) => e.id == env.id).targetCents, 25000000);

      final deleted = await repo.deleteEnvelope(env.id);
      expect(deleted, isTrue);
      expect(repo.envelopes.any((e) => e.id == env.id), isFalse);
      // Assigned funds returned to Safe to Budget
      expect(repo.availableToAssignCents, availAfterAssign + 15000000);
    });

    test('updateAccount renames wallet and deleteAccount blocks non-zero or last asset wallet', () async {
      final repo = VaultRepository.instance;
      final existingAssets = repo.accounts.where((a) => a.type == AccountType.asset).toList();
      final primary = existingAssets.first;

      // Rename works
      final renamed = await repo.updateAccount(
        accountId: primary.id,
        name: 'Everyday Wallet',
        icon: Icons.wallet_outlined,
      );
      expect(renamed, isTrue);
      expect(repo.accounts.firstWhere((a) => a.id == primary.id).name, 'Everyday Wallet');

      // Add a funded secondary wallet -> cannot delete while balance != 0
      await repo.addAccount(
        name: 'Funded Card',
        type: AccountType.asset,
        currency: 'IQD',
        initialBalanceCents: 5000000,
      );
      final funded = repo.accounts.firstWhere((a) => a.name == 'Funded Card');
      final blockNonZero = await repo.deleteAccount(funded.id);
      expect(blockNonZero.success, isFalse);

      // Add a zero-balance secondary wallet -> CAN delete safely
      await repo.addAccount(
        name: 'Empty Card',
        type: AccountType.asset,
        currency: 'IQD',
        initialBalanceCents: 0,
      );
      final emptyCard = repo.accounts.firstWhere((a) => a.name == 'Empty Card');
      final allowEmpty = await repo.deleteAccount(emptyCard.id);
      expect(allowEmpty.success, isTrue);
      expect(repo.accounts.any((a) => a.id == emptyCard.id), isFalse);
    });

    testWidgets('TransactionDetailSheet renders inspect/edit/delete controls cleanly at 360x640 @ 1.2x',
        (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repo = VaultRepository.instance;
      final cash = repo.accounts.firstWhere((a) => a.type == AccountType.asset);
      final expense = repo.accounts.firstWhere((a) => a.type == AccountType.expense);

      await tester.runAsync(() async {
        await repo.recordTransaction(
          description: 'Bookstore Purchase',
          note: 'Design patterns book',
          postings: [
            PostingModel(accountId: expense.id, amountCents: 2000000),
            PostingModel(accountId: cash.id, amountCents: -2000000),
          ],
        );
      });

      final tx = repo.transactions.first;
      await tester.pumpWidget(
        _wrapMobile(
          TransactionDetailSheet(
            transaction: tx,
            baseCurrency: 'IQD',
            profileId: repo.profileId,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Bookstore Purchase'), findsOneWidget);
      expect(find.byKey(const ValueKey('tx_detail_edit_btn')), findsOneWidget);
      expect(find.byKey(const ValueKey('tx_detail_delete_btn')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
