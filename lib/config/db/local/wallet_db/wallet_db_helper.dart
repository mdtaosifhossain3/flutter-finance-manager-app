import 'dart:io';

import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';

import '../../../../models/wallet_model/wallet_models.dart';
import '../../../../services/uid_service.dart';

class WalletDbHelper {
  WalletDbHelper._();

  static final WalletDbHelper getInstance = WalletDbHelper._();

  Database? myDB;
  String? _currentUid;

  String get _uid => UidService.instance.getUidOrThrow();
  String get openingTable => 'wallet_opening_$_uid';
  String get transferTable => 'wallet_transfer_$_uid';

  Future<Database> getDB() async {
    final uid = _uid;

    // If UID changed, close current DB and open new one
    if (_currentUid != uid) {
      await closeDB();
      _currentUid = uid;
    }

    myDB ??= await openDB();
    return myDB!;
  }

  Future<Database> openDB() async {
    final uid = _uid;
    Directory appDir = await getApplicationDocumentsDirectory();
    String dbPath = join(appDir.path, 'wallet_$uid.db');

    return openDatabase(
      dbPath,
      version: 2,
      onUpgrade: (db, oldVersion, newVersion) async {
        // Wallets saved before v2 have no start; WalletProvider fills it in.
        if (oldVersion < 2) {
          await db.execute(
            'ALTER TABLE wallet_opening_$uid ADD COLUMN start_date TEXT',
          );
        }
      },
      onCreate: (db, version) async {
        await db.execute('''CREATE TABLE IF NOT EXISTS wallet_opening_$uid (
          method TEXT PRIMARY KEY,
          opening INTEGER NOT NULL DEFAULT 0,
          start_date TEXT)''');
        await db.execute('''CREATE TABLE IF NOT EXISTS wallet_transfer_$uid (
          id INTEGER PRIMARY KEY AUTOINCREMENT,
          from_method TEXT NOT NULL,
          to_method TEXT NOT NULL,
          amount INTEGER NOT NULL,
          fee INTEGER NOT NULL DEFAULT 0,
          fee_tx_id INTEGER,
          date TEXT NOT NULL,
          note TEXT NOT NULL DEFAULT '')''');
      },
    );
  }

  Future<void> closeDB() async {
    if (myDB != null) {
      await myDB!.close();
      myDB = null;
    }
  }

  Future<Map<String, WalletStart>> getOpenings() async {
    final db = await getDB();
    final rows = await db.query(openingTable);
    return {
      for (final r in rows)
        r['method'] as String: WalletStart(
          r['opening'] as int,
          DateTime.tryParse((r['start_date'] as String?) ?? ''),
        ),
    };
  }

  /// The wallet had [opening] on [since]; entries before it don't count.
  Future<void> setOpening(String method, int opening, DateTime since) async {
    final db = await getDB();
    await db.insert(openingTable, {
      'method': method,
      'opening': opening,
      'start_date': since.toIso8601String(),
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  Future<void> removeWallet(String method) async {
    final db = await getDB();
    await db.delete(openingTable, where: 'method = ?', whereArgs: [method]);
  }

  Future<List<WalletTransfer>> getTransfers() async {
    final db = await getDB();
    final rows = await db.query(transferTable, orderBy: 'date DESC');
    return rows.map(WalletTransfer.fromMap).toList();
  }

  Future<int> addTransfer(WalletTransfer t) async {
    final db = await getDB();
    return db.insert(transferTable, t.toMap());
  }

  Future<void> deleteTransfer(int id) async {
    final db = await getDB();
    await db.delete(transferTable, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> deleteFull() async {
    final db = await getDB();
    await db.delete(openingTable);
    await db.delete(transferTable);
  }
}
