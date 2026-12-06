import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:cash_io/core/security/hardware_vault_service.dart';
import 'package:cash_io/core/storage/vault_repository.dart';
import 'package:cash_io/core/theme/tokens.dart';
import 'package:cash_io/features/auth/presentation/pin_screen.dart';
import 'package:cash_io/features/settings/presentation/change_pin_dialog.dart';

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

  group('Phase 4 TDD: Working 6-Digit Master PIN Change & 12-Word Seed Recovery', () {
    test('changeProfilePin validates current PIN, rotates salt, invalidates old PIN, and preserves mnemonic', () async {
      final vault = HardwareVaultService.instance;
      const profileId = 'profile_v40_pin_change';
      const mnemonic = 'abandon ability able about above absent absorb abstract absurd abuse access accident';
      final initialSalt = vault.generateProfileSalt();

      await vault.saveProfileVaultCredentials(
        profileId: profileId,
        pin: '112233',
        salt: initialSalt,
        mnemonic: mnemonic,
      );

      // Wrong current PIN rejected
      final badAttempt = await vault.changeProfilePin(
        profileId: profileId,
        currentPin: '999999',
        newPin: '445566',
      );
      expect(badAttempt.success, isFalse);
      expect(await vault.verifyPin(profileId, '112233'), isTrue);

      // Invalid new PIN format rejected (non-6-digit)
      final badFormat = await vault.changeProfilePin(
        profileId: profileId,
        currentPin: '112233',
        newPin: '1234',
      );
      expect(badFormat.success, isFalse);

      // Valid change succeeds
      final changed = await vault.changeProfilePin(
        profileId: profileId,
        currentPin: '112233',
        newPin: '654321',
      );
      expect(changed.success, isTrue);

      // Old PIN rejected, new PIN accepted, mnemonic intact
      expect(await vault.verifyPin(profileId, '112233'), isFalse);
      expect(await vault.verifyPin(profileId, '654321'), isTrue);
      expect(await vault.getRecoveryMnemonic(profileId), mnemonic);
    });

    test('recoverProfilePinWithMnemonic verifies 12-word phrase (normalized) and resets PIN & lockout', () async {
      final vault = HardwareVaultService.instance;
      const profileId = 'profile_v40_pin_recover';
      const mnemonic = 'alpha bravo charlie delta echo foxtrot golf hotel india juliet kilo lima';

      await vault.saveProfileVaultCredentials(
        profileId: profileId,
        pin: '222222',
        salt: vault.generateProfileSalt(),
        mnemonic: mnemonic,
      );

      // Trigger lockout with 5 wrong attempts
      for (int i = 0; i < 5; i++) {
        await vault.verifyPin(profileId, '000000');
      }
      expect(vault.getRemainingLockoutSeconds(profileId), greaterThan(0));

      // Wrong recovery phrase fails
      final wrongSeed = await vault.recoverProfilePinWithMnemonic(
        profileId: profileId,
        enteredMnemonic: 'wrong phrase words here not matching at all one two three four',
        newPin: '778899',
      );
      expect(wrongSeed.success, isFalse);

      // Correct phrase with mixed case & extra spaces succeeds and clears lockout
      final recovered = await vault.recoverProfilePinWithMnemonic(
        profileId: profileId,
        enteredMnemonic: '  ALPHA   Bravo charlie delta echo foxtrot golf hotel india juliet kilo LIMA  ',
        newPin: '778899',
      );
      expect(recovered.success, isTrue);
      expect(vault.getRemainingLockoutSeconds(profileId), 0);
      expect(await vault.verifyPin(profileId, '222222'), isFalse);
      expect(await vault.verifyPin(profileId, '778899'), isTrue);
    });

    testWidgets('ChangePinDialog renders cleanly at 360x640 @ 1.2x without overflow', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(_wrapMobile(const ChangePinDialog(profileId: 'profile_ui_test')));
      await tester.pumpAndSettle();

      expect(find.text('CHANGE MASTER PIN'), findsOneWidget);
      expect(find.byKey(const ValueKey('change_pin_current_field')), findsOneWidget);
      expect(find.byKey(const ValueKey('change_pin_new_field')), findsOneWidget);
      expect(find.byKey(const ValueKey('change_pin_confirm_field')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('PinAuthScreen exposes Forgot PIN recovery action cleanly at 360x640 @ 1.2x', (tester) async {
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.runAsync(() async {
        await VaultRepository.instance.initializeProfile(
          name: 'Pin UI Vault',
          currency: 'IQD',
          onlineFx: false,
        );
      });

      await tester.pumpWidget(_wrapMobile(PinAuthScreen(onAuthenticated: () {})));
      await tester.pump(const Duration(seconds: 2));

      expect(find.byKey(const ValueKey('pin_forgot_recovery_button')), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
