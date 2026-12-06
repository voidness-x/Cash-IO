# Cash-IO v4.0 Complete Feature, Persistence, Security & Brand Icon Master Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use `superpowers:subagent-driven-development` (recommended) or `superpowers:executing-plans` to implement this plan phase-by-phase. Invoke `test-driven-development`, `ui-ux-pro-max`, `security-auditor`, `systematic-debugging`, and `verification-before-completion` on every phase. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Close every remaining functional, persistence, security, and branding gap in Cash-IO—delivering SQLite v3 persistence for recurring income/bills & wish-list goals, full edit/delete for transactions/budgets/wallets, working 6-digit Master PIN change + seed recovery, round-trip passphrase-protected `.cashio` backup/restore + honest Google Drive E2EE sync, and the custom Obsidian + Lavender-Purple circle-and-dot app launcher icon across Android, iOS, and Web.

**Architecture:** Six self-contained, browser-verifiable TDD phases layered cleanly over the existing `DatabaseHelper` (migrated safely from SQLite schema v2 → v3 with `CREATE TABLE IF NOT EXISTS` and additive `ALTER TABLE` guards), `VaultRepository`, `HardwareVaultService`, `CashIOBackupManager`, and the Flutter UI layer. Every phase preserves 100% double-entry zero-sum accounting invariants (`sum(postings) == 0`), profile-scoped isolation (`WHERE profile_id = ?`), zero RenderFlex overflow at `360×640 @ 1.2x`, and `flutter analyze --fatal-infos --fatal-warnings` zero-issue compliance.

**Tech Stack:** Flutter 3.47.8, Dart 3.13.7, `sqflite` / `sqflite_common_ffi` / `sqflite_common_ffi_web`, `flutter_secure_storage`, `crypto`, `google_fonts`, `shorebird_code_push`, Python Pillow / pure PNG generator script for launcher icons.

**Skills Invoked:** `writing-plans`, `ui-ux-pro-max`, `security-auditor`, `test-driven-development`, `systematic-debugging`, `verification-before-completion`.

---

## Global Constraints
- **Zero-Sum Double-Entry Invariant:** Every transaction insert, edit, delete, recurring post, and wish-list purchase MUST keep `sum(postings) == 0` and update account balances atomically in both memory and SQLite.
- **Profile Isolation (IDOR Defense):** Every SQLite update/delete MUST scope by `profile_id` and validate entity ownership inside the active vault.
- **No Fake Security / No Hardcoded Passwords:** Never hardcode backup passwords (`'backup_$profileId'`) or display a misleading "Connected" cloud sync badge without real OAuth transport.
- **SQLite Non-Destructive Migration (v2 → v3):** Existing `v3.3.0` user databases MUST upgrade cleanly without losing a single profile, account, transaction, posting, or budget.
- **UI/UX Pro Max Compliance:** Zero emoji structural icons, ≥44px touch targets, reduced-motion respect, zero RenderFlex overflow at `360×640 @ 1.2x`, and live browser verification on `http://localhost:8095` after every UI phase.
- **Zero Analyzer & Test Regressions:** `flutter analyze --fatal-infos --fatal-warnings` = 0 issues; `flutter test --concurrency=1` = 100% green before moving to the next phase.

## Review Focus (Pinned Edge Cases — Each Tested Below)
1. **Transaction Edit/Delete Balance Drift:** Deleting or editing a past expense or transfer must exactly reverse its original postings (and envelope `spentCents` if linked) before applying edited postings—never leaving phantom balances or broken `sum != 0`.
2. **Last-Wallet / Non-Zero Wallet Deletion:** Deleting a wallet with non-zero balance or deleting the only asset wallet must be blocked or require an explicit transfer/confirmation so users never orphan double-entry history.
3. **Wrong Current PIN / Lockout on PIN Change & Seed Recovery:** `changeProfilePin` must enforce brute-force lockout and constant-time comparison; wrong current PIN or wrong 12-word recovery phrase must never overwrite the stored PBKDF2 hash or salt.
4. **Cross-Restart Persistence of New Entities & Icons:** Recurring schedules, wish-list goals, custom wallet/budget icons, and secondary FX display currency must survive a full cold reload from SQLite/secure storage (v2 → v3 migration safe on existing vaults).
5. **Wrong Backup Passphrase / Corrupted `.cashio` Import:** Importing a tampered or wrong-passphrase `.cashio` file must fail cleanly via AES-256-GCM / HMAC authentication without mutating or partially overwriting the active vault.

