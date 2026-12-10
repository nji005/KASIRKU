import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:kasirku/models/product_model.dart';
import 'package:kasirku/models/transaction_model.dart';
import 'package:kasirku/models/user_model.dart';

/// Domain exception for Firestore operations with clear Indonesian feedback.
class FirestoreFailureException implements Exception {
  const FirestoreFailureException(this.message, {this.code});

  final String message;
  final String? code;

  @override
  String toString() => message;
}

/// Cloud Firestore service handling `users/{uid}/products` and `users/{uid}/transactions`
/// with defensive timeout & offline error handling.
class FirestoreService extends GetxService {
  static const Duration _defaultTimeout = Duration(seconds: 10);

  bool get isFirebaseReady => Firebase.apps.isNotEmpty;

  FirebaseFirestore get _firestore {
    if (!isFirebaseReady) {
      throw const FirestoreFailureException(
        'Firebase belum dikonfigurasi. Data tersimpan lokal di perangkat.',
        code: 'firebase-not-initialized',
      );
    }
    return FirebaseFirestore.instance;
  }

  DocumentReference<Map<String, dynamic>> _userDoc(String uid) =>
      _firestore.collection('users').doc(uid);

  CollectionReference<Map<String, dynamic>> _productsCol(String uid) =>
      _userDoc(uid).collection('products');

  CollectionReference<Map<String, dynamic>> _transactionsCol(String uid) =>
      _userDoc(uid).collection('transactions');

  // ---------------------------------------------------------------------------
  // User Profile
  // ---------------------------------------------------------------------------

  Future<void> saveUserProfile(UserModel user) async {
    return _guard(() async {
      await _userDoc(user.uid)
          .set(user.toJson(), SetOptions(merge: true))
          .timeout(_defaultTimeout);
    });
  }

  Future<UserModel?> getUserProfile(String uid) async {
    return _guard(() async {
      final doc = await _userDoc(uid).get().timeout(_defaultTimeout);
      if (!doc.exists || doc.data() == null) return null;
      return UserModel.fromJson({...doc.data()!, 'uid': uid});
    });
  }

  // ---------------------------------------------------------------------------
  // Products CRUD (`users/{uid}/products`)
  // ---------------------------------------------------------------------------

  Future<List<ProductModel>> getProducts(String uid) async {
    return _guard(() async {
      final snapshot = await _productsCol(uid)
          .orderBy('nama')
          .get()
          .timeout(_defaultTimeout);

      return snapshot.docs
          .map((doc) => ProductModel.fromJson({...doc.data(), 'id': doc.id}))
          .toList();
    });
  }

  Stream<List<ProductModel>> watchProducts(String uid) {
    if (!isFirebaseReady) {
      return const Stream<List<ProductModel>>.empty();
    }
    return _productsCol(uid).orderBy('nama').snapshots().map(
          (snapshot) => snapshot.docs
              .map(
                (doc) => ProductModel.fromJson({...doc.data(), 'id': doc.id}),
              )
              .toList(),
        );
  }

  Future<ProductModel?> getProductById(String uid, String productId) async {
    return _guard(() async {
      final doc =
          await _productsCol(uid).doc(productId).get().timeout(_defaultTimeout);
      if (!doc.exists || doc.data() == null) return null;
      return ProductModel.fromJson({...doc.data()!, 'id': doc.id});
    });
  }

  Future<void> addProduct(String uid, ProductModel product) async {
    return _guard(() async {
      await _productsCol(uid)
          .doc(product.id)
          .set(product.toJson())
          .timeout(_defaultTimeout);
    });
  }

  Future<void> updateProduct(String uid, ProductModel product) async {
    return _guard(() async {
      await _productsCol(uid)
          .doc(product.id)
          .set(product.toJson(), SetOptions(merge: true))
          .timeout(_defaultTimeout);
    });
  }

