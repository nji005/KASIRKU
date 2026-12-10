import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:get/get.dart';
import 'package:kasirku/controllers/auth_controller.dart';
import 'package:kasirku/controllers/cart_controller.dart';
import 'package:kasirku/controllers/main_nav_controller.dart';
import 'package:kasirku/models/product_model.dart';
import 'package:kasirku/models/transaction_model.dart';
import 'package:kasirku/routes/app_routes.dart';
import 'package:kasirku/services/auth_service.dart';
import 'package:kasirku/services/firestore_service.dart';
import 'package:kasirku/services/local_db_service.dart';
import 'package:kasirku/services/notification_service.dart';
import 'package:kasirku/services/receipt_service.dart';
import 'package:material_ui/material_ui.dart';

/// GetX controller managing daily sales reports, offline transaction syncing,
/// receipt PDF sharing/printing, and account sync diagnostics.
class ReportController extends GetxController {
  ReportController({
    LocalDbService? localDbService,
    FirestoreService? firestoreService,
    AuthService? authService,
    ReceiptService? receiptService,
    NotificationService? notificationService,
    Connectivity? connectivity,
  })  : _localDb = localDbService ??
            (Get.isRegistered<LocalDbService>()
                ? Get.find<LocalDbService>()
                : LocalDbService()),
        _firestore = firestoreService ??
            (Get.isRegistered<FirestoreService>()
                ? Get.find<FirestoreService>()
                : FirestoreService()),
        _auth = authService ??
            (Get.isRegistered<AuthService>()
                ? Get.find<AuthService>()
                : AuthService()),
        _receiptService = receiptService ??
            (Get.isRegistered<ReceiptService>()
                ? Get.find<ReceiptService>()
                : ReceiptService()),
        _notifications = notificationService ??
            (Get.isRegistered<NotificationService>()
                ? Get.find<NotificationService>()
                : NotificationService()),
        _connectivity = connectivity ?? Connectivity();

  final LocalDbService _localDb;
  final FirestoreService _firestore;
  final AuthService _auth;
  final ReceiptService _receiptService;
  final NotificationService _notifications;
  final Connectivity _connectivity;

  // Reactive report state
  final Rx<DateTime> selectedDate = DateTime.now().obs;
  final RxList<TransactionModel> transactions = <TransactionModel>[].obs;
  final RxBool isLoading = false.obs;
  final RxBool isSyncing = false.obs;
  final RxBool isOnline = true.obs;
  final RxBool isExportingReceipt = false.obs;
  final RxInt globalUnsyncedCount = 0.obs;
  final RxString errorMessage = ''.obs;
  final RxString statusMessage = ''.obs;

  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;

  // Reactive KPI getters
  int get dailyRevenue =>
      transactions.fold(0, (acc, trx) => acc + trx.total);

  int get transactionCount => transactions.length;

  int get totalItemsSold =>
      transactions.fold(0, (acc, trx) => acc + trx.totalItems);

  int get unsyncedCount {
    final inListUnsynced = transactions.where((t) => !t.isSynced).length;
    return globalUnsyncedCount.value > inListUnsynced
        ? globalUnsyncedCount.value
        : inListUnsynced;
  }

  String get shopName {
    if (Get.isRegistered<AuthController>()) {
      final name = Get.find<AuthController>().currentUser.value?.namaToko;
      if (name != null && name.trim().isNotEmpty) return name.trim();
    }
    final display = _auth.currentFirebaseUser?.displayName;
    if (display != null && display.trim().isNotEmpty) return display.trim();
    return 'Warung KASIRKU';
  }

  String get shopAddress {
    if (Get.isRegistered<AuthController>()) {
      final addr = Get.find<AuthController>().currentUser.value?.alamatToko;
      if (addr != null && addr.trim().isNotEmpty) return addr.trim();
      final email = Get.find<AuthController>().currentUser.value?.email;
      if (email != null && email.trim().isNotEmpty) return email.trim();
    }
    return _auth.currentFirebaseUser?.email ?? 'Aplikasi Kasir UMKM';
  }

  @override
  void onInit() {
    super.onInit();
    _initConnectivity();
    loadTransactions();
  }

  Future<void> _initConnectivity() async {
    try {
      final results = await _connectivity.checkConnectivity();
      isOnline.value = _hasNetwork(results);
      _connectivitySub = _connectivity.onConnectivityChanged.listen((results) {
        final onlineNow = _hasNetwork(results);
        final wasOffline = !isOnline.value;
        isOnline.value = onlineNow;
        if (onlineNow && wasOffline && unsyncedCount > 0) {
          syncPendingTransactions(silent: true);
        }
      });
    } catch (e) {
      debugPrint('ReportController connectivity warning: $e');
    }
  }

