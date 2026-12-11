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

/// Active report aggregation mode in the Laporan tab.
enum ReportPeriod { daily, monthly }

/// Per-day sales rollup displayed in Monthly Report mode.
class DailySalesSummary {
  const DailySalesSummary({
    required this.date,
    required this.revenue,
    required this.transactionCount,
    required this.itemsSold,
  });

  final DateTime date;
  final int revenue;
  final int transactionCount;
  final int itemsSold;
}

/// GetX controller managing daily & monthly sales reports, offline transaction syncing,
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
  final Rx<ReportPeriod> selectedPeriod = ReportPeriod.daily.obs;
  final Rx<DateTime> selectedDate = DateTime.now().obs;
  final Rx<DateTime> selectedMonth =
      DateTime(DateTime.now().year, DateTime.now().month).obs;
  final RxList<TransactionModel> transactions = <TransactionModel>[].obs;
  final RxBool isLoading = false.obs;
  final RxBool isSyncing = false.obs;
  final RxBool isOnline = true.obs;
  final RxBool isExportingReceipt = false.obs;
  final RxInt globalUnsyncedCount = 0.obs;
  final RxString errorMessage = ''.obs;
  final RxString statusMessage = ''.obs;

  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;

  bool get isMonthly => selectedPeriod.value == ReportPeriod.monthly;

  /// Active inclusive date range `(start, end)` for the selected period.
  (DateTime start, DateTime end) get activeRange {
    if (isMonthly) {
      final m = selectedMonth.value.toLocal();
      final start = DateTime(m.year, m.month, 1, 0, 0, 0);
      final end = DateTime(m.year, m.month + 1, 0, 23, 59, 59, 999);
      return (start, end);
    }
    final d = selectedDate.value.toLocal();
    final start = DateTime(d.year, d.month, d.day, 0, 0, 0);
    final end = DateTime(d.year, d.month, d.day, 23, 59, 59, 999);
    return (start, end);
  }

  // Reactive KPI getters (preserved for both Daily & Monthly modes)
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

  /// Groups active [transactions] by calendar day (newest first) for Monthly mode.
  List<DailySalesSummary> get dailyBreakdown {
    if (transactions.isEmpty) return const [];

    final buckets = <DateTime, _MutableDailyBucket>{};
    for (final trx in transactions) {
      final local = trx.tanggal.toLocal();
      final dayKey = DateTime(local.year, local.month, local.day);
      final bucket = buckets.putIfAbsent(dayKey, _MutableDailyBucket.new);
      bucket.revenue += trx.total;
      bucket.transactionCount += 1;
      bucket.itemsSold += trx.totalItems;
    }

    final summaries = buckets.entries
        .map(
          (entry) => DailySalesSummary(
            date: entry.key,
            revenue: entry.value.revenue,
            transactionCount: entry.value.transactionCount,
            itemsSold: entry.value.itemsSold,
          ),
        )
        .toList()
      ..sort((a, b) => b.date.compareTo(a.date));
    return summaries;
  }

  int get activeDaysCount => dailyBreakdown.length;

  int get averageDailyRevenue {
    final days = activeDaysCount;
    if (days == 0) return 0;
    return (dailyRevenue / days).round();
  }

  int get maxDailyRevenueInMonth {
    var maxVal = 0;
    for (final summary in dailyBreakdown) {
      if (summary.revenue > maxVal) {
        maxVal = summary.revenue;
      }
    }
    return maxVal;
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
  // Load & Merge Daily / Monthly Transactions (Offline-First)
  // ---------------------------------------------------------------------------

  Future<void> loadTransactions({
    DateTime? date,
    DateTime? month,
    bool showLoading = true,
  }) async {
    if (date != null) {
      final localDate = date.toLocal();
      selectedDate.value = localDate;
      selectedMonth.value = DateTime(localDate.year, localDate.month);
    }
    if (month != null) {
      final localMonth = month.toLocal();
      selectedMonth.value = DateTime(localMonth.year, localMonth.month);
    }

    if (showLoading) {
      isLoading.value = true;
    }
    errorMessage.value = '';

    var localLoaded = false;
    try {
      if (!_localDb.isInitialized) {
        await _localDb.init(uid: _auth.currentUid);
      }
      if (_localDb.isInitialized) {
        final List<TransactionModel> localList;
        if (isMonthly) {
          final (start, end) = activeRange;
          localList = await _localDb.getTransactionsByDateRange(start, end);
        } else {
          localList = await _localDb.getTransactionsByDate(selectedDate.value);
        }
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

  /// Clears all in-memory report transactions, sync counters, and period filters
  /// so switching accounts never leaks the previous user's sales history.
  void resetState() {
    transactions.clear();
    globalUnsyncedCount.value = 0;
    errorMessage.value = '';
    statusMessage.value = '';
    isLoading.value = false;
    isSyncing.value = false;
    final now = DateTime.now();
    selectedPeriod.value = ReportPeriod.daily;
    selectedDate.value = now;
    selectedMonth.value = DateTime(now.year, now.month);
  }

  /// Resets in-memory state and reloads transactions for the active authenticated user.
  Future<void> reloadForCurrentUser() async {
    resetState();
    await loadTransactions(showLoading: true);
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
      final List<TransactionModel> remoteList;
      if (isMonthly) {
        final (start, end) = activeRange;
        remoteList = await _firestore.getTransactions(
          uid,
          startDate: start,
          endDate: end,
        );
      } else {
        remoteList =
            await _firestore.getTransactionsByDate(uid, selectedDate.value);
      }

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

  // ---------------------------------------------------------------------------
  // Period & Date/Month Navigation
  // ---------------------------------------------------------------------------

  Future<void> setPeriod(ReportPeriod period) async {
    if (selectedPeriod.value == period) return;
    selectedPeriod.value = period;
    await loadTransactions();
  }

  Future<void> previousMonth() async {
    final current = selectedMonth.value;
    final prev = DateTime(current.year, current.month - 1);
    await loadTransactions(month: prev);
  }

  Future<void> nextMonth() async {
    final current = selectedMonth.value;
    final next = DateTime(current.year, current.month + 1);
    await loadTransactions(month: next);
  }

  Future<void> selectMonth(int year, int month) async {
    await loadTransactions(month: DateTime(year, month));
  }

  Future<void> openDailyFromSummary(DateTime date) async {
    selectedPeriod.value = ReportPeriod.daily;
    selectedDate.value = date;
    selectedMonth.value = DateTime(date.year, date.month);
    await loadTransactions(date: date);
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

class _MutableDailyBucket {
  int revenue = 0;
  int transactionCount = 0;
  int itemsSold = 0;
}
