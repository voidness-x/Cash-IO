import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import '../storage/database_helper.dart';
import '../storage/vault_repository.dart';
import '../sync/e2ee_packager.dart';

class CashIOBackupManager {
  static final CashIOBackupManager instance = CashIOBackupManager._init();
  CashIOBackupManager._init();

  static const String currentFormatVersion = 'cashio_vault_v2';
  static const String armoredPrefix = 'CASHIO-E2EE-V2:';

  /// Compiles a complete, self-contained encrypted backup payload in memory (`Uint8List`)
  /// using the user-supplied passphrase with authenticated AES/HMAC E2EE packaging.
  Future<Uint8List> exportEncryptedBackupBytes({
    required String profileId,
    required String backupPassword,
  }) async {
    if (backupPassword.trim().length < 6) {
      throw ArgumentError('Backup passphrase must be at least 6 characters.');
    }

    Map<String, dynamic>? profileRow;
    List<Map<String, dynamic>> accounts = const [];
    List<Map<String, dynamic>> transactions = const [];
    List<Map<String, dynamic>> postings = const [];
    List<Map<String, dynamic>> envelopes = const [];
    List<Map<String, dynamic>> savingsGoals = const [];
    List<Map<String, dynamic>> recurring = const [];
    List<Map<String, dynamic>> crdtEvents = const [];

    try {
      final db = await DatabaseHelper.instance.database;
      final profiles = await db.query('profiles', where: 'id = ?', whereArgs: [profileId], limit: 1);
      if (profiles.isNotEmpty) {
        profileRow = Map<String, dynamic>.from(profiles.first);
      }
      accounts = await db.query('accounts', where: 'profile_id = ?', whereArgs: [profileId]);
      transactions = await db.query('transactions', where: 'profile_id = ?', whereArgs: [profileId]);
      postings = await db.rawQuery('''
        SELECT p.* FROM postings p
        JOIN transactions t ON p.transaction_id = t.id
        WHERE t.profile_id = ?
      ''', [profileId]);
      envelopes = await db.query('envelopes', where: 'profile_id = ?', whereArgs: [profileId]);
      savingsGoals = await db.query('savings_goals', where: 'profile_id = ?', whereArgs: [profileId]);
      recurring = await db.query('recurring_transactions', where: 'profile_id = ?', whereArgs: [profileId]);
      crdtEvents = await db.query('crdt_events', where: 'profile_id = ?', whereArgs: [profileId]);
    } catch (_) {
      // Fallback to in-memory repository state (e.g. restricted web sandbox)
    }

    // If SQLite had no rows for this active profile, serialize from live VaultRepository state
    final repo = VaultRepository.instance;
    if (accounts.isEmpty && repo.profileId == profileId && repo.accounts.isNotEmpty) {
      profileRow ??= {
        'id': profileId,
        'name': repo.profileName,
        'currency': repo.baseCurrency,
        'pin_salt': 'restored_salt',
        'recovery_seed_hash': 'restored_seed_hash',
        'created_at': DateTime.now().millisecondsSinceEpoch,
      };
      accounts = repo.accounts
          .map((a) => {
                'id': a.id,
                'profile_id': profileId,
                'name': a.name,
                'type': a.type.name,
                'currency': a.currency,
                'balance_cents': a.balanceCents,
                'icon_code': a.icon.codePoint,
              })
          .toList();
      transactions = repo.transactions
          .map((t) => {
                'id': t.id,
                'profile_id': profileId,
                'timestamp_ms': t.timestamp.millisecondsSinceEpoch,
                'description': t.description,
                'note': t.note,
                'receipt_paths': t.receiptPaths.join(','),
              })
          .toList();
      postings = [
        for (final t in repo.transactions)
          for (final pItem in t.postings)
            {
              'transaction_id': t.id,
              'account_id': pItem.accountId,
              'amount_cents': pItem.amountCents,
            }
      ];
      envelopes = repo.envelopes
          .map((e) => {
                'id': e.id,
                'profile_id': profileId,
                'name': e.name,
                'assigned_cents': e.assignedCents,
                'spent_cents': e.spentCents,
                'target_cents': e.targetCents,
                'icon_code': e.icon.codePoint,
              })
          .toList();
      savingsGoals = repo.savingsGoals
          .map((g) => {
                'id': g.id,
                'profile_id': profileId,
                'name': g.name,
                'target_amount_cents': g.targetAmountCents,
                'current_balance_cents': g.currentBalanceCents,
                'target_date_ms': g.targetDate.millisecondsSinceEpoch,
                'is_locked': g.isLocked ? 1 : 0,
                'icon_code': g.icon.codePoint,
                'account_id': g.accountId,
                'note': g.note,
                'is_purchased': g.isPurchased ? 1 : 0,
              })
          .toList();
      recurring = repo.recurringTransactions
          .map((r) => {
                'id': r.id,
                'profile_id': profileId,
                'title': r.title,
                'amount_cents': r.amountCents,
                'source_account_id': r.sourceAccountId,
                'destination_account_id': r.destinationAccountId,
                'interval': r.interval.name,
                'next_due_date_ms': r.nextDueDate.millisecondsSinceEpoch,
                'is_expense': r.isExpense ? 1 : 0,
                'auto_post': r.autoPost ? 1 : 0,
                'is_active': r.isActive ? 1 : 0,
                'icon_code': r.icon.codePoint,
              })
          .toList();
    }

    final backupPayload = {
      'format': currentFormatVersion,
      'profile_id': profileId,
      'profile': profileRow,
      'exported_at': DateTime.now().toIso8601String(),
      'accounts': accounts,
      'transactions': transactions,
      'postings': postings,
      'envelopes': envelopes,
      'savings_goals': savingsGoals,
      'recurring_transactions': recurring,
      'crdt_events': crdtEvents,
    };

    final jsonStr = jsonEncode(backupPayload);
    return E2eePackager.instance.encryptPayload(
      plaintextJson: jsonStr,
      vaultKeyHash: backupPassword,
    );
  }