  bool _hasNetwork(List<ConnectivityResult> results) {
    return results.any((r) => r != ConnectivityResult.none);
  }

  void clearStatusMessage() {
    statusMessage.value = '';
  }

  // ---------------------------------------------------------------------------
  // Load & Merge Daily Transactions (Offline-First)
  // ---------------------------------------------------------------------------

  Future<void> loadTransactions({
    DateTime? date,
    bool showLoading = true,
  }) async {
    if (date != null) {
      selectedDate.value = date;
    }

    if (showLoading) {
      isLoading.value = true;
    }
    errorMessage.value = '';

    var localLoaded = false;
    try {
      if (!_localDb.isInitialized) {
        await _localDb.init();
      }
      if (_localDb.isInitialized) {
        final localList =
            await _localDb.getTransactionsByDate(selectedDate.value);
        transactions.assignAll(localList);
        final allUnsynced = await _localDb.getUnsyncedTransactions();
        globalUnsyncedCount.value = allUnsynced.length;
        localLoaded = true;
      }
    } catch (e) {
      debugPrint('ReportController local load warning: $e');
      if (transactions.isEmpty) {
        errorMessage.value = 'Gagal memuat riwayat transaksi lokal.';
      }
    } finally {
      isLoading.value = false;
    }

    await _mergeRemoteTransactions(reportErrorIfEmpty: !localLoaded);
  }

  Future<void> _mergeRemoteTransactions({
    bool reportErrorIfEmpty = false,
  }) async {
    try {
      final results = await _connectivity.checkConnectivity();
      isOnline.value = _hasNetwork(results);
    } catch (_) {
      // Keep current online flag in environments without connectivity plugin.
    }

    final uid = _auth.currentUid;
    if (!isOnline.value || uid == null || !_firestore.isFirebaseReady) return;

    try {
      final remoteList =
          await _firestore.getTransactionsByDate(uid, selectedDate.value);
      final merged = _mergeById(
        local: transactions.toList(),
        remote: remoteList,
      );
      transactions.assignAll(merged);
      errorMessage.value = '';

      if (_localDb.isInitialized) {
        for (final remoteTrx in remoteList) {
          await _localDb.insertTransaction(remoteTrx.copyWith(isSynced: true));
        }
        final allUnsynced = await _localDb.getUnsyncedTransactions();
        globalUnsyncedCount.value = allUnsynced.length;
      }
    } on FirestoreFailureException catch (e) {
      debugPrint('ReportController Firestore merge warning: ${e.message}');
      if (reportErrorIfEmpty && transactions.isEmpty) {
        errorMessage.value = e.message;
      }
    } catch (e) {
      debugPrint('ReportController remote merge unexpected error: $e');
      if (reportErrorIfEmpty && transactions.isEmpty) {
        errorMessage.value = 'Gagal memuat riwayat transaksi dari server.';
      }
    }
  }

  List<TransactionModel> _mergeById({
    required List<TransactionModel> local,
    required List<TransactionModel> remote,
  }) {
    final map = <String, TransactionModel>{};
    for (final trx in local) {
      map[trx.id] = trx;
    }
    for (final trx in remote) {
      map[trx.id] = trx.copyWith(isSynced: true);
    }
    final list = map.values.toList()
      ..sort((a, b) => b.tanggal.compareTo(a.tanggal));
    return list;
  }

  Future<void> selectDate(DateTime date) => loadTransactions(date: date);

