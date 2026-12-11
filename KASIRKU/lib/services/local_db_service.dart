import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:kasirku/models/product_model.dart';
import 'package:kasirku/models/transaction_model.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// Offline-first SQLite persistence layer for KASIRKU.
/// Isolates local `products` and `transactions` into per-account database files
/// (`kasirku_<uid>.db`) so switching warung accounts never mixes local data.
class LocalDbService extends GetxService {
  static const int _dbVersion = 1;

  static const String productsTable = 'products';
  static const String transactionsTable = 'transactions';

  Database? _database;
  String? _activeUid;

  String? get activeUid => _activeUid;

  bool get isInitialized => _database != null && _database!.isOpen;

  static String _dbFileNameForUid(String uid) {
    final sanitized = uid.trim().replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    return 'kasirku_$sanitized.db';
  }

  /// Opens the SQLite database scoped to [uid] (`kasirku_<sanitizedUid>.db`).
  /// When [uid] is null or blank (logged out / test env), closes any open DB
  /// and leaves [_activeUid] null without opening a shared database file.
  Future<LocalDbService> init({String? uid}) async {
    final normalizedUid = uid?.trim();
    if (normalizedUid == null || normalizedUid.isEmpty) {
      await close();
      _activeUid = null;
      return this;
    }

    if (isInitialized && _activeUid == normalizedUid) {
      return this;
    }

    if (isInitialized && _activeUid != normalizedUid) {
      await close();
    }

    try {
      final dbPath = await getDatabasesPath();
      final fullPath = p.join(dbPath, _dbFileNameForUid(normalizedUid));
      _database = await openDatabase(
        fullPath,
        version: _dbVersion,
        onCreate: _onCreate,
      );
      _activeUid = normalizedUid;
    } catch (e) {
      debugPrint('LocalDbService init warning: $e');
      _activeUid = null;
    }
    return this;
  }

  /// Switches the active SQLite connection to [uid] (or closes it on logout).
  Future<void> switchUser(String? uid) async {
    final normalizedUid = uid?.trim();
    final targetUid =
        (normalizedUid == null || normalizedUid.isEmpty) ? null : normalizedUid;

    if (targetUid == null && _activeUid == null && !isInitialized) {
      return;
    }
    if (targetUid != null && _activeUid == targetUid && isInitialized) {
      return;
    }

    await close();
    await init(uid: targetUid);
  }

  Future<Database> get database async {
    if (!isInitialized && _activeUid != null) {
      await init(uid: _activeUid);
    }
    final db = _database;
    if (db == null || _activeUid == null) {
      throw StateError(
        'Database lokal SQLite belum diinisialisasi untuk akun aktif.',
      );
    }
    return db;
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $productsTable (
        id TEXT PRIMARY KEY,
        barcode TEXT NOT NULL,
        nama TEXT NOT NULL,
        kategori TEXT NOT NULL,
        harga INTEGER NOT NULL,
        stok INTEGER NOT NULL,
        minStok INTEGER NOT NULL DEFAULT 5,
        imageUrl TEXT,
        updatedAt TEXT NOT NULL
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_products_barcode ON $productsTable (barcode)',
    );
    await db.execute(
      'CREATE INDEX idx_products_kategori ON $productsTable (kategori)',
    );

    await db.execute('''
      CREATE TABLE $transactionsTable (
        id TEXT PRIMARY KEY,
        invoiceCode TEXT NOT NULL,
        items TEXT NOT NULL,
        total INTEGER NOT NULL,
        bayar INTEGER NOT NULL,
        kembalian INTEGER NOT NULL,
        tanggal TEXT NOT NULL,
        isSynced INTEGER NOT NULL DEFAULT 0
      )
    ''');

    await db.execute(
      'CREATE INDEX idx_transactions_tanggal ON $transactionsTable (tanggal)',
    );
    await db.execute(
      'CREATE INDEX idx_transactions_synced ON $transactionsTable (isSynced)',
    );
  }

  // ---------------------------------------------------------------------------
  // Products CRUD
  // ---------------------------------------------------------------------------

