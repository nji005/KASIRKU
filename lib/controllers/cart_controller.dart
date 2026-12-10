import 'package:get/get.dart';
import 'package:kasirku/controllers/main_nav_controller.dart';
import 'package:kasirku/controllers/product_controller.dart';
import 'package:kasirku/helpers/currency_formatter.dart';
import 'package:kasirku/helpers/form_validator.dart';
import 'package:kasirku/models/cart_item_model.dart';
import 'package:kasirku/models/product_model.dart';
import 'package:kasirku/models/transaction_model.dart';
import 'package:kasirku/routes/app_routes.dart';
import 'package:kasirku/services/auth_service.dart';
import 'package:kasirku/services/firestore_service.dart';
import 'package:kasirku/services/local_db_service.dart';
import 'package:kasirku/services/notification_service.dart';
import 'package:material_ui/material_ui.dart';

/// GetX controller managing the active POS cart, stock-capped quantities,
/// cash payment / quick-cash chips, change calculation, and offline-first checkout.
class CartController extends GetxController {
  CartController({
    ProductController? productController,
    LocalDbService? localDbService,
    FirestoreService? firestoreService,
    AuthService? authService,
    NotificationService? notificationService,
  })  : _productController = productController ??
            (Get.isRegistered<ProductController>()
                ? Get.find<ProductController>()
                : Get.put<ProductController>(
                    ProductController(),
                    permanent: true,
                  )),
        _localDb = localDbService ??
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
        _notifications = notificationService ??
            (Get.isRegistered<NotificationService>()
                ? Get.find<NotificationService>()
                : NotificationService());

  final ProductController _productController;
  final LocalDbService _localDb;
  final FirestoreService _firestore;
  final AuthService _auth;
  final NotificationService _notifications;

  static int _sessionSequence = 0;

  // Cart & checkout reactive state
  final RxList<CartItemModel> cartItems = <CartItemModel>[].obs;
  /// Product IDs added via barcode scanner, newest at index 0.
  final RxList<String> recentlyScannedIds = <String>[].obs;
  final RxInt cashReceived = 0.obs;
  final RxString selectedQuickCash = ''.obs;
  final RxBool isProcessingCheckout = false.obs;
  final RxString checkoutError = ''.obs;
  final RxString cartNotice = ''.obs;

  final GlobalKey<FormState> checkoutFormKey = GlobalKey<FormState>();
  final TextEditingController cashInputController = TextEditingController();

  // Computed getters
  int get totalItems => cartItems.fold(0, (acc, item) => acc + item.qty);

  int get totalPrice => cartItems.fold(0, (acc, item) => acc + item.subtotal);

  int get changeAmount => cashReceived.value - totalPrice;

  bool get isCashSufficient =>
      cartItems.isNotEmpty && cashReceived.value >= totalPrice;

  bool get isEmpty => cartItems.isEmpty;

  int quantityOf(String productId) {
    final idx = cartItems.indexWhere((item) => item.product.id == productId);
    if (idx < 0) return 0;
    return cartItems[idx].qty;
  }

  bool isRecentlyScanned(String productId) =>
      recentlyScannedIds.contains(productId);

  // ---------------------------------------------------------------------------
  // Cart Manipulation (with Stock Validation)
  // ---------------------------------------------------------------------------

  /// Adds [qty] units of [product] to the cart, ensuring quantity never exceeds
  /// available stock. When [fromScan] is `true`, promotes [product.id] to index 0
  /// of [recentlyScannedIds] so POS catalog floats it to the top.
  bool addToCart(ProductModel product, {int qty = 1, bool fromScan = false}) {
    if (qty <= 0) return false;
    cartNotice.value = '';
    checkoutError.value = '';

    final latest = _resolveLatestProduct(product);
    if (latest.stok <= 0) {
      cartNotice.value = 'Stok "${latest.nama}" sudah habis.';
      return false;
    }

    final idx = cartItems.indexWhere((item) => item.product.id == latest.id);
    if (idx >= 0) {
      final current = cartItems[idx];
      final nextQty = current.qty + qty;
      if (nextQty > latest.stok) {
        cartNotice.value =
            'Stok "${latest.nama}" hanya tersisa ${latest.stok}.';
        return false;
      }
      cartItems[idx] = current.copyWith(product: latest, qty: nextQty);
    } else {
      if (qty > latest.stok) {
        cartNotice.value =
            'Stok "${latest.nama}" hanya tersisa ${latest.stok}.';
        return false;
      }
      cartItems.add(CartItemModel(product: latest, qty: qty));
    }

    if (fromScan) {
      recentlyScannedIds.remove(latest.id);
      recentlyScannedIds.insert(0, latest.id);
    }

    _syncExactCashIfSelected();
    return true;
  }