  /// Exports an ASCII-armored encrypted backup string (`CASHIO-E2EE-V2:...`) that works
  /// identically on Web, Android, iOS, and Desktop for clipboard/file transfer.
  Future<String> exportArmoredBackupString({
    required String profileId,
    required String backupPassword,
  }) async {
    final bytes = await exportEncryptedBackupBytes(
      profileId: profileId,
      backupPassword: backupPassword,
    );
    return '$armoredPrefix${base64Encode(bytes)}';
  }

  /// Compiles and writes an encrypted `.cashio` backup file in the app documents directory.
  Future<File> exportEncryptedBackup({
    required String profileId,
    required String backupPassword,
  }) async {
    final encryptedBundle = await exportEncryptedBackupBytes(
      profileId: profileId,
      backupPassword: backupPassword,
    );

    final docs = await getApplicationDocumentsDirectory();
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final file = File(p.join(docs.path, 'cashio_backup_$timestamp.cashio'));
    await file.writeAsBytes(encryptedBundle, flush: true);
    return file;
  }

  /// Lists saved local `.cashio` backup files in the app documents directory (newest first).
  Future<List<File>> listLocalBackups() async {
    if (kIsWeb) return const [];
    try {
      final docs = await getApplicationDocumentsDirectory();
      final files = docs
          .listSync()
          .whereType<File>()
          .where((f) => f.path.toLowerCase().endsWith('.cashio'))
          .toList();
      files.sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));
      return files;
    } catch (_) {
      return const [];
    }
  }

  /// Verifies, decrypts, and atomically restores an encrypted `.cashio` byte bundle
  /// (`cashio_vault_v1` or `cashio_vault_v2`) into SQLite and reloads `VaultRepository`.
  Future<({bool success, String message, String? profileId})> importEncryptedBackupBytes({
    required Uint8List encryptedBytes,
    required String backupPassword,
  }) async {
    try {
      if (encryptedBytes.isEmpty || backupPassword.trim().isEmpty) {
        return (success: false, message: 'Backup data and passphrase are required.', profileId: null);
      }

      final decryptedJson = E2eePackager.instance.decryptPayload(
        encryptedData: encryptedBytes,
        vaultKeyHash: backupPassword,
      );

      if (decryptedJson == null) {
        return (
          success: false,
          message: 'Decryption failed. Check your passphrase or verify the backup is not corrupted.',
          profileId: null,
        );
      }

      final decoded = jsonDecode(decryptedJson);
      if (decoded is! Map<String, dynamic>) {
        return (success: false, message: 'Invalid backup archive structure.', profileId: null);
      }

      final format = decoded['format'] as String?;
      if (format != 'cashio_vault_v1' && format != currentFormatVersion) {
        return (success: false, message: 'Unsupported backup format: $format', profileId: null);
      }

      final restoredProfileId = (decoded['profile_id'] as String?)?.trim();
      if (restoredProfileId == null || restoredProfileId.isEmpty) {
        return (success: false, message: 'Backup archive is missing profile metadata.', profileId: null);
      }

      final db = await DatabaseHelper.instance.database;

      await db.transaction((txn) async {
        // Restore profile metadata first (ensures foreign keys and profile listing work)
        final rawProfile = decoded['profile'];
        if (rawProfile is Map) {
          await txn.insert(
            'profiles',
            Map<String, dynamic>.from(rawProfile),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        } else {
          final existing = await txn.query('profiles', where: 'id = ?', whereArgs: [restoredProfileId]);
          if (existing.isEmpty) {
            await txn.insert(
              'profiles',
              {
                'id': restoredProfileId,
                'name': 'Restored Vault',
                'currency': 'IQD',
                'pin_salt': 'restored_salt',
                'recovery_seed_hash': 'restored_seed_hash',
                'created_at': DateTime.now().millisecondsSinceEpoch,
              },
              conflictAlgorithm: ConflictAlgorithm.replace,
            );
          }
        }

        // Clear previous rows for this profile so restore is exact and idempotent
        await txn.rawDelete(
          'DELETE FROM postings WHERE transaction_id IN (SELECT id FROM transactions WHERE profile_id = ?)',
          [restoredProfileId],
        );
        await txn.delete('transactions', where: 'profile_id = ?', whereArgs: [restoredProfileId]);
        await txn.delete('accounts', where: 'profile_id = ?', whereArgs: [restoredProfileId]);
        await txn.delete('envelopes', where: 'profile_id = ?', whereArgs: [restoredProfileId]);
        await txn.delete('savings_goals', where: 'profile_id = ?', whereArgs: [restoredProfileId]);
        await txn.delete('recurring_transactions', where: 'profile_id = ?', whereArgs: [restoredProfileId]);
        await txn.delete('crdt_events', where: 'profile_id = ?', whereArgs: [restoredProfileId]);

        for (final acc in (decoded['accounts'] as List<dynamic>? ?? const [])) {
          await txn.insert(
            'accounts',
            Map<String, dynamic>.from(acc as Map),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }

        for (final tx in (decoded['transactions'] as List<dynamic>? ?? const [])) {
          await txn.insert(
            'transactions',
            Map<String, dynamic>.from(tx as Map),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }

        for (final posting in (decoded['postings'] as List<dynamic>? ?? const [])) {
          final map = Map<String, dynamic>.from(posting as Map);
          map.remove('id'); // Let AUTOINCREMENT assign fresh row IDs cleanly
          await txn.insert('postings', map, conflictAlgorithm: ConflictAlgorithm.replace);
        }

        for (final env in (decoded['envelopes'] as List<dynamic>? ?? const [])) {
          final map = Map<String, dynamic>.from(env as Map);
          map.putIfAbsent('icon_code', () => 0);
          await txn.insert('envelopes', map, conflictAlgorithm: ConflictAlgorithm.replace);
        }

        for (final goal in (decoded['savings_goals'] as List<dynamic>? ?? const [])) {
          await txn.insert(
            'savings_goals',
            Map<String, dynamic>.from(goal as Map),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }

        for (final rec in (decoded['recurring_transactions'] as List<dynamic>? ?? const [])) {
          await txn.insert(
            'recurring_transactions',
            Map<String, dynamic>.from(rec as Map),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }

        for (final event in (decoded['crdt_events'] as List<dynamic>? ?? const [])) {
          await txn.insert(
            'crdt_events',
            Map<String, dynamic>.from(event as Map),
            conflictAlgorithm: ConflictAlgorithm.replace,
          );
        }
      });

      // Reload live repository immediately from restored SQLite vault
      await VaultRepository.instance.loadPersistentVault(restoredProfileId);

      return (
        success: true,
        message: 'Vault restored successfully (${VaultRepository.instance.transactions.length} transactions, ${VaultRepository.instance.accounts.length} accounts).',
        profileId: restoredProfileId,
      );
    } catch (e) {
      return (success: false, message: 'Restore failed: $e', profileId: null);
    }
  }

  /// Restores from an ASCII-armored `CASHIO-E2EE-V2:<base64>` string.
  Future<({bool success, String message, String? profileId})> importArmoredBackupString({
    required String armoredBundle,
    required String backupPassword,
  }) async {
    try {
      var trimmed = armoredBundle.trim();
      if (trimmed.startsWith(armoredPrefix)) {
        trimmed = trimmed.substring(armoredPrefix.length).trim();
      }
      final bytes = Uint8List.fromList(base64Decode(trimmed));
      return await importEncryptedBackupBytes(
        encryptedBytes: bytes,
        backupPassword: backupPassword,
      );
    } catch (_) {
      return (
        success: false,
        message: 'Invalid armored backup string. Paste the complete CASHIO-E2EE-V2 text.',
        profileId: null,
      );
    }
  }

  /// Restores data from an encrypted `.cashio` backup file on disk.
  Future<bool> importEncryptedBackup({
    required File backupFile,
    required String backupPassword,
  }) async {
    try {
      if (!await backupFile.exists()) return false;
      final encryptedBytes = await backupFile.readAsBytes();
      final res = await importEncryptedBackupBytes(
        encryptedBytes: encryptedBytes,
        backupPassword: backupPassword,
      );
      return res.success;
    } catch (_) {
      return false;
    }
  }
}
