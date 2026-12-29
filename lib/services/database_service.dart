import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/profile.dart';
import '../models/split_history.dart';
import '../models/group_split.dart';
import '../models/group_split_transaction.dart';

class DatabaseService {
  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB();
    return _database!;
  }

  Future<Database> _initDB() async {
    final path = join(await getDatabasesPath(), 'bill_split.db');
    return await openDatabase(
      path,
      version: 2,
      onCreate: (db, version) async {
        await _createTablesV1(db);
        await _createTablesV2(db);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await _createTablesV2(db);
        }
      },
    );
  }

  Future<void> _createTablesV1(Database db) async {
    await db.execute('''
      CREATE TABLE profiles(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        members TEXT NOT NULL,
        isFavorite INTEGER NOT NULL DEFAULT 0,
        createdAt INTEGER NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE split_history(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        groupName TEXT NOT NULL,
        members TEXT NOT NULL,
        subtotal REAL NOT NULL,
        tax REAL NOT NULL,
        tipAmount REAL NOT NULL,
        tipPercentage REAL NOT NULL,
        total REAL NOT NULL,
        personTotals TEXT NOT NULL,
        timestamp INTEGER NOT NULL,
        receiptImagePath TEXT,
        itemsJson TEXT
      )
    ''');
  }

  Future<void> _createTablesV2(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS group_splits(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        profileId INTEGER NOT NULL,
        createdAt INTEGER NOT NULL,
        updatedAt INTEGER NOT NULL,
        FOREIGN KEY (profileId) REFERENCES profiles(id) ON DELETE CASCADE
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS group_split_transactions(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        groupSplitId INTEGER NOT NULL,
        description TEXT NOT NULL,
        totalAmount REAL NOT NULL,
        payerPersonName TEXT NOT NULL,
        createdAt INTEGER NOT NULL,
        sourceType TEXT NOT NULL DEFAULT 'MANUAL',
        sourceId INTEGER,
        FOREIGN KEY (groupSplitId) REFERENCES group_splits(id) ON DELETE CASCADE
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS group_split_transaction_shares(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        transactionId INTEGER NOT NULL,
        personName TEXT NOT NULL,
        owedAmount REAL NOT NULL,
        paidAmount REAL NOT NULL DEFAULT 0,
        FOREIGN KEY (transactionId) REFERENCES group_split_transactions(id) ON DELETE CASCADE
      )
    ''');
  }

  // Profile CRUD
  Future<int> insertProfile(Profile profile) async {
    final db = await database;
    return await db.insert('profiles', profile.toMap());
  }

  Future<List<Profile>> getProfiles() async {
    final db = await database;
    final maps = await db.query('profiles', orderBy: 'isFavorite DESC, createdAt DESC');
    return maps.map((m) => Profile.fromMap(m)).toList();
  }

  Future<void> updateProfile(Profile profile) async {
    final db = await database;
    await db.update('profiles', profile.toMap(),
        where: 'id = ?', whereArgs: [profile.id]);
  }

  Future<Profile?> getProfile(int id) async {
    final db = await database;
    final maps = await db.query('profiles', where: 'id = ?', whereArgs: [id]);
    if (maps.isEmpty) return null;
    return Profile.fromMap(maps.first);
  }

  Future<void> deleteProfile(int id) async {
    final db = await database;
    await db.delete('profiles', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> toggleFavorite(int id, bool isFavorite) async {
    final db = await database;
    await db.update('profiles', {'isFavorite': isFavorite ? 1 : 0},
        where: 'id = ?', whereArgs: [id]);
  }

  // History CRUD
  Future<int> insertHistory(SplitHistory history) async {
    final db = await database;
    return await db.insert('split_history', history.toMap());
  }

  Future<List<SplitHistory>> getHistory() async {
    final db = await database;
    final maps = await db.query('split_history', orderBy: 'timestamp DESC');
    return maps.map((m) => SplitHistory.fromMap(m)).toList();
  }

  Future<void> updateHistory(SplitHistory history) async {
    final db = await database;
    await db.update('split_history', history.toMap(),
        where: 'id = ?', whereArgs: [history.id]);
  }

  Future<void> deleteHistory(int id) async {
    final db = await database;
    await db.delete('split_history', where: 'id = ?', whereArgs: [id]);
  }

  // GroupSplit CRUD
  Future<int> insertGroupSplit(GroupSplit groupSplit) async {
    final db = await database;
    return await db.insert('group_splits', groupSplit.toMap());
  }

  Future<List<GroupSplit>> getGroupSplits() async {
    final db = await database;
    final maps = await db.query('group_splits', orderBy: 'updatedAt DESC');
    return maps.map((m) => GroupSplit.fromMap(m)).toList();
  }

  Future<GroupSplit?> getGroupSplit(int id) async {
    final db = await database;
    final maps = await db.query('group_splits', where: 'id = ?', whereArgs: [id]);
    if (maps.isEmpty) return null;
    return GroupSplit.fromMap(maps.first);
  }

  Future<void> updateGroupSplit(GroupSplit groupSplit) async {
    final db = await database;
    await db.update('group_splits', groupSplit.toMap(),
        where: 'id = ?', whereArgs: [groupSplit.id]);
  }

  Future<void> deleteGroupSplit(int id) async {
    final db = await database;
    final transactions = await getGroupSplitTransactions(id);
    for (final t in transactions) {
      if (t.id != null) {
        await db.delete('group_split_transaction_shares',
            where: 'transactionId = ?', whereArgs: [t.id]);
      }
    }
    await db.delete('group_split_transactions',
        where: 'groupSplitId = ?', whereArgs: [id]);
    await db.delete('group_splits', where: 'id = ?', whereArgs: [id]);
  }

  // GroupSplitTransaction CRUD
  Future<int> insertGroupSplitTransaction(GroupSplitTransaction transaction) async {
    final db = await database;
    final txnId = await db.insert('group_split_transactions', transaction.toMap());

    for (final share in transaction.shares) {
      final shareMap = share.toMap();
      shareMap['transactionId'] = txnId;
      await db.insert('group_split_transaction_shares', shareMap);
    }

    await db.update(
      'group_splits',
      {'updatedAt': DateTime.now().millisecondsSinceEpoch},
      where: 'id = ?',
      whereArgs: [transaction.groupSplitId],
    );

    return txnId;
  }

  Future<List<GroupSplitTransaction>> getGroupSplitTransactions(int groupSplitId) async {
    final db = await database;
    final txnMaps = await db.query('group_split_transactions',
        where: 'groupSplitId = ?', whereArgs: [groupSplitId], orderBy: 'createdAt DESC');

    final transactions = <GroupSplitTransaction>[];
    for (final txnMap in txnMaps) {
      final txnId = txnMap['id'] as int;
      final shareMaps = await db.query('group_split_transaction_shares',
          where: 'transactionId = ?', whereArgs: [txnId]);
      final shares = shareMaps.map((m) => GroupSplitTransactionShare.fromMap(m)).toList();
      transactions.add(GroupSplitTransaction.fromMap(txnMap, shares: shares));
    }

    return transactions;
  }

  Future<void> deleteGroupSplitTransaction(int transactionId, int groupSplitId) async {
    final db = await database;
    await db.delete('group_split_transaction_shares',
        where: 'transactionId = ?', whereArgs: [transactionId]);
    await db.delete('group_split_transactions',
        where: 'id = ?', whereArgs: [transactionId]);

    await db.update(
      'group_splits',
      {'updatedAt': DateTime.now().millisecondsSinceEpoch},
      where: 'id = ?',
      whereArgs: [groupSplitId],
    );
  }
}