  Future<void> pickDate(BuildContext context) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: selectedDate.value,
      firstDate: DateTime(2024),
      lastDate: DateTime(now.year + 1, 12, 31),
      helpText: 'Pilih Tanggal Laporan',
      cancelText: 'Batal',
      confirmText: 'Pilih',
    );
    if (picked != null) {
      await loadTransactions(date: picked);
    }
  }

  // ---------------------------------------------------------------------------
  // Offline Transaction Sync (`isSynced = 0` -> Firestore -> `isSynced = 1`)
  // ---------------------------------------------------------------------------

  Future<int> syncPendingTransactions({bool silent = false}) async {
    if (isSyncing.value) return 0;
    if (!silent) statusMessage.value = '';

    try {
      final results = await _connectivity.checkConnectivity();
      isOnline.value = _hasNetwork(results);
    } catch (_) {}

    if (!isOnline.value) {
      if (!silent) {
        statusMessage.value =
            'Mode offline aktif. Sambungkan internet untuk menyinkronkan.';
      }
      return 0;
    }

    final uid = _auth.currentUid;
    if (uid == null || !_firestore.isFirebaseReady) {
      if (!silent) {
        statusMessage.value =
            'Masuk ke akun terlebih dahulu untuk menyinkronkan data ke cloud.';
      }
      return 0;
    }

    isSyncing.value = true;
    try {
      final unsynced = _localDb.isInitialized
          ? await _localDb.getUnsyncedTransactions()
          : transactions.where((t) => !t.isSynced).toList();

      if (unsynced.isEmpty) {
        globalUnsyncedCount.value = 0;
        if (!silent) {
          statusMessage.value = 'Semua transaksi sudah tersinkronisasi.';
        }
        return 0;
      }

      final syncedIds =
          await _firestore.syncUnsyncedTransactions(uid, unsynced);

      if (syncedIds.isNotEmpty) {
        if (_localDb.isInitialized) {
          await _localDb.markTransactionsSynced(syncedIds);
        }
        for (var i = 0; i < transactions.length; i++) {
          if (syncedIds.contains(transactions[i].id)) {
            transactions[i] = transactions[i].copyWith(isSynced: true);
          }
        }
      }

      final remaining = _localDb.isInitialized
          ? (await _localDb.getUnsyncedTransactions()).length
          : transactions.where((t) => !t.isSynced).length;
      globalUnsyncedCount.value = remaining;

      if (!silent) {
        statusMessage.value = syncedIds.isNotEmpty
            ? '${syncedIds.length} transaksi berhasil disinkronkan ke cloud.'
            : 'Sinkronisasi belum berhasil. Periksa koneksi internet Anda.';
      }
      return syncedIds.length;
    } catch (e) {
      if (!silent) {
        statusMessage.value = 'Gagal menyinkronkan transaksi: $e';
      }
      return 0;
    } finally {
      isSyncing.value = false;
    }
  }

  // ---------------------------------------------------------------------------
  // Receipt Actions (Share PDF, Print, Navigate)
  // ---------------------------------------------------------------------------

  Future<void> shareReceipt(TransactionModel trx) async {
    if (isExportingReceipt.value) return;
    statusMessage.value = '';
    isExportingReceipt.value = true;
    try {
      await _receiptService.shareReceiptPdf(
        trx,
        shopName: shopName,
        shopAddress: shopAddress,
      );
    } catch (e) {
      statusMessage.value = 'Gagal membagikan struk PDF: $e';
    } finally {
      isExportingReceipt.value = false;
    }
  }

  Future<void> printReceipt(TransactionModel trx) async {
    if (isExportingReceipt.value) return;
    statusMessage.value = '';
    isExportingReceipt.value = true;
    try {
      await _receiptService.printReceipt(
        trx,
        shopName: shopName,
        shopAddress: shopAddress,
      );
    } catch (e) {
      statusMessage.value = 'Gagal membuka pratinjau cetak: $e';
    } finally {
      isExportingReceipt.value = false;
    }
  }

  void openReceiptDetail(TransactionModel trx) {
    statusMessage.value = '';
    Get.toNamed(AppRoutes.receiptDetail, arguments: trx);
  }

  void startNewTransaction() {
    if (Get.isRegistered<CartController>()) {
      Get.find<CartController>().clearCart();
    }
    if (Get.isRegistered<MainNavController>()) {
      Get.find<MainNavController>().returnToShell(
        tabIndex: MainNavController.tabPos,
      );
    } else {
      Get.offAllNamed(AppRoutes.main);
    }
  }

  Future<void> sendTestLowStockNotification() async {
    final demoProduct = ProductModel(
      id: 'demo_low_stock',
      barcode: '8991234560012',
      nama: 'Minyak Goreng Bimoli 1L',
      kategori: 'Sembako',
      harga: 18500,
      stok: 2,
      minStok: 5,
      updatedAt: DateTime.now(),
    );
    await _notifications.showLowStockAlert(demoProduct);
    statusMessage.value =
        'Notifikasi uji stok menipis dikirim untuk ${demoProduct.nama}.';
  }

  void onBottomNavTap(int index) {
    if (Get.isRegistered<MainNavController>()) {
      Get.find<MainNavController>().changeTab(index);
      return;
    }
    final targetRoute = switch (index) {
      0 => AppRoutes.pos,
      1 => AppRoutes.products,
      2 => AppRoutes.report,
      3 => AppRoutes.account,
      _ => AppRoutes.report,
    };
    if (Get.currentRoute != targetRoute) {
      Get.offNamed(targetRoute);
    }
  }

  @override
  void onClose() {
    _connectivitySub?.cancel();
    super.onClose();
  }
}