---

## Codebase Scan: Complete Inventory (6 Requested + 5 Newly Discovered Gaps)

| # | Area | Current State | Phase |
|---|------|---------------|-------|
| **1** | **SQLite v3 Persistence + Icon/FX Persistence** *(Newly Discovered)* | `savings_goals` & `recurring_transactions` are in-memory only; `getAccounts()` ignores saved `icon_code`; `envelopes` lacks `icon_code`; `secondaryCurrency` resets on restart; deleting a receipt leaves dead `receipt_paths`. | **Phase 1** |
| **2** | **Recurring Income & Recurring Bills** *(Requested #1)* | `RecurringBillsSheet` hardcodes `isExpense: true` and only lists Expense categories; no Income/Salary toggle, no due-today indicator, no auto-post on unlock. | **Phase 2** |
| **3** | **Multiple Savings Goals / Wish List** *(Requested #2)* | `SavingsGoalsDeck` supports multiple goals in memory only; lacks Wish-List icons (tech/gadget/gift/car/travel), edit/delete goal, "Mark Purchased" flow, and total wish-list tracker. | **Phase 2** |
| **4** | **Edit & Delete Individual Transactions, Budgets & Wallets** *(Requested #5)* | `DatabaseHelper` has no `update/delete` for transactions, envelopes, or accounts; tapping a transaction without a receipt does nothing. | **Phase 3** |
| **5** | **Working Change 6-Digit Master PIN + Forgot-PIN Seed Recovery** *(Requested #4 + Discovered)* | `Change 6-Digit Master PIN` shows a placeholder snackbar; Lock screen has no "Forgot PIN? Recover with 12-Word Phrase" flow. | **Phase 4** |
| **6** | **Round-Trip `.cashio` Backup/Restore & Honest Google Drive E2EE Sync** *(Requested #6)* | Export uses hardcoded `'backup_$profileId'` password and skips `savings_goals`/`recurring_transactions`; no Import UI; `GoogleDriveService` is a local simulation (`Future.delayed`). | **Phase 5** |
| **7** | **Custom Circle-and-Dot App Launcher Icon (Android, iOS, Web) + Release `v4.0.0`** *(Requested #3)* | All platforms still use stock blue Flutter launcher icons & favicon; needs Obsidian `#0B0F17` + Lavender Purple `#9D8DF1`/`#C4B5FD` `VaultOMark` icons + full signed `v4.0.0` release. | **Phase 6** |

---

## Phase 1: SQLite v3 Persistence Foundation & Hidden State Bug Fixes

**Skills Invoked:** `test-driven-development`, `systematic-debugging`, `security-auditor`

**Files:**
- Modify: `lib/core/storage/database_helper.dart` (upgrade schema v2 → v3: add `savings_goals` table, `recurring_transactions` table, `envelopes.icon_code` column; restore `icon_code` in `getAccounts()` & `getEnvelopes()`; add `updateTransactionReceipts`, CRUD methods for goals & recurring schedules)
- Modify: `lib/core/storage/vault_repository.dart` (load & persist `savingsGoals`, `recurringTransactions`, `secondaryCurrency` via `HardwareVaultService`, and clean `receipt_paths` on receipt deletion)
- Modify: `lib/features/receipts/presentation/receipt_vault_gallery.dart` (fix stale `"Record Entry"` microcopy + call `VaultRepository.instance.removeReceiptFromTransaction(...)` on delete)
- Test: `test/v40_phase1_persistence_foundation_test.dart`

**Interfaces:**
- Produces on `DatabaseHelper`:
  - `Future<List<SavingsGoalModel>> getSavingsGoals(String profileId)`
  - `Future<void> upsertSavingsGoal(String profileId, SavingsGoalModel goal)`
  - `Future<void> deleteSavingsGoal(String profileId, String goalId)`
  - `Future<List<RecurringTransactionModel>> getRecurringTransactions(String profileId)`
  - `Future<void> upsertRecurringTransaction(String profileId, RecurringTransactionModel item)`
  - `Future<void> deleteRecurringTransaction(String profileId, String recurringId)`
  - `Future<void> updateTransactionReceipts(String profileId, String txId, List<String> receiptPaths)`
- Produces on `VaultRepository`:
  - Persisted `setSecondaryCurrency(String currency)` and `loadSecondaryCurrency()`
  - `Future<void> removeReceiptFromTransaction(String txId, String filename)`

### Phase 1 Steps
- [ ] **Step 1.1 (RED):** Create `test/v40_phase1_persistence_foundation_test.dart` testing:
  1. SQLite v2 → v3 migration creates `savings_goals` & `recurring_transactions` tables and `envelopes.icon_code` without losing existing profiles/accounts/transactions.
  2. Creating a wallet with custom icon, a budget with custom icon, a savings goal, and a recurring schedule, then reloading via `loadPersistentVault(profileId)`, restores all four with exact icons and values.
  3. `setSecondaryCurrency('EUR')` persists across reload, and `removeReceiptFromTransaction` removes dead paths from SQLite.
- [ ] **Step 1.2 (Verify RED):** Run `flutter test test/v40_phase1_persistence_foundation_test.dart` → expect FAIL.
- [ ] **Step 1.3 (GREEN):** Implement SQLite v3 migration, icon restoration, goal/recurring persistence, secondary currency persistence, and receipt-path cleanup.
- [ ] **Step 1.4 (Verify GREEN):** Run `flutter analyze --fatal-infos --fatal-warnings` and `flutter test --concurrency=1`.

---

## Phase 2: Recurring Income & Bills + Wish-List Savings Goals

**Skills Invoked:** `ui-ux-pro-max`, `test-driven-development`, `verification-before-completion`

**Files:**
- Modify: `lib/core/models/finance_models.dart` (add optional `String? note` & `bool isPurchased` on `SavingsGoalModel`)
- Modify: `lib/core/storage/vault_repository.dart` (fix `postDueRecurringTransaction` for both `isExpense: true` and `isExpense: false`; add `autoPostDueRecurringTransactions()`, `updateSavingsGoal(...)`, `deleteSavingsGoal(String id)`, `markGoalPurchased(String id, {bool recordExpense, String? walletId})`)
- Modify: `lib/features/subscriptions/presentation/recurring_bills_sheet.dart` (rename to **Recurring Income & Bills**, add clean 2-way **`Income / Salary` vs `Bill / Expense`** toggle, switch dropdowns dynamically to `Income Source → Deposit Wallet` when Income is selected, add `Auto-Post When Due` switch & `First Due Date` picker, color-code `+` Income vs `-` Bill badges)
- Modify: `lib/features/savings/presentation/savings_goal_sheets.dart` (add **Wish-List & Savings Goal** creation/editing with Wish-List icons—Laptop, Phone, Headphones, Car, Flight, Gift, Gaming, Home, Emergency—optional store/item note, and **"Mark Purchased"** confirmation sheet)
- Modify: `lib/features/savings/presentation/savings_goals_deck.dart` (rename header cleanly to **WISH LIST & SAVINGS GOALS**, show total saved / total target summary bar, add **Edit**, **Mark Purchased**, and **Delete** controls on each goal card, and surface a quick **Recurring** access card on `ForecastScreen` or `DashboardScreen`)
- Modify: `lib/features/settings/presentation/settings_screen.dart` (update label `"Recurring Bills & Subscriptions"` → `"Recurring Income & Bills"` with due count badge)
- Test: `test/v40_phase2_recurring_income_wishlist_test.dart`

**Interfaces:**
- Produces on `VaultRepository`:
  - `Future<int> autoPostDueRecurringTransactions()`
  - `Future<void> updateSavingsGoal(SavingsGoalModel updated)`
  - `Future<void> deleteSavingsGoal(String goalId)`
  - `Future<void> markGoalPurchased(String goalId, {bool recordExpense = false, String? walletId})`

### Phase 2 Steps
- [ ] **Step 2.1 (RED):** Create `test/v40_phase2_recurring_income_wishlist_test.dart` testing:
  1. Creating a recurring **Income** (`isExpense: false`, Monthly Salary `+1,500,000 IQD`) posts a balanced double-entry deposit (`+1,500,000` Asset, `-1,500,000` Income) and advances `nextDueDate` by 1 month.
  2. `RecurringBillsSheet` exposes `ValueKey('recurring_type_income')` and `ValueKey('recurring_type_expense')`, switching dropdown labels cleanly (`INCOME SOURCE` → `DEPOSIT TO WALLET` vs `PAY FROM WALLET` → `EXPENSE CATEGORY`).
  3. Creating 3 Wish-List goals (`New Laptop`, `Headphones`, `Emergency Fund`), depositing into one, editing target, marking `Headphones` purchased, and deleting `New Laptop` persists cleanly and renders with zero overflow at `360×640 @ 1.2x`.
- [ ] **Step 2.2 (Verify RED):** Run `flutter test test/v40_phase2_recurring_income_wishlist_test.dart` → expect FAIL.
- [ ] **Step 2.3 (GREEN):** Implement Recurring Income/Bills UI + persistence and Wish-List Goals CRUD + Mark Purchased.
- [ ] **Step 2.4 (Verify GREEN + Browser Gate #1):** Run `flutter analyze`, `flutter test --concurrency=1`, rebuild `build/web`, and visually verify Recurring Income & Wish-List Goals live on `http://localhost:8095`.

---

## Phase 3: Edit & Delete Individual Transactions, Budgets, and Wallets

**Skills Invoked:** `test-driven-development`, `ui-ux-pro-max`, `security-auditor`, `verification-before-completion`

**Files:**
- Modify: `lib/core/storage/database_helper.dart` (add profile-scoped `updateTransaction`, `deleteTransaction`, `updateEnvelope`, `deleteEnvelope`, `updateAccount`, `deleteAccount`)
- Modify: `lib/core/storage/vault_repository.dart` (implement atomic double-entry `updateTransaction`, `deleteTransaction`, `updateEnvelope`, `deleteEnvelope`, `updateAccount`, `deleteAccount` with balance reversal & safety guards)
- Create: `lib/features/transactions/presentation/transaction_detail_sheet.dart` (clean bottom sheet opened when tapping any transaction row in Recent Activity: view details/receipt, **Edit** description/amount/date/note/category, or **Delete** with balance reversal confirmation)
- Modify: `lib/features/dashboard/presentation/dashboard_screen.dart` (wire every transaction row `onTap` to `TransactionDetailSheet`)
- Modify: `lib/features/envelopes/presentation/envelopes_screen.dart` (add Edit & Delete actions on each budget card returning assigned funds cleanly to `Safe to Budget`)
- Modify: `lib/features/accounts/presentation/accounts_screen.dart` (add Edit wallet name/icon & safe Delete wallet action on wallet cards—blocking deletion of the last asset wallet or warning/transferring non-zero balances)
- Test: `test/v40_phase3_edit_delete_entities_test.dart`

**Interfaces:**
- Produces on `VaultRepository`:
  - `Future<bool> deleteTransaction(String txId)`
  - `Future<bool> updateTransaction({required String txId, required String description, required List<PostingModel> postings, DateTime? timestamp, String? note})`
  - `Future<void> updateEnvelope(EnvelopeModel updated)`
  - `Future<void> deleteEnvelope(String envelopeId)`
  - `Future<void> updateAccount(AccountModel updated)`
  - `Future<({bool success, String message})> deleteAccount(String accountId)`

### Phase 3 Steps
- [ ] **Step 3.1 (RED):** Create `test/v40_phase3_edit_delete_entities_test.dart` testing:
  1. Deleting an expense transaction restores exact Cash wallet balance and keeps `verifyLedgerIntegrity() == true`.
  2. Editing a transaction's amount from `10,000 IQD` to `25,000 IQD` adjusts wallet balance by exact delta `-15,000 IQD` with zero-sum postings.
  3. Editing a budget's name/limit and deleting a budget restores its `assignedCents` to `availableToAssignCents`.
  4. Renaming a wallet persists cleanly; deleting the only asset wallet or a non-zero balance wallet returns `success: false` with a clear guidance message; deleting a `0`-balance secondary wallet succeeds.
  5. Widget test tapping a transaction row opens `TransactionDetailSheet` cleanly at `360×640 @ 1.2x`.
- [ ] **Step 3.2 (Verify RED):** Run `flutter test test/v40_phase3_edit_delete_entities_test.dart` → expect FAIL.
- [ ] **Step 3.3 (GREEN):** Implement SQLite CRUD, atomic repository methods, `TransactionDetailSheet`, and Budget/Wallet edit/delete menus.
- [ ] **Step 3.4 (Verify GREEN + Browser Gate #2):** Run `flutter analyze`, `flutter test --concurrency=1`, rebuild `build/web`, and verify Edit/Delete flows live on `http://localhost:8095`.

---

## Phase 4: Working Change 6-Digit Master PIN & Forgot-PIN 12-Word Recovery

**Skills Invoked:** `security-auditor`, `test-driven-development`, `ui-ux-pro-max`, `verification-before-completion`

**Files:**
- Modify: `lib/core/security/hardware_vault_service.dart` (add `changeProfilePin({required String profileId, required String currentPin, required String newPin})` and `recoverProfilePinWithMnemonic({required String profileId, required String mnemonic, required String newPin})` using fresh 256-bit salt, PBKDF2-HMAC-SHA256, constant-time check, and lockout enforcement)
- Modify: `lib/core/storage/database_helper.dart` (add `updateProfilePinSalt(String profileId, String newSalt)`)
- Create: `lib/features/settings/presentation/change_pin_dialog.dart` (clean 3-field dialog: Current 6-digit PIN → New 6-digit PIN → Confirm New PIN, numeric validation, inline errors, haptic feedback)
- Modify: `lib/features/settings/presentation/settings_screen.dart` (replace the stub snackbar on `Change 6-Digit Master PIN` with `ChangePinDialog`)
- Modify: `lib/features/auth/presentation/pin_screen.dart` (add subtle `"Forgot PIN? Recover with 12-Word Phrase"` button opening a seed-verified PIN reset dialog so locked-out users can genuinely recover their vault!)
- Test: `test/v40_phase4_master_pin_recovery_test.dart`

**Interfaces:**
- Produces on `HardwareVaultService`:
  - `Future<({bool success, String message})> changeProfilePin({required String profileId, required String currentPin, required String newPin})`
  - `Future<({bool success, String message})> recoverProfilePinWithMnemonic({required String profileId, required String mnemonic, required String newPin})`

### Phase 4 Steps
- [ ] **Step 4.1 (RED):** Create `test/v40_phase4_master_pin_recovery_test.dart` testing:
  1. `changeProfilePin` rejects wrong current PIN, rejects non-6-digit new PIN, enforces lockout after 5 failed attempts, and on valid input rotates salt + invalidates old PIN + accepts new PIN.
  2. `recoverProfilePinWithMnemonic` rejects wrong 12-word phrase and resets PIN cleanly on exact mnemonic match (case-insensitive / trimmed whitespace).
  3. Tapping `Change 6-Digit Master PIN` in `SettingsScreen` opens `ChangePinDialog` (no stub snackbar), and `PinAuthScreen` exposes `"Forgot PIN?"`.
- [ ] **Step 4.2 (Verify RED):** Run `flutter test test/v40_phase4_master_pin_recovery_test.dart` → expect FAIL.
- [ ] **Step 4.3 (GREEN):** Implement `changeProfilePin`, `recoverProfilePinWithMnemonic`, `ChangePinDialog`, Settings wiring, and Lock Screen recovery dialog.
- [ ] **Step 4.4 (Verify GREEN + Browser Gate #3):** Run `flutter analyze`, `flutter test --concurrency=1`, rebuild `build/web`, and verify Change PIN & Lock Screen recovery live on `http://localhost:8095`.

---

## Phase 5: Complete Passphrase `.cashio` Backup/Restore & Honest Google Drive E2EE Sync

**Skills Invoked:** `security-auditor`, `test-driven-development`, `ui-ux-pro-max`, `verification-before-completion`

**Files:**
- Modify: `lib/core/backup/cashio_backup_manager.dart` (upgrade format to `cashio_vault_v2` backwards-compatible with `v1`: include `profiles`, `accounts`, `transactions`, `postings`, `envelopes`, `savings_goals`, `recurring_transactions`, `crdt_events`; add bytes-level `exportEncryptedBackupBytes(...)` and `importEncryptedBackupBytes(...)` so backup/restore works identically on Android, iOS, Desktop, AND Web; reload `VaultRepository.instance.loadPersistentVault(profileId)` after restore; list local saved `.cashio` backups via `listLocalBackups()`)
- Create: `lib/features/settings/presentation/backup_restore_sheet.dart` (clean unified **Encrypted Backup & Restore** sheet: user-chosen strong passphrase—never hardcoded—export to `.cashio` file or copy/save armored Base64 bundle, and **Restore from `.cashio` Backup** picking from saved backups or pasting/selecting a `.cashio` file + entering passphrase)
- Modify: `lib/core/sync/google_drive_service.dart` (introduce pluggable `CloudSyncTransport` interface; ship real Google Drive `appDataFolder` HTTPS REST transport activated when an OAuth access token / Google Sign-In client ID is configured, and honestly report `"Local E2EE Staging Mode — Configure Google OAuth Client ID to enable cloud upload"` instead of pretending a simulated delay uploaded to Google Drive)
- Modify: `lib/features/settings/presentation/settings_screen.dart` (replace hardcoded-password export tile with `BackupRestoreSheet` + add explicit **Restore Encrypted Backup (`.cashio`)** action + honest Drive Sync subtitle)
- Test: `test/v40_phase5_backup_restore_sync_test.dart`

**Interfaces:**
- Produces on `CashIOBackupManager`:
  - `Future<Uint8List> exportEncryptedBackupBytes({required String profileId, required String backupPassword})`
  - `Future<({bool success, String message, String? restoredProfileId})> importEncryptedBackupBytes({required Uint8List encryptedBytes, required String backupPassword})`
  - `Future<List<File>> listLocalBackups()`

### Phase 5 Steps
- [ ] **Step 5.1 (RED):** Create `test/v40_phase5_backup_restore_sync_test.dart` testing:
  1. Round-trip `exportEncryptedBackupBytes` → wipe/mutate vault → `importEncryptedBackupBytes` with correct user passphrase restores accounts, transactions, budgets, savings goals, and recurring schedules 100% intact.
  2. Wrong passphrase or 1-byte tampered ciphertext returns `success: false` with zero database mutation.
  3. `GoogleDriveService` reports honest local-staging status when OAuth is not configured, and executes real `CloudSyncTransport.upload/download` when a transport is supplied.
- [ ] **Step 5.2 (Verify RED):** Run `flutter test test/v40_phase5_backup_restore_sync_test.dart` → expect FAIL.
- [ ] **Step 5.3 (GREEN):** Implement v2 backup/restore bytes + file API, `BackupRestoreSheet`, honest `GoogleDriveService` transport abstraction, and Settings wiring.
- [ ] **Step 5.4 (Verify GREEN + Browser Gate #4):** Run `flutter analyze`, `flutter test --concurrency=1`, rebuild `build/web`, and verify Backup & Restore UI live on `http://localhost:8095`.

---

## Phase 6: Custom Circle-and-Dot App Launcher Icon (All Platforms) & `v4.0.0` Permanent Release

**Skills Invoked:** `ui-ux-pro-max`, `verification-before-completion`

**Files:**
- Create: `scripts/generate_cashio_icons.py` (deterministic vector/high-DPI icon renderer drawing Cash-IO's exact circle-with-dot `VaultOMark` emblem on Obsidian `#0B0F17` with soft `#9D8DF1` radial glow, `#9D8DF1` 270° main arc, `#C4B5FD` 60° highlight arc, and luminous `#C4B5FD` center dot)
- Replace / Create Android Icons:
  - `android/app/src/main/res/mipmap-mdpi/ic_launcher.png` (48×48)
  - `android/app/src/main/res/mipmap-hdpi/ic_launcher.png` (72×72)
  - `android/app/src/main/res/mipmap-xhdpi/ic_launcher.png` (96×96)
  - `android/app/src/main/res/mipmap-xxhdpi/ic_launcher.png` (144×144)
  - `android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png` (192×192)
  - `android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml` (Android Adaptive Icon pointing to `#0B0F17` background + crisp vector `drawable/ic_launcher_foreground.xml` circle-with-dot!)
  - `android/app/src/main/res/drawable/ic_launcher_foreground.xml`
- Replace iOS Icons:
  - All PNGs in `ios/Runner/Assets.xcassets/AppIcon.appiconset/` (20px–1024px)
- Replace Web PWA Icons & Favicon:
  - `web/favicon.png`, `web/icons/Icon-192.png`, `web/icons/Icon-512.png`, `web/icons/Icon-maskable-192.png`, `web/icons/Icon-maskable-512.png`, plus `web/manifest.json` theme/background colors (`#0B0F17`)
- Modify: `pubspec.yaml` & `lib/core/services/update_receiver_service.dart` (bump version to `4.0.0+40000`)

### Phase 6 Steps
- [ ] **Step 6.1:** Write `scripts/generate_cashio_icons.py` and run it to generate all Android, iOS, and Web icons + `ic_launcher_foreground.xml` adaptive vector drawable; visually inspect the rendered `512×512` icon via `read_file` to verify crisp geometry and Lavender Obsidian color accuracy.
- [ ] **Step 6.2:** Update `web/manifest.json` (`theme_color: "#0B0F17"`, `background_color: "#0B0F17"`), `pubspec.yaml` (`4.0.0+40000`), and `UpdateReceiverService.compiledVersion` (`'4.0.0'`, `40000`).
- [ ] **Step 6.3 (Final Full Verification Gate):**
  - Run `flutter analyze --fatal-infos --fatal-warnings` (0 issues).
  - Run full test suite `flutter test --concurrency=1` (all existing + all new Phase 1–5 tests 100% green).
  - Rebuild `build/web --release --no-web-resources-cdn --no-tree-shake-icons` + copy WASM/SW files.
  - Visually verify the finished Cash-IO `v4.0.0` (including browser tab favicon + all new flows) live on `http://localhost:8095`.
- [ ] **Step 6.4 (Ship `v4.0.0`):** Commit, push `main`, and tag `v4.0.0` so GitHub Actions publishes the permanent signed `v4.0.0` Android APK (with new circle-and-dot launcher icon + Lavender Obsidian splash + Shorebird base release), iOS IPA, and Vercel Web PWA!
