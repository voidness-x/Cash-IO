import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cash_io/core/models/finance_models.dart';
import 'package:cash_io/core/services/app_icon_service.dart';
import 'package:cash_io/core/storage/vault_repository.dart';
import 'package:cash_io/core/theme/app_theme.dart';
import 'package:cash_io/core/theme/theme_controller.dart';
import 'package:cash_io/core/utils/currency_input_formatter.dart';
import 'package:cash_io/core/utils/currency_utils.dart';
import 'package:cash_io/core/widgets/animated_money_bar.dart';
import 'package:cash_io/core/widgets/cashio_logo.dart';
import 'package:cash_io/core/widgets/collapsible_section.dart';
import 'package:cash_io/core/widgets/luminous_card.dart';
import 'package:cash_io/features/advisory/presentation/financial_advisory_card.dart';
import 'package:cash_io/features/auth/presentation/pin_screen.dart';
import 'package:cash_io/features/dashboard/presentation/cash_action_sheets.dart';
import 'package:cash_io/features/dashboard/presentation/dashboard_screen.dart';
import 'package:cash_io/features/navigation/presentation/main_scaffold.dart';
import 'package:cash_io/features/profile_setup/presentation/profile_setup_screen.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('v4.1 Calm & Luminous Redesign Verification', () {
    test('ThemeController decouples semantic green statusIncome from brand accentColor', () {
      for (final preset in ThemeController.builtInPresets) {
        final darkExt = preset.toDarkExtension();
        final lightExt = preset.toLightExtension();

        expect(
          darkExt.statusIncome,
          const Color(0xFF34D399),
          reason: 'Dark preset ${preset.id} must preserve dedicated emerald green for income',
        );
        expect(
          lightExt.statusIncome,
          const Color(0xFF16A34A),
          reason: 'Light preset ${preset.id} must preserve dedicated emerald green for income',
        );
        expect(
          darkExt.statusNeeds,
          isNot(darkExt.statusIncome),
          reason: 'Needs and Savings/Income must use distinct colors',
        );
        expect(
          darkExt.statusNeeds,
          isNot(darkExt.statusExpense),
          reason: 'Needs and Wants/Expense must use distinct colors',
        );
      }
    });

    testWidgets('FinancialAdvisoryCard uses 3 distinct segment colors and avoids duplicate Safety Buffer',
        (tester) async {
      final repo = VaultRepository.instance;
      await tester.runAsync(() async {
        await repo.initializeProfile(name: 'Health Check', currency: 'IQD', onlineFx: false);
        await repo.setupInitialFinancialData(startingCashCents: 6425000, createStarterEnvelopes: false);
        final cash = repo.accounts.firstWhere((a) => a.type == AccountType.asset);
        final food = repo.accounts.firstWhere((a) => a.type == AccountType.expense);
        await repo.recordTransaction(
          description: 'Dinner',
          postings: [
            PostingModel(accountId: food.id, amountCents: 2000000),
            PostingModel(accountId: cash.id, amountCents: -2000000),
          ],
        );
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: CashIOTheme.darkTheme,
          home: const Scaffold(
            body: Padding(
              padding: EdgeInsets.all(16),
              child: FinancialAdvisoryCard(),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));

      final bar = tester.widget<AnimatedSegmentedMoneyBar>(find.byType(AnimatedSegmentedMoneyBar));
      final uniqueColors = bar.segments.map((s) => s.color.toARGB32()).toSet();
      expect(
        uniqueColors.length,
        equals(bar.segments.length),
        reason: 'Needs, Wants, and Savings segments must have distinct colors',
      );
      expect(find.textContaining('Safety Buffer:'), findsNothing);
      expect(find.text('On-Device'), findsNothing);
    });

    testWidgets('DashboardScreen hides DEBTS/Net Worth when liabilities == 0, reveals them when debt > 0, and sets + Add as primary FilledButton',
        (tester) async {
      final repo = VaultRepository.instance;
      await tester.runAsync(() async {
        await repo.initializeProfile(name: 'Clean Hero', currency: 'IQD', onlineFx: false);
        await repo.setupInitialFinancialData(startingCashCents: 6425000, createStarterEnvelopes: false);
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: CashIOTheme.darkTheme,
          home: const DashboardScreen(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));

      // Progressive disclosure: no repeated Net Worth or DEBTS when liabilities == 0
      expect(find.text('DEBTS'), findsNothing);
      expect(find.textContaining('Net Worth:'), findsNothing);
      expect(find.byType(LuminousCard), findsAtLeastNWidgets(1));

      // + Add is the primary FilledButton
      final addBtn = find.ancestor(of: find.text('Add'), matching: find.byType(FilledButton));
      expect(addBtn, findsOneWidget);

      // Add a liability account with debt > 0 and verify DEBTS & Net Worth appear
      await tester.runAsync(() async {
        await repo.addAccount(
          name: 'Credit Card',
          type: AccountType.liability,
          currency: 'IQD',
          initialBalanceCents: 1000000,
        );
      });
      await tester.pump(const Duration(milliseconds: 300));
      expect(find.text('DEBTS'), findsOneWidget);
      expect(find.textContaining('Net Worth:'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 6));
    });

    testWidgets('CollapsibleSection folds smoothly, reveals summary, and persists toggle cleanly',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: CashIOTheme.darkTheme,
          home: const Scaffold(
            body: Padding(
              padding: EdgeInsets.all(16),
              child: CollapsibleSection(
                storageKey: 'test_fold_section',
                title: 'TEST SECTION',
                collapsedSummary: '3 items',
                child: Text('Inner Body Content'),
              ),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      expect(find.text('Inner Body Content'), findsOneWidget);

      // Collapse
      await tester.tap(find.byKey(const ValueKey('collapsible_header_test_fold_section')));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Inner Body Content'), findsNothing);
      expect(find.text('· 3 items'), findsOneWidget);

      // Expand
      await tester.tap(find.byKey(const ValueKey('collapsible_header_test_fold_section')));
      await tester.pump(const Duration(milliseconds: 500));
      expect(find.text('Inner Body Content'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
    });

    testWidgets('MainScaffold renders 5 docked tabs with spinning VaultOMark in center and ProfileSetupScreen Stage 0 displays VaultOMark smoothly',
        (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final repo = VaultRepository.instance;
      await tester.runAsync(() async {
        await repo.initializeProfile(name: 'Docked Nav Vault', currency: 'IQD', onlineFx: false);
        await repo.setupInitialFinancialData(startingCashCents: 6425000, createStarterEnvelopes: true);
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: CashIOTheme.darkTheme,
          home: const MediaQuery(
            data: MediaQueryData(size: Size(360, 640), textScaler: TextScaler.linear(1.2)),
            child: MainScaffold(),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.text('Wallets'), findsOneWidget);
      expect(find.text('Budgets'), findsOneWidget);
      expect(find.text('Home'), findsOneWidget);
      expect(find.text('Insights'), findsOneWidget);
      expect(find.text('Settings'), findsOneWidget);
      expect(find.byType(VaultOMark), findsOneWidget);
      expect(tester.takeException(), isNull);

      // First-time setup screen Stage 0 includes VaultOMark and LuminousCard CTA with zero SlideTransition
      await tester.pumpWidget(
        MaterialApp(
          theme: CashIOTheme.darkTheme,
          home: MediaQuery(
            data: const MediaQueryData(size: Size(360, 640), textScaler: TextScaler.linear(1.2)),
            child: ProfileSetupScreen(onProfileCreated: () {}),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 1400));
      expect(find.byType(VaultOMark), findsOneWidget);
      expect(find.byType(LuminousCard), findsAtLeastNWidgets(1));
      expect(find.byType(SlideTransition), findsNothing);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 6));
    });

    test('CurrencyInputFormatter formats IQD and decimal currencies accurately and preserves cursor', () {
      const iqdFormatter = CurrencyInputFormatter(currency: 'IQD');

      // Typing 1000000 in IQD inserts thousands commas and ignores dots
      final million = iqdFormatter.formatEditUpdate(
        TextEditingValue.empty,
        const TextEditingValue(text: '1000000', selection: TextSelection.collapsed(offset: 7)),
      );
      expect(million.text, equals('1,000,000'));
      expect(million.selection.baseOffset, equals(9));

      final withDot = iqdFormatter.formatEditUpdate(
        million,
        const TextEditingValue(text: '1,000,000.', selection: TextSelection.collapsed(offset: 10)),
      );
      expect(withDot.text, equals('1,000,000'));

      // Inserting a digit in the middle maintains cursor position across shifted commas
      final midEdit = iqdFormatter.formatEditUpdate(
        const TextEditingValue(text: '1,000', selection: TextSelection.collapsed(offset: 2)),
        const TextEditingValue(text: '15,000', selection: TextSelection.collapsed(offset: 2)),
      );
      expect(midEdit.text, equals('15,000'));
      expect(midEdit.selection.baseOffset, equals(2));

      // Backspacing directly after a comma deletes the preceding digit
      final backspaceComma = iqdFormatter.formatEditUpdate(
        const TextEditingValue(text: '12,345', selection: TextSelection.collapsed(offset: 3)),
        const TextEditingValue(text: '12345', selection: TextSelection.collapsed(offset: 2)),
      );
      expect(backspaceComma.text, equals('1,345'));
      expect(backspaceComma.selection.baseOffset, equals(1));

      // Decimal currencies (USD) support up to 2 decimal places + leading dot normalization
      const usdFormatter = CurrencyInputFormatter(currency: 'USD');
      final usdDotOnly = usdFormatter.formatEditUpdate(
        TextEditingValue.empty,
        const TextEditingValue(text: '.5', selection: TextSelection.collapsed(offset: 2)),
      );
      expect(usdDotOnly.text, equals('0.5'));

      final usdCapped = usdFormatter.formatEditUpdate(
        TextEditingValue.empty,
        const TextEditingValue(text: '12500.567', selection: TextSelection.collapsed(offset: 9)),
      );
      expect(usdCapped.text, equals('12,500.56'));
      expect(CurrencyUtils.parseToCents('1,000,000'), equals(100000000));
    });

    testWidgets('AddCashSheet formats manual typing with commas and stacks quick increments cleanly',
        (tester) async {
      final repo = VaultRepository.instance;
      await tester.runAsync(() async {
        await repo.initializeProfile(name: 'Comma Input Vault', currency: 'IQD', onlineFx: false);
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: CashIOTheme.darkTheme,
          home: const Scaffold(
            body: SingleChildScrollView(
              child: AddCashSheet(baseCurrency: 'IQD'),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));

      final fieldFinder = find.byType(TextField).first;
      await tester.enterText(fieldFinder, '1000000');
      await tester.pump();
      expect(find.text('1,000,000'), findsOneWidget);

      // Tapping +25K adds onto 1,000,000 instead of resetting to 0
      await tester.tap(find.text('+25K'));
      await tester.pump();
      expect(find.text('1,025,000'), findsOneWidget);
    });

    test('AppIconService maps all 8 built-in presets and custom hue colors accurately', () {
      expect(AppIconService.resolveIconKeyForPreset(ThemeController.builtInPresets[0]), 'indigo');
      expect(AppIconService.resolveIconKeyForPreset(ThemeController.builtInPresets[1]), 'teal');
      expect(AppIconService.resolveIconKeyForPreset(ThemeController.builtInPresets[2]), 'emerald');
      expect(AppIconService.resolveIconKeyForPreset(ThemeController.builtInPresets[3]), 'blue');
      expect(AppIconService.resolveIconKeyForPreset(ThemeController.builtInPresets[4]), 'amber');
      expect(AppIconService.resolveIconKeyForPreset(ThemeController.builtInPresets[5]), 'amethyst');
      expect(AppIconService.resolveIconKeyForPreset(ThemeController.builtInPresets[6]), 'rose');
      expect(AppIconService.resolveIconKeyForPreset(ThemeController.builtInPresets[7]), 'frost');

      expect(AppIconService.resolveIconKeyForColor(const Color(0xFF1D4ED8)), 'blue');
      expect(AppIconService.resolveIconKeyForColor(const Color(0xFFEAB308)), 'amber');
      expect(AppIconService.resolveIconKeyForColor(const Color(0xFF22C55E)), 'emerald');
      expect(AppIconService.resolveIconKeyForColor(const Color(0xFF9333EA)), 'amethyst');
      expect(AppIconService.resolveIconKeyForColor(const Color(0xFFEF4444)), 'rose');
    });

    test('ThemeController only switches launcher icon on commit, never during live preview', () async {
      final switchedKeys = <String>[];
      AppIconService.instance.debugIconSwitcher = (key) async {
        switchedKeys.add(key);
      };
      addTearDown(() async {
        AppIconService.instance.debugIconSwitcher = null;
        await ThemeController.instance.resetToDefault();
      });

      final ctrl = ThemeController.instance;
      final bluePreset = ThemeController.builtInPresets.firstWhere((p) => p.id == 'ocean_sapphire');
      final yellowPreset = ThemeController.builtInPresets.firstWhere((p) => p.id == 'solar_amber');

      // Preview must NOT switch the home screen icon
      ctrl.previewTheme(preset: bluePreset);
      expect(switchedKeys, isEmpty);

      // Commit MUST switch to blue
      await ctrl.commitCurrentTheme();
      expect(switchedKeys, equals(['blue']));

      // Selecting solar amber (yellow) directly commits & switches to amber
      await ctrl.selectPreset(yellowPreset.id);
      expect(switchedKeys, equals(['blue', 'amber']));
    });

    testWidgets('PinAuthScreen displays spinning VaultOMark and fits 360x640 @ 1.2x with zero overflow',
        (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: CashIOTheme.darkTheme,
          home: MediaQuery(
            data: const MediaQueryData(size: Size(360, 640), textScaler: TextScaler.linear(1.2)),
            child: PinAuthScreen(onAuthenticated: () {}),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 500));

      expect(find.byType(VaultOMark), findsOneWidget);
      expect(find.byKey(const ValueKey('cashio_logo_wordmark')), findsOneWidget);
      expect(find.byKey(const ValueKey('pin_forgot_recovery_button')), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(seconds: 2));
    });
  });
}