  bool incrementQty(String productId) {
    final idx = cartItems.indexWhere((item) => item.product.id == productId);
    if (idx < 0) return false;
    return addToCart(cartItems[idx].product, qty: 1);
  }

  void decrementQty(String productId) {
    cartNotice.value = '';
    checkoutError.value = '';
    final idx = cartItems.indexWhere((item) => item.product.id == productId);
    if (idx < 0) return;

    final current = cartItems[idx];
    if (current.qty > 1) {
      cartItems[idx] = current.copyWith(qty: current.qty - 1);
    } else {
      cartItems.removeAt(idx);
      recentlyScannedIds.remove(productId);
    }
    _syncExactCashIfSelected();
  }

  void removeItem(String productId) {
    cartNotice.value = '';
    checkoutError.value = '';
    cartItems.removeWhere((item) => item.product.id == productId);
    recentlyScannedIds.remove(productId);
    _syncExactCashIfSelected();
  }

  void clearCart() {
    cartItems.clear();
    recentlyScannedIds.clear();
    cashReceived.value = 0;
    selectedQuickCash.value = '';
    checkoutError.value = '';
    cartNotice.value = '';
    cashInputController.clear();
  }

  void dismissCartNotice() {
    cartNotice.value = '';
  }

  ProductModel _resolveLatestProduct(ProductModel fallback) {
    for (final p in _productController.products) {
      if (p.id == fallback.id) return p;
    }
    return fallback;
  }

  // ---------------------------------------------------------------------------
  // Cash Payment & Quick-Cash Chips
  // ---------------------------------------------------------------------------

  void onCashInputChanged(String raw) {
    checkoutError.value = '';
    selectedQuickCash.value = '';
    final parsed = CurrencyFormatter.parse(raw) ?? 0;
    cashReceived.value = parsed < 0 ? 0 : parsed;
  }

  void selectQuickCash(String key) {
    checkoutError.value = '';
    final amount = switch (key) {
      'exact' => totalPrice,
      _ => int.tryParse(key) ?? 0,
    };
    selectedQuickCash.value = key;
    cashReceived.value = amount;
    final formatted = amount > 0 ? CurrencyFormatter.formatPlain(amount) : '';
    cashInputController.text = formatted;
    cashInputController.selection = TextSelection.fromPosition(
      TextPosition(offset: formatted.length),
    );
  }

  void _syncExactCashIfSelected() {
    if (selectedQuickCash.value == 'exact') {
      selectQuickCash('exact');
    }
  }

  String? validateCashInput(String? value) {
    return FormValidator.cashPayment(value, totalPrice);
  }

  // ---------------------------------------------------------------------------
  // Offline-First Checkout Execution
  // ---------------------------------------------------------------------------