  Future<void> updateProductStock(
    String uid,
    String productId,
    int newStock,
  ) async {
    return _guard(() async {
      final clamped = newStock < 0 ? 0 : newStock;
      await _productsCol(uid).doc(productId).update({
        'stok': clamped,
        'updatedAt': DateTime.now().toIso8601String(),
      }).timeout(_defaultTimeout);
    });
  }

  Future<void> deleteProduct(String uid, String productId) async {
    return _guard(() async {
      await _productsCol(uid).doc(productId).delete().timeout(_defaultTimeout);
    });
  }

  // ---------------------------------------------------------------------------
  // Transactions (`users/{uid}/transactions`)
  // ---------------------------------------------------------------------------

  Future<void> saveTransaction(
    String uid,
    TransactionModel transaction,
  ) async {
    return _guard(() async {
      final payload = transaction.copyWith(
        tanggal: transaction.tanggal.toLocal(),
        isSynced: true,
      );
      await _transactionsCol(uid)
          .doc(payload.id)
          .set(payload.toJson())
          .timeout(_defaultTimeout);
    });
  }

  Future<List<TransactionModel>> getTransactions(
    String uid, {
    DateTime? startDate,
    DateTime? endDate,
  }) async {
    return _guard(() async {
      Query<Map<String, dynamic>> query =
          _transactionsCol(uid).orderBy('tanggal', descending: true);

      if (startDate != null) {
        query = query.where(
          'tanggal',
          isGreaterThanOrEqualTo: startDate.toLocal().toIso8601String(),
        );
      }
      if (endDate != null) {
        query = query.where(
          'tanggal',
          isLessThanOrEqualTo: endDate.toLocal().toIso8601String(),
        );
      }

      final snapshot = await query.get().timeout(_defaultTimeout);
      return snapshot.docs
          .map(
            (doc) => TransactionModel.fromJson({
              ...doc.data(),
              'id': doc.id,
              'isSynced': true,
            }),
          )
          .toList();
    });
  }

  Future<List<TransactionModel>> getTransactionsByDate(
    String uid,
    DateTime date,
  ) {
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
    return getTransactions(uid, startDate: startOfDay, endDate: endOfDay);
  }

  /// Uploads offline transactions one by one and returns the list of IDs
  /// that succeeded so the caller can mark them `isSynced = 1` in SQLite.
  Future<List<String>> syncUnsyncedTransactions(
    String uid,
    List<TransactionModel> unsyncedTransactions,
  ) async {
    if (!isFirebaseReady || unsyncedTransactions.isEmpty) return const [];
    final syncedIds = <String>[];

    for (final trx in unsyncedTransactions) {
      try {
        await saveTransaction(uid, trx);
        syncedIds.add(trx.id);
      } catch (e) {
        debugPrint('FirestoreService sync skipped for ${trx.id}: $e');
      }
    }
    return syncedIds;
  }

  // ---------------------------------------------------------------------------
  // Safe Error Handling Wrapper
  // ---------------------------------------------------------------------------

  Future<T> _guard<T>(Future<T> Function() action) async {
    try {
      return await action();
    } on FirestoreFailureException {
      rethrow;
    } on TimeoutException {
      throw const FirestoreFailureException(
        'Koneksi ke server melebihi batas waktu. Mode offline tetap aktif.',
        code: 'timeout',
      );
    } on FirebaseException catch (e) {
      throw FirestoreFailureException(_mapFirestoreError(e.code), code: e.code);
    } catch (e) {
      throw FirestoreFailureException('Gagal mengakses cloud database: $e');
    }
  }

  String _mapFirestoreError(String code) {
    return switch (code) {
      'unavailable' =>
        'Server tidak dapat dijangkau. Periksa koneksi internet Anda.',
      'permission-denied' =>
        'Akses data ditolak. Silakan masuk ulang ke akun Anda.',
      'unauthenticated' => 'Sesi berakhir. Silakan login kembali.',
      'not-found' => 'Data yang dicari tidak ditemukan di server.',
      'deadline-exceeded' => 'Permintaan ke server terlalu lama. Coba lagi.',
      _ => 'Gagal menyinkronkan data ke server ($code).',
    };
  }
}
