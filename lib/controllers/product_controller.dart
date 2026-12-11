import 'dart:async';
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:get/get.dart';
import 'package:kasirku/controllers/cart_controller.dart';
import 'package:kasirku/controllers/main_nav_controller.dart';
import 'package:kasirku/helpers/currency_formatter.dart';
import 'package:kasirku/helpers/form_validator.dart';
import 'package:kasirku/models/product_model.dart';
import 'package:kasirku/routes/app_routes.dart';
import 'package:kasirku/services/auth_service.dart';
import 'package:kasirku/services/firestore_service.dart';
import 'package:kasirku/services/local_db_service.dart';
import 'package:kasirku/services/notification_service.dart';
import 'package:material_ui/material_ui.dart';

/// GetX controller managing offline-first product catalog, search/filtering,
/// form validation, CRUD persistence (SQLite + Firestore), and barcode lookup.
class ProductController extends GetxController {
  ProductController({
    LocalDbService? localDbService,
    FirestoreService? firestoreService,
    AuthService? authService,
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
        _notifications = notificationService ??
            (Get.isRegistered<NotificationService>()
                ? Get.find<NotificationService>()
                : NotificationService()),
        _connectivity = connectivity ?? Connectivity();

  static const String filterAll = 'Semua';
  static const String filterLowStock = 'Stok Menipis';
  static const List<String> defaultCategories = [
    'Makanan',
    'Minuman',
    'Sembako',
    'Kebutuhan',
    'Rokok',
    'Lainnya',
  ];

  final LocalDbService _localDb;
  final FirestoreService _firestore;
  final AuthService _auth;
  final NotificationService _notifications;
  final Connectivity _connectivity;

  // Catalog reactive state
  final RxList<ProductModel> products = <ProductModel>[].obs;
  final RxList<ProductModel> filteredProducts = <ProductModel>[].obs;
  final RxBool isLoading = false.obs;
  final RxBool isSaving = false.obs;
  final RxBool isSyncing = false.obs;
  final RxBool isOnline = true.obs;
  final RxString errorMessage = ''.obs;
  final RxString searchQuery = ''.obs;
  final RxString selectedFilter = filterAll.obs;

  // Search & POS scroll controllers
  final TextEditingController searchController = TextEditingController();
  final ScrollController posScrollController = ScrollController();

  // Add / Edit Product Form controllers & reactive states
  final GlobalKey<FormState> formKey = GlobalKey<FormState>();
  final TextEditingController barcodeController = TextEditingController();
  final TextEditingController nameController = TextEditingController();
  final TextEditingController priceController = TextEditingController();
  final TextEditingController stockController = TextEditingController();
  final TextEditingController minStockController = TextEditingController();

  final RxString selectedCategory = defaultCategories.first.obs;
  final Rxn<ProductModel> editingProduct = Rxn<ProductModel>();
  final RxBool isProductNameValid = false.obs;
  final RxString minStockPreview = '5'.obs;
  final RxString formErrorMessage = ''.obs;

  StreamSubscription<List<ConnectivityResult>>? _connectivitySub;

  int get totalProductCount => products.length;
  int get lowStockCount => products.where((p) => p.isLowStock).length;
  bool get isEditMode => editingProduct.value != null;
  bool get hasActiveFilter =>
      searchQuery.value.trim().isNotEmpty || selectedFilter.value != filterAll;

  List<String> get filterOptions {
    final extraCategories = products
        .map((p) => p.kategori.trim())
        .where((c) => c.isNotEmpty && !defaultCategories.contains(c))
        .toSet()
        .toList()
      ..sort();
    return [
      filterAll,
      filterLowStock,
      ...defaultCategories,
      ...extraCategories,
    ];
  }

  @override
  void onInit() {
    super.onInit();
    _attachListeners();
    _initConnectivityMonitoring();
    loadProducts();
  }

  void _attachListeners() {
    searchController.addListener(() {
      searchQuery.value = searchController.text;
      _applyFilters();
    });

    nameController.addListener(() {
      isProductNameValid.value =
          FormValidator.productName(nameController.text) == null;
      if (formErrorMessage.value.isNotEmpty) formErrorMessage.value = '';
    });

    minStockController.addListener(() {
      final raw = minStockController.text.trim();
      minStockPreview.value = raw.isEmpty ? '0' : raw;
    });
  }

  Future<void> _initConnectivityMonitoring() async {
    try {
      final results = await _connectivity.checkConnectivity();
      isOnline.value = _hasNetwork(results);
      _connectivitySub = _connectivity.onConnectivityChanged.listen((results) {
        final onlineNow = _hasNetwork(results);
        final wasOffline = !isOnline.value;
        isOnline.value = onlineNow;
        if (onlineNow && wasOffline) {
          syncFromFirestore();
        }
      });
    } catch (e) {
      debugPrint('ProductController connectivity check warning: $e');
    }
  }

  bool _hasNetwork(List<ConnectivityResult> results) {
    return results.any((r) => r != ConnectivityResult.none);
  }

  // ---------------------------------------------------------------------------
  // Offline-First Load & Sync
  // ---------------------------------------------------------------------------

  /// Reads cached products from SQLite immediately so POS works offline,
  /// then synchronizes with Firestore when online.
  Future<void> loadProducts({bool showLoading = true}) async {
    if (showLoading && products.isEmpty) {
      isLoading.value = true;
    }
    errorMessage.value = '';

    var localLoaded = false;
    try {
      if (_localDb.isInitialized) {
        final cached = await _localDb.getAllProducts();
        products.assignAll(cached);
        _applyFilters();
        localLoaded = true;
      } else {
        await _localDb.init(uid: _auth.currentUid);
        if (_localDb.isInitialized) {
          final cached = await _localDb.getAllProducts();
          products.assignAll(cached);
          _applyFilters();
          localLoaded = true;
        }
      }
    } catch (e) {
      debugPrint('ProductController local load warning: $e');
      if (products.isEmpty) {
        errorMessage.value = 'Gagal memuat produk dari penyimpanan lokal.';
      }
    } finally {
      isLoading.value = false;
    }

    await syncFromFirestore(reportErrorIfEmpty: !localLoaded);
  }

  /// Clears all in-memory catalog, filter, and form state so switching accounts
  /// never leaks the previous user's product data.
  void resetState() {
    products.clear();
    filteredProducts.clear();
    searchController.clear();
    searchQuery.value = '';
    selectedFilter.value = filterAll;
    errorMessage.value = '';
    formErrorMessage.value = '';
    editingProduct.value = null;
    isLoading.value = false;
    isSyncing.value = false;
  }

  /// Resets in-memory state and reloads products for the active authenticated user.
  Future<void> reloadForCurrentUser() async {
    resetState();
    await loadProducts(showLoading: true);
  }

  Future<void> syncFromFirestore({bool reportErrorIfEmpty = false}) async {
    try {
      final results = await _connectivity.checkConnectivity();
      isOnline.value = _hasNetwork(results);
    } catch (_) {
      // Keep current online state in environments without connectivity plugin.
    }

    final uid = _auth.currentUid;
    if (!isOnline.value || uid == null || !_firestore.isFirebaseReady) return;

    isSyncing.value = true;
    try {
      final remoteProducts = await _firestore.getProducts(uid);
      final merged = _mergeProducts(
        local: products.toList(),
        remote: remoteProducts,
      );
      products.assignAll(merged);
      _applyFilters();
      errorMessage.value = '';

      if (_localDb.isInitialized && merged.isNotEmpty) {
        await _localDb.upsertProducts(merged);
      }
    } on FirestoreFailureException catch (e) {
      debugPrint('ProductController Firestore sync warning: ${e.message}');
      if (reportErrorIfEmpty && products.isEmpty) {
        errorMessage.value = e.message;
      }
    } catch (e) {
      debugPrint('ProductController sync unexpected error: $e');
      if (reportErrorIfEmpty && products.isEmpty) {
        errorMessage.value = 'Gagal menyinkronkan katalog produk.';
      }
    } finally {
      isSyncing.value = false;
    }
  }

  List<ProductModel> _mergeProducts({
    required List<ProductModel> local,
    required List<ProductModel> remote,
  }) {
    final map = <String, ProductModel>{};
    for (final p in remote) {
      map[p.id] = p;
    }
    for (final p in local) {
      final existing = map[p.id];
      if (existing == null || p.updatedAt.isAfter(existing.updatedAt)) {
        map[p.id] = p;
      }
    }
    final merged = map.values.toList()
      ..sort((a, b) => a.nama.toLowerCase().compareTo(b.nama.toLowerCase()));
    return merged;
  }

  // ---------------------------------------------------------------------------
  // Search, Filter & Barcode Lookup
  // ---------------------------------------------------------------------------

  void setFilter(String filter) {
    selectedFilter.value = filter;
    _applyFilters();
  }

  void setSearchQuery(String query) {
    if (searchController.text != query) {
      searchController.text = query;
      searchController.selection = TextSelection.fromPosition(
        TextPosition(offset: query.length),
      );
    }
    searchQuery.value = query;
    _applyFilters();
  }

  void resetFilters() {
    searchController.clear();
    searchQuery.value = '';
    selectedFilter.value = filterAll;
    _applyFilters();
  }

  void _applyFilters() {
    final query = searchQuery.value.trim().toLowerCase();
    final filter = selectedFilter.value;

    final result = products.where((product) {
      final matchesSearch = query.isEmpty ||
          product.nama.toLowerCase().contains(query) ||
          product.barcode.toLowerCase().contains(query);

      final matchesFilter = switch (filter) {
        filterAll => true,
        filterLowStock => product.isLowStock,
        _ => product.kategori.toLowerCase() == filter.toLowerCase(),
      };

      return matchesSearch && matchesFilter;
    }).toList();

    // Prioritize low-stock items at top when viewing "Stok Menipis"
    if (filter == filterLowStock) {
      result.sort((a, b) => a.stok.compareTo(b.stok));
    }

    filteredProducts.assignAll(result);
  }

  /// Reactive POS catalog list prioritizing recently scanned items at the top
  /// (exact order of `CartController.recentlyScannedIds`, newest at index 0)
  /// while keeping all other items in their original catalog order.
  /// Used exclusively by `PosView`; `ProductListView` keeps using `filteredProducts`.
  List<ProductModel> get posDisplayProducts {
    final baseList = filteredProducts.toList();
    if (!Get.isRegistered<CartController>()) return baseList;

    final scannedIds = Get.find<CartController>().recentlyScannedIds.toList();
    if (scannedIds.isEmpty) return baseList;

    final byId = <String, ProductModel>{
      for (final product in baseList) product.id: product,
    };

    final prioritized = <ProductModel>[];
    final prioritizedIds = <String>{};
    for (final id in scannedIds) {
      final product = byId[id];
      if (product != null && prioritizedIds.add(id)) {
        prioritized.add(product);
      }
    }

    if (prioritized.isEmpty) return baseList;

    final remaining = baseList
        .where((product) => !prioritizedIds.contains(product.id))
        .toList();
    return [...prioritized, ...remaining];
  }

  /// Ensures a product scanned in `'cart'` mode is immediately visible in POS:
  /// resets mismatched category filter to `'Semua'`, clears active search query,
  /// and requests the POS list to scroll smoothly to the top.
  void ensureProductVisibleAfterScan(ProductModel product) {
    final activeFilter = selectedFilter.value;
    final categoryMismatch = activeFilter != filterAll &&
        activeFilter.toLowerCase() != product.kategori.toLowerCase();

    if (categoryMismatch) {
      selectedFilter.value = filterAll;
    }
    if (searchQuery.value.trim().isNotEmpty ||
        searchController.text.trim().isNotEmpty) {
      searchController.clear();
      searchQuery.value = '';
    }
    _applyFilters();
    requestScrollToTop();
  }

  /// Animates the POS catalog list smoothly back to offset 0 when attached.
  void scrollPosToTop() {
    if (!posScrollController.hasClients) return;
    posScrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
  }

  /// Schedules [scrollPosToTop] on the next frame so newly reordered items
  /// are laid out before animating to the top.
  void requestScrollToTop() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      scrollPosToTop();
    });
  }

  /// Synchronous barcode lookup against loaded catalog.
  ProductModel? findByBarcode(String code) {
    final normalized = code.trim().toLowerCase();
    if (normalized.isEmpty) return null;
    for (final product in products) {
      if (product.barcode.trim().toLowerCase() == normalized) {
        return product;
      }
    }
    return null;
  }

  /// Offline-safe async barcode lookup (memory first, then SQLite).
  Future<ProductModel?> findByBarcodeAsync(String code) async {
    final inMemory = findByBarcode(code);
    if (inMemory != null) return inMemory;
    if (!_localDb.isInitialized) return null;
    try {
      return await _localDb.getProductByBarcode(code);
    } catch (_) {
      return null;
    }
  }

  // ---------------------------------------------------------------------------
  // Product Form Helpers & Validators
  // ---------------------------------------------------------------------------

  String? validateBarcode(String? value) =>
      FormValidator.barcode(value, required: true);

  String? validateName(String? value) => FormValidator.productName(value);

  String? validatePrice(String? value) => FormValidator.price(value);

  String? validateStock(String? value) => FormValidator.stock(value);

  String? validateMinStock(String? value) => FormValidator.minStock(value);

  void selectCategory(String category) {
    selectedCategory.value = category;
    if (formErrorMessage.value.isNotEmpty) formErrorMessage.value = '';
  }

  void prepareNewProduct({String? prefillBarcode}) {
    editingProduct.value = null;
    formErrorMessage.value = '';
    barcodeController.text = prefillBarcode?.trim() ?? '';
    nameController.clear();
    priceController.clear();
    stockController.text = '10';
    minStockController.text = '5';
    selectedCategory.value = defaultCategories.first;
    isProductNameValid.value = false;
    minStockPreview.value = '5';
  }

  void prepareEditProduct(ProductModel product) {
    editingProduct.value = product;
    formErrorMessage.value = '';
    barcodeController.text = product.barcode;
    nameController.text = product.nama;
    priceController.text = CurrencyFormatter.formatPlain(product.harga);
    stockController.text = product.stok.toString();
    minStockController.text = product.minStok.toString();
    selectedCategory.value = defaultCategories.contains(product.kategori)
        ? product.kategori
        : defaultCategories.last;
    isProductNameValid.value = true;
    minStockPreview.value = product.minStok.toString();
  }

  // ---------------------------------------------------------------------------
  // CRUD Persistence
  // ---------------------------------------------------------------------------

  Future<bool> saveProduct() async {
    formErrorMessage.value = '';
    final isFormValid = formKey.currentState?.validate() ?? false;
    final categoryError = FormValidator.category(selectedCategory.value);
    if (categoryError != null) {
      formErrorMessage.value = categoryError;
      return false;
    }
    if (!isFormValid) return false;

    final parsedPrice = CurrencyFormatter.parse(priceController.text) ?? 0;
    final parsedStock = int.tryParse(stockController.text.trim()) ?? 0;
    final parsedMinStock = int.tryParse(minStockController.text.trim()) ?? 5;
    final cleanBarcode = barcodeController.text.trim();

    // Prevent duplicate barcode on a different product
    final existingWithBarcode = findByBarcode(cleanBarcode);
    if (existingWithBarcode != null &&
        existingWithBarcode.id != editingProduct.value?.id) {
      formErrorMessage.value =
          'Barcode "$cleanBarcode" sudah digunakan oleh ${existingWithBarcode.nama}.';
      return false;
    }

    isSaving.value = true;
    try {
      final existing = editingProduct.value;
      final now = DateTime.now();
      final product = ProductModel(
        id: existing?.id ?? 'prd_${now.microsecondsSinceEpoch}',
        barcode: cleanBarcode,
        nama: nameController.text.trim(),
        kategori: selectedCategory.value,
        harga: parsedPrice,
        stok: parsedStock,
        minStok: parsedMinStock,
        imageUrl: existing?.imageUrl,
        updatedAt: now,
      );

      // 1. Offline-first save to SQLite
      if (_localDb.isInitialized) {
        await _localDb.insertProduct(product);
      }

      // 2. Update reactive state immediately
      final idx = products.indexWhere((p) => p.id == product.id);
      if (idx >= 0) {
        products[idx] = product;
      } else {
        products.add(product);
      }
      products.sort(
        (a, b) => a.nama.toLowerCase().compareTo(b.nama.toLowerCase()),
      );
      _applyFilters();

      // 3. Trigger instant low-stock alert if threshold reached
      if (product.isLowStock) {
        await _notifications.showLowStockAlert(product);
      }

      // 4. Sync to Firestore when online & signed in
      final uid = _auth.currentUid;
      if (isOnline.value && uid != null && _firestore.isFirebaseReady) {
        try {
          if (existing != null) {
            await _firestore.updateProduct(uid, product);
          } else {
            await _firestore.addProduct(uid, product);
          }
        } catch (e) {
          debugPrint('ProductController remote save deferred: $e');
        }
      }

      Get.back<ProductModel>(result: product);
      return true;
    } catch (e) {
      formErrorMessage.value = 'Gagal menyimpan produk: $e';
      return false;
    } finally {
      isSaving.value = false;
    }
  }

  Future<void> deleteProduct(ProductModel product) async {
    try {
      if (_localDb.isInitialized) {
        await _localDb.deleteProduct(product.id);
      }
      products.removeWhere((p) => p.id == product.id);
      _applyFilters();

      final uid = _auth.currentUid;
      if (isOnline.value && uid != null && _firestore.isFirebaseReady) {
        try {
          await _firestore.deleteProduct(uid, product.id);
        } catch (e) {
          debugPrint('ProductController remote delete deferred: $e');
        }
      }
    } catch (e) {
      errorMessage.value = 'Gagal menghapus produk: $e';
    }
  }

  /// Updates stock after checkout or stock adjustment and triggers low-stock alert.
  Future<void> updateProductStock(String productId, int newStock) async {
    final clamped = newStock < 0 ? 0 : newStock;
    final idx = products.indexWhere((p) => p.id == productId);
    if (idx < 0) return;

    final updated = products[idx].copyWith(
      stok: clamped,
      updatedAt: DateTime.now(),
    );
    products[idx] = updated;
    _applyFilters();

    if (_localDb.isInitialized) {
      await _localDb.updateProductStock(productId, clamped);
    }

    if (updated.isLowStock) {
      await _notifications.showLowStockAlert(updated);
    }

    final uid = _auth.currentUid;
    if (isOnline.value && uid != null && _firestore.isFirebaseReady) {
      try {
        await _firestore.updateProductStock(uid, productId, clamped);
      } catch (e) {
        debugPrint('ProductController remote stock update deferred: $e');
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Navigation Helpers
  // ---------------------------------------------------------------------------

  Future<ProductModel?> openAddProduct({String? prefillBarcode}) async {
    prepareNewProduct(prefillBarcode: prefillBarcode);
    return Get.toNamed<ProductModel>(AppRoutes.productForm);
  }

  Future<ProductModel?> openEditProduct(ProductModel product) async {
    prepareEditProduct(product);
    return Get.toNamed<ProductModel>(AppRoutes.productForm);
  }

  Future<void> scanBarcodeForSearch() async {
    final result = await Get.toNamed<dynamic>(
      AppRoutes.barcodeScanner,
      arguments: 'input',
    );
    if (result is String && result.trim().isNotEmpty) {
      setSearchQuery(result.trim());
    }
  }

  Future<void> scanBarcodeForForm() async {
    final result = await Get.toNamed<dynamic>(
      AppRoutes.barcodeScanner,
      arguments: 'input',
    );
    if (result is String && result.trim().isNotEmpty) {
      barcodeController.text = result.trim();
      if (formErrorMessage.value.isNotEmpty) formErrorMessage.value = '';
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
      _ => AppRoutes.products,
    };
    if (Get.currentRoute != targetRoute) {
      Get.offNamed(targetRoute);
    }
  }

  @override
  void onClose() {
    _connectivitySub?.cancel();
    searchController.dispose();
    posScrollController.dispose();
    barcodeController.dispose();
    nameController.dispose();
    priceController.dispose();
    stockController.dispose();
    minStockController.dispose();
    super.onClose();
  }
}
