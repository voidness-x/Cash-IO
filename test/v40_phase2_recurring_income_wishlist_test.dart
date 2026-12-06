import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cash_io/core/models/finance_models.dart';
import 'package:cash_io/core/storage/vault_repository.dart';
import 'package:cash_io/core/theme/tokens.dart';
import 'package:cash_io/features/subscriptions/presentation/recurring_bills_sheet.dart';
import 'package:cash_io/features/savings/presentation/savings_goals_deck.dart';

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
      name: 'Phase 2 Vault',
      currency: 'IQD',
      onlineFx: false,
    );
  });

  group('Phase 2 TDD: Recurring Income & Bills + Multiple Wish-List Goals', () {
    test('Recurring income posts balanced +asset / -income and autoPostDueRecurringTransactions fires due schedules', () async {
      final repo = VaultRepository.instance;
      final wallet = repo.accounts.firstWhere((a) => a.type == AccountType.asset);
      final salaryIncome = repo.accounts.firstWhere((a) => a.type == AccountType.income);

      final initialBalance = wallet.balanceCents;

      await repo.addRecurringTransaction(
        title: 'Monthly Salary',
        amountCents: 150000000, // 1,500,000 IQD
        sourceAccountId: salaryIncome.id,
        destinationAccountId: wallet.id,
        interval: RecurringInterval.monthly,
        nextDueDate: DateTime.now().subtract(const Duration(days: 1)),
        isExpense: false,
        autoPost: true,
        icon: Icons.work_outline_rounded,
      );

      // Manual-only schedule should NOT auto-post
      await repo.addRecurringTransaction(
        title: 'Freelance Retainer',
        amountCents: 50000000,
        sourceAccountId: salaryIncome.id,
        destinationAccountId: wallet.id,
        interval: RecurringInterval.monthly,
        nextDueDate: DateTime.now().subtract(const Duration(hours: 2)),
        isExpense: false,
        autoPost: false,
      );

      final postedCount = await repo.autoPostDueRecurringTransactions();
      expect(postedCount, 1);

      final updatedWallet = repo.accounts.firstWhere((a) => a.id == wallet.id);
      expect(updatedWallet.balanceCents, initialBalance + 150000000);

      final updatedSalaryRec = repo.recurringTransactions.firstWhere((r) => r.title == 'Monthly Salary');
      expect(updatedSalaryRec.nextDueDate.isAfter(DateTime.now()), isTrue);
    });

    test('Multiple Wish-List goals support create, edit, deposit, markPurchased, and delete', () async {
      final repo = VaultRepository.instance;

      await repo.addSavingsGoal(
        name: 'MacBook Air',
        targetAmountCents: 120000000,
        targetDate: DateTime.now().add(const Duration(days: 120)),
        isLocked: false,
        icon: Icons.laptop_mac_rounded,
        initialDepositCents: 30000000,
        note: 'Apple Store Baghdad',
      );
      await repo.addSavingsGoal(
        name: 'Noise Cancelling Headphones',
        targetAmountCents: 35000000,
        targetDate: DateTime.now().add(const Duration(days: 60)),
        isLocked: false,
        icon: Icons.headphones_rounded,
      );
      await repo.addSavingsGoal(
        name: 'Summer Trip',
        targetAmountCents: 200000000,
        targetDate: DateTime.now().add(const Duration(days: 200)),
        isLocked: true,
        icon: Icons.flight_takeoff_outlined,
      );

      expect(repo.savingsGoals.length, 3);

      // Edit first goal
      final macGoal = repo.savingsGoals.firstWhere((g) => g.name == 'MacBook Air');
      await repo.updateSavingsGoal(
        macGoal.copyWith(
          name: 'MacBook Pro M4',
          targetAmountCents: 150000000,
          note: 'Upgraded spec',
        ),
      );
      final edited = repo.savingsGoals.firstWhere((g) => g.id == macGoal.id);
      expect(edited.name, 'MacBook Pro M4');
      expect(edited.targetAmountCents, 150000000);
      expect(edited.note, 'Upgraded spec');

      // Mark headphones purchased
      final headphones = repo.savingsGoals.firstWhere((g) => g.name == 'Noise Cancelling Headphones');
      await repo.markGoalPurchased(headphones.id);
      expect(repo.savingsGoals.firstWhere((g) => g.id == headphones.id).isPurchased, isTrue);

      // Delete summer trip
      final trip = repo.savingsGoals.firstWhere((g) => g.name == 'Summer Trip');
      await repo.deleteSavingsGoal(trip.id);
      expect(repo.savingsGoals.length, 2);
      expect(repo.savingsGoals.any((g) => g.id == trip.id), isFalse);
    });

    testWidgets('RecurringBillsSheet toggles Income vs Bill without overflow at 360x640 @ 1.2x', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_wrapMobile(const RecurringBillsSheet(baseCurrency: 'IQD')));
      await tester.pumpAndSettle();

      // Open create form
      await tester.tap(find.textContaining('NEW RECURRING'));
      await tester.pumpAndSettle();

      // Default is Bill / Expense; tap Income / Salary toggle
      expect(find.byKey(const ValueKey('recurring_type_income')), findsOneWidget);
      expect(find.byKey(const ValueKey('recurring_type_expense')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('recurring_type_income')));
      await tester.pumpAndSettle();

      expect(find.text('INCOME SOURCE'), findsOneWidget);
      expect(find.text('DEPOSIT TO WALLET'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('SavingsGoalsDeck renders multiple wish-list goals & summary cleanly at 360x640 @ 1.2x', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final repo = VaultRepository.instance;
      await tester.runAsync(() async {
        await repo.addSavingsGoal(
          name: 'Mechanical Keyboard',
          targetAmountCents: 15000000,
          targetDate: DateTime.now().add(const Duration(days: 45)),
          isLocked: false,
          icon: Icons.shopping_bag_outlined,
          initialDepositCents: 5000000,
          note: 'Keychron Q1',
        );
        await repo.addSavingsGoal(
          name: 'Coffee Grinder',
          targetAmountCents: 25000000,
          targetDate: DateTime.now().add(const Duration(days: 90)),
          isLocked: false,
          icon: Icons.local_cafe_outlined,
          initialDepositCents: 25000000,
        );
      });

      await tester.pumpWidget(
        _wrapMobile(
          const SingleChildScrollView(
            padding: EdgeInsets.all(16),
            child: SavingsGoalsDeck(currency: 'IQD'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('wishlist_summary_banner')), findsOneWidget);
      expect(find.text('Mechanical Keyboard'), findsOneWidget);
      expect(find.text('Coffee Grinder'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