  Future<void> insertProduct(ProductModel product) async {
    final db = await database;
    await db.insert(
      productsTable,
      product.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> upsertProducts(List<ProductModel> products) async {
    if (products.isEmpty) return;
    final db = await database;
    await db.transaction((txn) async {
      final batch = txn.batch();
      for (final product in products) {
        batch.insert(
          productsTable,
          product.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    });
  }

  /// Replaces the entire local product cache atomically (e.g. after Firestore sync).
  Future<void> replaceAllProducts(List<ProductModel> products) async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete(productsTable);
      final batch = txn.batch();
      for (final product in products) {
        batch.insert(
          productsTable,
          product.toMap(),
          conflictAlgorithm: ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    });
  }

  Future<List<ProductModel>> getAllProducts() async {
    final db = await database;
    final rows = await db.query(
      productsTable,
      orderBy: 'nama COLLATE NOCASE ASC',
    );
    return rows.map(ProductModel.fromMap).toList();
  }

  Future<ProductModel?> getProductById(String id) async {
    final db = await database;
    final rows = await db.query(
      productsTable,
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return ProductModel.fromMap(rows.first);
  }

  Future<ProductModel?> getProductByBarcode(String barcode) async {
    final trimmed = barcode.trim();
    if (trimmed.isEmpty) return null;
    final db = await database;
    final rows = await db.query(
      productsTable,
      where: 'barcode = ?',
      whereArgs: [trimmed],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return ProductModel.fromMap(rows.first);
  }

  Future<List<ProductModel>> getLowStockProducts() async {
    final db = await database;
    final rows = await db.query(
      productsTable,
      where: 'stok <= minStok',
      orderBy: 'stok ASC, nama COLLATE NOCASE ASC',
    );
    return rows.map(ProductModel.fromMap).toList();
  }

  Future<int> updateProduct(ProductModel product) async {
    final db = await database;
    return db.update(
      productsTable,
      product.toMap(),
      where: 'id = ?',
      whereArgs: [product.id],
    );
  }

  Future<int> updateProductStock(String productId, int newStock) async {
    final db = await database;
    final clamped = newStock < 0 ? 0 : newStock;
    return db.update(
      productsTable,
      {
        'stok': clamped,
        'updatedAt': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [productId],
    );
  }

  Future<int> deleteProduct(String id) async {
    final db = await database;
    return db.delete(
      productsTable,
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ---------------------------------------------------------------------------
  // Transactions CRUD & Offline Sync Queue
  // ---------------------------------------------------------------------------

  Future<void> insertTransaction(TransactionModel transaction) async {
    final db = await database;
    final normalized = transaction.copyWith(
      tanggal: transaction.tanggal.toLocal(),
    );
    await db.insert(
      transactionsTable,
      normalized.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<List<TransactionModel>> getAllTransactions() async {
    final db = await database;
    final rows = await db.query(
      transactionsTable,
      orderBy: 'tanggal DESC',
    );
    return rows.map(TransactionModel.fromMap).toList();
  }

  /// Returns all local transactions recorded on the calendar day of [date].
  Future<List<TransactionModel>> getTransactionsByDate(DateTime date) async {
    final local = date.toLocal();
    final startOfDay = DateTime(local.year, local.month, local.day);
    final endOfDay = DateTime(
      local.year,
      local.month,
      local.day,
      23,
      59,
      59,
      999,
    );
    return getTransactionsByDateRange(startOfDay, endOfDay);
  }

  Future<List<TransactionModel>> getTransactionsByDateRange(
    DateTime start,
    DateTime end,
  ) async {
    final db = await database;
    final rows = await db.query(
      transactionsTable,
      where: 'tanggal >= ? AND tanggal <= ?',
      whereArgs: [
        start.toLocal().toIso8601String(),
        end.toLocal().toIso8601String(),
      ],
      orderBy: 'tanggal DESC',
    );
    return rows.map(TransactionModel.fromMap).toList();
  }

  /// Returns all offline transactions waiting to be uploaded (`isSynced = 0`).
  Future<List<TransactionModel>> getUnsyncedTransactions() async {
    final db = await database;
    final rows = await db.query(
      transactionsTable,
      where: 'isSynced = ?',
      whereArgs: [0],
      orderBy: 'tanggal ASC',
    );
    return rows.map(TransactionModel.fromMap).toList();
  }

  Future<int> markTransactionSynced(String id) async {
    final db = await database;
    return db.update(
      transactionsTable,
      {'isSynced': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> markTransactionsSynced(List<String> ids) async {
    if (ids.isEmpty) return;
    final db = await database;
    await db.transaction((txn) async {
      final batch = txn.batch();
      for (final id in ids) {
        batch.update(
          transactionsTable,
          {'isSynced': 1},
          where: 'id = ?',
          whereArgs: [id],
        );
      }
      await batch.commit(noResult: true);
    });
  }

  Future<int> getTransactionCountForDate(DateTime date) async {
    final list = await getTransactionsByDate(date);
    return list.length;
  }

  Future<void> clearAllData() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete(productsTable);
      await txn.delete(transactionsTable);
    });
  }

  Future<void> close() async {
    if (_database != null && _database!.isOpen) {
      await _database!.close();
    }
    _database = null;
    _activeUid = null;
  }

  @override
  void onClose() {
    close();
    super.onClose();
  }
}