  /// Completes the sale offline-first:
  /// 1. Validates cart & cash payment.
  /// 2. Generates sequential invoice code (`#TRX-001`) and saves to SQLite (`isSynced = 0`).
  /// 3. Uploads to Firestore when online and marks `isSynced = 1`.
  /// 4. Decrements purchased stock in SQLite & Firestore and fires low-stock alerts (`stok <= minStok`).
  /// 5. Clears cart and navigates to `/receipt-detail` with the [TransactionModel].
  Future<TransactionModel?> processCheckout() async {
    checkoutError.value = '';

    if (cartItems.isEmpty) {
      checkoutError.value = 'Keranjang belanja masih kosong.';
      return null;
    }

    final formState = checkoutFormKey.currentState;
    if (formState != null && !formState.validate()) {
      return null;
    }

    final total = totalPrice;
    final paid = cashReceived.value;
    if (paid < total) {
      final kurang = CurrencyFormatter.format(total - paid);
      checkoutError.value = 'Uang tunai kurang $kurang.';
      return null;
    }

    // Re-check stock availability before committing
    for (final item in cartItems) {
      final latest = _resolveLatestProduct(item.product);
      if (item.qty > latest.stok) {
        checkoutError.value =
            'Stok "${latest.nama}" tidak mencukupi (tersisa ${latest.stok}).';
        return null;
      }
    }

    isProcessingCheckout.value = true;
    try {
      final now = DateTime.now();
      final invoiceCode = await _generateInvoiceCode(now);
      final purchasedItems = List<CartItemModel>.of(cartItems);

      var transaction = TransactionModel(
        id: 'trx_${now.microsecondsSinceEpoch}',
        invoiceCode: invoiceCode,
        items: purchasedItems,
        total: total,
        bayar: paid,
        kembalian: paid - total,
        tanggal: now,
        isSynced: false,
      );

      // 1. Offline-first save to SQLite (isSynced = 0)
      if (_localDb.isInitialized) {
        await _localDb.insertTransaction(transaction);
      }

      // 2. Attempt Firestore upload when online & authenticated
      final uid = _auth.currentUid;
      if (_productController.isOnline.value &&
          uid != null &&
          _firestore.isFirebaseReady) {
        try {
          await _firestore.saveTransaction(uid, transaction);
          transaction = transaction.copyWith(isSynced: true);
          if (_localDb.isInitialized) {
            await _localDb.markTransactionSynced(transaction.id);
          }
        } catch (e) {
          debugPrint('CartController Firestore upload deferred: $e');
        }
      }

      // 3. Decrement stock in SQLite & Firestore and trigger low-stock alert
      for (final item in purchasedItems) {
        final latest = _resolveLatestProduct(item.product);
        final newStock = (latest.stok - item.qty).clamp(0, 1 << 30);
        final existsInCatalog =
            _productController.products.any((p) => p.id == latest.id);

        if (existsInCatalog) {
          await _productController.updateProductStock(latest.id, newStock);
        } else {
          if (_localDb.isInitialized) {
            await _localDb.updateProductStock(latest.id, newStock);
          }
          final updated = latest.copyWith(stok: newStock, updatedAt: now);
          if (updated.isLowStock) {
            await _notifications.showLowStockAlert(updated);
          }
        }
      }

      // 4. Clear cart & navigate to receipt detail screen
      clearCart();
      await Get.offNamed(AppRoutes.receiptDetail, arguments: transaction);
      return transaction;
    } catch (e) {
      checkoutError.value = 'Gagal menyelesaikan transaksi: $e';
      return null;
    } finally {
      isProcessingCheckout.value = false;
    }
  }

  Future<String> _generateInvoiceCode(DateTime now) async {
    int count = 0;
    if (_localDb.isInitialized) {
      try {
        count = await _localDb.getTransactionCountForDate(now);
      } catch (_) {
        count = _sessionSequence;
      }
    } else {
      count = _sessionSequence;
    }
    _sessionSequence = count + 1;
    return '#TRX-${_sessionSequence.toString().padLeft(3, '0')}';
  }

  // ---------------------------------------------------------------------------
  // Navigation Actions
  // ---------------------------------------------------------------------------

  void openCart() {
    checkoutError.value = '';
    Get.toNamed(AppRoutes.cart);
  }

  Future<void> openCartScanner() async {
    await Get.toNamed<dynamic>(
      AppRoutes.barcodeScanner,
      arguments: 'cart',
    );
    if (recentlyScannedIds.isNotEmpty) {
      _productController.requestScrollToTop();
    }
  }

  void openLowStockProducts() {
    if (Get.isRegistered<MainNavController>()) {
      Get.find<MainNavController>().openLowStockProducts();
    } else {
      _productController.setFilter(ProductController.filterLowStock);
      Get.offNamed(AppRoutes.products);
    }
  }

  void openAccountTab() {
    if (Get.isRegistered<MainNavController>()) {
      Get.find<MainNavController>().openAccountTab();
    } else {
      Get.offNamed(AppRoutes.account);
    }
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
      _ => AppRoutes.pos,
    };
    if (Get.currentRoute != targetRoute) {
      Get.offNamed(targetRoute);
    }
  }

  @override
  void onClose() {
    cashInputController.dispose();
    super.onClose();
  }
}
