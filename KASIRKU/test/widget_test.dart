import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:kasirku/controllers/auth_controller.dart';
import 'package:kasirku/controllers/cart_controller.dart';
import 'package:kasirku/controllers/main_nav_controller.dart';
import 'package:kasirku/controllers/product_controller.dart';
import 'package:kasirku/controllers/report_controller.dart';
import 'package:kasirku/helpers/currency_formatter.dart';
import 'package:kasirku/helpers/date_formatter.dart';
import 'package:kasirku/helpers/form_validator.dart';
import 'package:kasirku/main.dart';
import 'package:kasirku/models/cart_item_model.dart';
import 'package:kasirku/models/product_model.dart';
import 'package:kasirku/models/transaction_model.dart';
import 'package:kasirku/models/user_model.dart';
import 'package:kasirku/routes/app_pages.dart';
import 'package:kasirku/routes/app_routes.dart';
import 'package:kasirku/services/auth_service.dart';
import 'package:kasirku/services/local_db_service.dart';
import 'package:kasirku/services/receipt_service.dart';
import 'package:kasirku/theme/app_theme.dart';
import 'package:kasirku/views/widgets/dashed_divider.dart';
import 'package:kasirku/views/widgets/empty_state.dart';
import 'package:kasirku/views/widgets/error_state.dart';
import 'package:kasirku/views/widgets/kasirku_bottom_nav.dart';
import 'package:kasirku/views/widgets/loading_state.dart';
import 'package:kasirku/views/widgets/neubrutal_button.dart';
import 'package:kasirku/views/widgets/neubrutal_card.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('CurrencyFormatter', () {
    test('formats Rupiah with dot thousand separator', () {
      expect(CurrencyFormatter.format(15000), 'Rp 15.000');
      expect(CurrencyFormatter.format(0), 'Rp 0');
      expect(CurrencyFormatter.format(-3500), '-Rp 3.500');
      expect(CurrencyFormatter.formatPlain(1250000), '1.250.000');
    });

    test('parses formatted Rupiah strings cleanly', () {
      expect(CurrencyFormatter.parse('Rp 15.000'), 15000);
      expect(CurrencyFormatter.parse('3500'), 3500);
      expect(CurrencyFormatter.parse(''), isNull);
    });
  });

  group('DateFormatter', () {
    test('formats Indonesian dates and timestamps', () {
      final sample = DateTime(2026, 12, 9, 19, 42);
      expect(DateFormatter.formatDate(sample), '9 Des 2026');
      expect(DateFormatter.formatDateFull(sample), '9 Desember 2026');
      expect(DateFormatter.formatDateTime(sample), '9 Des 2026, 19:42 WIB');
      expect(
        DateFormatter.formatRelativeDay(sample, now: DateTime(2026, 12, 9)),
        'Hari Ini',
      );
      expect(
        DateFormatter.formatRelativeDay(sample, now: DateTime(2026, 12, 10)),
        'Kemarin',
      );
    });
  });

  group('FormValidator', () {
    test('validates email, password, price, and cash payment', () {
      expect(FormValidator.email(''), isNotNull);
      expect(FormValidator.email('bukan-email'), isNotNull);
      expect(FormValidator.email('warung@kasirku.id'), isNull);

      expect(FormValidator.password('12345'), isNotNull);
      expect(FormValidator.password('123456'), isNull);

      expect(FormValidator.price('0'), isNotNull);
      expect(FormValidator.price('Rp 15.000'), isNull);

      expect(
        FormValidator.cashPayment('10000', 15000),
        'Uang tunai kurang Rp 5.000',
      );
      expect(FormValidator.cashPayment('20000', 15000), isNull);
    });
  });

  group('Phase 1 UI Foundation', () {
    testWidgets('KasirkuApp boots with GetMaterialApp and Soft Neubrutalism theme',
        (tester) async {
      await tester.pumpWidget(const KasirkuApp());
      expect(find.text('KASIRKU'), findsWidgets);
    });

    testWidgets('reusable widgets render without layout or theme errors',
        (tester) async {
      var tappedIndex = -1;
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  const NeubrutalCard(
                    sharpCorner: NeubrutalSharpCorner.topRight,
                    child: Text('Kartu Asimetris'),
                  ),
                  const DashedDivider(),
                  NeubrutalButton(
                    label: 'Bayar',
                    onPressed: () {},
                  ),
                  const LoadingState(itemCount: 2),
                  EmptyState(
                    title: 'Belum Ada Produk',
                    message: 'Tambahkan produk pertama warung Anda.',
                    actionLabel: '+ Tambah Produk',
                    onAction: () {},
                  ),
                  ErrorState(
                    message: 'Gagal memuat data.',
                    onRetry: () {},
                  ),
                ],
              ),
            ),
            bottomNavigationBar: KasirkuBottomNav(
              currentIndex: 0,
              onTap: (i) => tappedIndex = i,
            ),
          ),
        ),
      );

      expect(find.text('Kartu Asimetris'), findsOneWidget);
      expect(find.text('Bayar'), findsOneWidget);
      expect(find.text('Kasir'), findsOneWidget);
      expect(find.text('Produk'), findsOneWidget);
      expect(find.text('Laporan'), findsOneWidget);
      expect(find.text('Akun'), findsOneWidget);

      await tester.tap(find.text('Produk'));
      expect(tappedIndex, 1);
    });
  });

  group('Phase 2 Models', () {
    test('UserModel, ProductModel, CartItemModel, TransactionModel serialize cleanly',
        () {
      final now = DateTime(2026, 12, 10, 1, 5);
      final user = UserModel(
        uid: 'u1',
        email: 'warung@kasirku.id',
        namaToko: 'Warung Berkah',
        alamatToko: 'Jl. Raya Serang No. 14',
        createdAt: now,
      );
      expect(UserModel.fromMap(user.toMap()), user);
      expect(user.copyWith(namaToko: 'Toko Baru').namaToko, 'Toko Baru');

      final product = ProductModel(
        id: 'p1',
        barcode: '8990001112223',
        nama: 'Indomie Goreng Original',
        kategori: 'Makanan',
        harga: 3500,
        stok: 3,
        minStok: 5,
        updatedAt: now,
      );
      expect(product.isLowStock, isTrue);
      expect(ProductModel.fromMap(product.toMap()), product);

      final cartItem = CartItemModel(product: product, qty: 4);
      expect(cartItem.subtotal, 14000);
      expect(CartItemModel.fromJson(cartItem.toJson()), cartItem);

      final trx = TransactionModel(
        id: 't1',
        invoiceCode: '#TRX-024',
        items: [cartItem],
        total: 14000,
        bayar: 20000,
        kembalian: 6000,
        tanggal: now,
        isSynced: false,
      );
      final sqliteMap = trx.toMap();
      expect(sqliteMap['items'], isA<String>());
      expect(sqliteMap['isSynced'], 0);
      expect(TransactionModel.fromMap(sqliteMap), trx);

      final jsonMap = trx.copyWith(isSynced: true).toJson();
      expect(jsonMap['items'], isA<List<dynamic>>());
      expect(jsonMap['isSynced'], isTrue);
      expect(TransactionModel.fromJson(jsonMap).isSynced, isTrue);
    });
  });

  group('Phase 3 Auth Views & Routing', () {
    tearDown(() {
      Get.reset();
    });

    testWidgets('boots to /login when signed out and validates login & register forms',
        (tester) async {
      expect(AppPages.initial, AppRoutes.login);

      await tester.pumpWidget(const KasirkuApp());
      await tester.pumpAndSettle();

      expect(find.text('KASIRKU'), findsOneWidget);
      expect(find.text('Masuk ke KASIRKU'), findsOneWidget);
      expect(find.text('Masuk dengan Google'), findsOneWidget);

      // Submit empty form shows Indonesian validation errors
      await tester.tap(find.text('Masuk ke KASIRKU'));
      await tester.pumpAndSettle();
      expect(find.text('Email wajib diisi'), findsOneWidget);
      expect(find.text('Kata sandi wajib diisi'), findsOneWidget);

      // Entering valid email displays the green valid checkmark badge
      await tester.enterText(
        find.byType(TextFormField).first,
        'warung.berkah@gmail.com',
      );
      await tester.pumpAndSettle();
      expect(find.bySemanticsLabel('Input valid'), findsOneWidget);

      // Navigate to Register screen
      await tester.ensureVisible(find.text('Daftar Sekarang'));
      await tester.tap(find.text('Daftar Sekarang'));
      await tester.pumpAndSettle();

      expect(find.text('Daftar Akun Warung'), findsOneWidget);
      expect(find.text('Nama Warung'), findsOneWidget);
      expect(find.text('Konfirmasi Kata Sandi'), findsOneWidget);
    });
  });

  group('Phase 4 Product CRUD & Filters', () {
    tearDown(() {
      Get.reset();
    });

    testWidgets('ProductListView filters, low-stock badge, and ProductFormView validation work',
        (tester) async {
      final controller = Get.put<ProductController>(ProductController());
      final now = DateTime(2026, 12, 10, 2, 20);
      controller.products.assignAll([
        ProductModel(
          id: 'p1',
          barcode: '8991234560012',
          nama: 'Minyak Goreng Bimoli 1L',
          kategori: 'Sembako',
          harga: 18500,
          stok: 3,
          minStok: 5,
          updatedAt: now,
        ),
        ProductModel(
          id: 'p2',
          barcode: '8998866200578',
          nama: 'Indomie Goreng Original',
          kategori: 'Makanan',
          harga: 3500,
          stok: 42,
          minStok: 5,
          updatedAt: now,
        ),
      ]);
      controller.setFilter(ProductController.filterAll);

      // Verify barcode lookup
      expect(
        controller.findByBarcode('8998866200578')?.nama,
        'Indomie Goreng Original',
      );
      expect(controller.lowStockCount, 1);

      await tester.pumpWidget(
        const KasirkuApp(initialRoute: AppRoutes.products),
      );
      await tester.pumpAndSettle();

      expect(find.text('Kelola Produk'), findsOneWidget);
      expect(find.text('2 Produk Terdaftar'), findsOneWidget);
      expect(find.text('1 Stok Menipis'), findsOneWidget);
      expect(find.text('Minyak Goreng Bimoli 1L'), findsOneWidget);
      expect(find.text('Indomie Goreng Original'), findsOneWidget);

      // Filter by "Stok Menipis"
      await tester.tap(find.text('Stok Menipis'));
      await tester.pumpAndSettle();
      expect(find.text('Minyak Goreng Bimoli 1L'), findsOneWidget);
      expect(find.text('Indomie Goreng Original'), findsNothing);

      // Open Add Product form via yellow pill FAB
      await tester.tap(find.text('+ Produk Baru'));
      await tester.pumpAndSettle();

      expect(find.text('Tambah Produk Baru'), findsOneWidget);
      expect(find.text('Kode Barcode Produk'), findsOneWidget);
      expect(
        find.text('Notifikasi otomatis muncul jika stok ≤ 5'),
        findsOneWidget,
      );

      // Submit empty form shows Indonesian validation messages
      await tester.tap(find.text('Simpan Produk'));
      await tester.pumpAndSettle();
      expect(find.text('Kode barcode wajib diisi'), findsOneWidget);
      expect(find.text('Nama produk wajib diisi'), findsOneWidget);
      expect(find.text('Harga produk wajib diisi'), findsOneWidget);
    });
  });

  group('Phase 5 POS & Cart Checkout', () {
    tearDown(() {
      Get.reset();
    });

    testWidgets(
      'PosView adds items with stock cap, opens CartCheckoutView, calculates change, and completes checkout',
      (tester) async {
        final productController = Get.put<ProductController>(
          ProductController(),
        );
        final cartController = Get.put<CartController>(CartController());
        final now = DateTime(2026, 12, 10, 2, 30);

        productController.products.assignAll([
          ProductModel(
            id: 'p1',
            barcode: '8998866200578',
            nama: 'Indomie Goreng Original',
            kategori: 'Makanan',
            harga: 3500,
            stok: 2,
            minStok: 5,
            updatedAt: now,
          ),
          ProductModel(
            id: 'p2',
            barcode: '8886008101053',
            nama: 'Aqua Botol 600ml',
            kategori: 'Minuman',
            harga: 4000,
            stok: 10,
            minStok: 5,
            updatedAt: now,
          ),
        ]);
        productController.setFilter(ProductController.filterAll);

        await tester.pumpWidget(
          const KasirkuApp(initialRoute: AppRoutes.pos),
        );
        await tester.pumpAndSettle();

        expect(find.text('KASIRKU'), findsOneWidget);
        expect(find.text('Indomie Goreng Original'), findsOneWidget);
        expect(find.text('+ Tambah'), findsNWidgets(2));

        // Add Indomie Goreng twice (reaches stock cap = 2)
        await tester.tap(find.text('+ Tambah').first);
        await tester.pumpAndSettle();
        expect(find.text('1 Item'), findsOneWidget);
        expect(find.text('Bayar'), findsOneWidget);

        await tester.tap(find.bySemanticsLabel('Tambah Indomie Goreng Original'));
        await tester.pumpAndSettle();
        expect(cartController.totalItems, 2);
        expect(cartController.totalPrice, 7000);

        // Attempting to exceed stock = 2 is blocked cleanly
        expect(cartController.incrementQty('p1'), isFalse);
        expect(cartController.totalItems, 2);

        // Open Cart & Checkout screen via sticky blue bar
        await tester.tap(find.text('Bayar'));
        await tester.pumpAndSettle();

        expect(find.text('Keranjang (2 Item)'), findsOneWidget);
        expect(find.text('Pembayaran Tunai'), findsOneWidget);
        expect(find.text('Selesaikan & Cetak Struk'), findsOneWidget);

        // Tap quick-cash Rp 20.000 -> Kembalian Rp 13.000
        await tester.ensureVisible(find.text('Rp 20.000'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Rp 20.000'));
        await tester.pumpAndSettle();
        expect(cartController.cashReceived.value, 20000);
        expect(cartController.changeAmount, 13000);
        expect(find.text('Rp 13.000'), findsOneWidget);

        // Complete checkout -> decrements stock, clears cart, opens /receipt-detail
        await tester.tap(find.text('Selesaikan & Cetak Struk'));
        await tester.pumpAndSettle();

        expect(cartController.isEmpty, isTrue);
        expect(productController.products.first.stok, 0);
        expect(Get.currentRoute, AppRoutes.receiptDetail);
        expect(find.text('Struk Transaksi'), findsOneWidget);
        expect(find.text('✓ Lunas'), findsOneWidget);
        expect(find.text('Bagikan Struk (PDF / WhatsApp)'), findsOneWidget);
      },
    );
  });

  group('Phase 6 Receipt PDF, Daily Report & Account', () {
    tearDown(() {
      Get.reset();
    });

    test('ReceiptService generates valid thermal PDF bytes offline', () async {
      final now = DateTime(2026, 12, 10, 3, 45);
      final product = ProductModel(
        id: 'p1',
        barcode: '8998866200578',
        nama: 'Indomie Goreng Original',
        kategori: 'Makanan',
        harga: 3500,
        stok: 40,
        minStok: 5,
        updatedAt: now,
      );
      final trx = TransactionModel(
        id: 't1',
        invoiceCode: '#TRX-024',
        items: [CartItemModel(product: product, qty: 2)],
        total: 7000,
        bayar: 20000,
        kembalian: 13000,
        tanggal: now,
        isSynced: false,
      );

      final bytes = await ReceiptService().buildReceiptPdf(
        trx,
        shopName: 'Warung Berkah',
        shopAddress: 'Jl. Raya Serang No. 14',
      );
      expect(bytes.length, greaterThan(500));
      // PDF files start with ASCII "%PDF"
      expect(String.fromCharCodes(bytes.take(4)), '%PDF');
    });

    testWidgets(
      'DailyReportView computes KPIs, opens ReceiptDetailView, and AccountView renders cleanly',
      (tester) async {
        final now = DateTime(2026, 12, 10, 3, 45);
        final reportController = Get.put<ReportController>(ReportController());
        final product = ProductModel(
          id: 'p1',
          barcode: '8998866200578',
          nama: 'Indomie Goreng Original',
          kategori: 'Makanan',
          harga: 3500,
          stok: 40,
          minStok: 5,
          updatedAt: now,
        );
        final trx = TransactionModel(
          id: 't1',
          invoiceCode: '#TRX-024',
          items: [CartItemModel(product: product, qty: 3)],
          total: 10500,
          bayar: 20000,
          kembalian: 9500,
          tanggal: now,
          isSynced: false,
        );
        reportController.transactions.assignAll([trx]);

        expect(reportController.dailyRevenue, 10500);
        expect(reportController.transactionCount, 1);
        expect(reportController.totalItemsSold, 3);
        expect(reportController.unsyncedCount, 1);

        await tester.pumpWidget(
          const KasirkuApp(initialRoute: AppRoutes.report),
        );
        await tester.pumpAndSettle();

        expect(find.text('Laporan Harian'), findsOneWidget);
        expect(find.text('Total Omzet'), findsOneWidget);
        expect(find.text('Rp 10.500'), findsWidgets);
        expect(find.text('#TRX-024'), findsOneWidget);
        expect(find.text('Offline'), findsOneWidget);

        // Tap transaction row -> opens ReceiptDetailView
        await tester.tap(find.text('#TRX-024'));
        await tester.pumpAndSettle();
        expect(find.text('Struk Transaksi'), findsOneWidget);
        expect(find.text('✓ Lunas'), findsOneWidget);
        expect(find.text('Cetak Struk'), findsOneWidget);

        // Navigate back and switch to Account tab
        Get.back<void>();
        await tester.pumpAndSettle();
        await tester.tap(find.text('Akun'));
        await tester.pumpAndSettle();

        expect(find.text('Akun Warung'), findsOneWidget);
        expect(find.text('Tes Notifikasi Stok'), findsOneWidget);
        expect(find.text('Keluar Akun (Logout)'), findsOneWidget);
      },
    );
  });

  group('Phase 8 Persistent Bottom Nav & 360x800 Zero-Overlap Audit', () {
    tearDown(() {
      Get.reset();
    });

    testWidgets(
      'KasirkuBottomNav stays stationary across all 4 tabs with zero overlap/overflow on 360x800',
      (tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final now = DateTime(2026, 12, 10, 4, 15);
        await tester.pumpWidget(
          const KasirkuApp(initialRoute: AppRoutes.main),
        );
        await tester.pumpAndSettle();

        final productController = Get.find<ProductController>();
        final cartController = Get.find<CartController>();
        final reportController = Get.find<ReportController>();
        final navController = Get.find<MainNavController>();

        final longProduct = ProductModel(
          id: 'p_long',
          barcode: '8991234567890',
          nama: 'Minyak Goreng Kelapa Sawit Kemasan Ekonomis Premium 2 Liter',
          kategori: 'Sembako',
          harga: 38500,
          stok: 3,
          minStok: 5,
          updatedAt: now,
        );
        productController.products.assignAll([longProduct]);
        productController.setFilter(ProductController.filterAll);
        cartController.addToCart(longProduct);
        reportController.transactions.assignAll([
          TransactionModel(
            id: 't_big',
            invoiceCode: '#TRX-999',
            items: [CartItemModel(product: longProduct, qty: 2)],
            total: 125500000,
            bayar: 130000000,
            kembalian: 4500000,
            tanggal: now,
            isSynced: false,
          ),
        ]);
        await tester.pumpAndSettle();

        // Exactly ONE persistent KasirkuBottomNav in the widget tree
        expect(find.byType(KasirkuBottomNav), findsOneWidget);
        final navRectPos = tester.getRect(find.byType(KasirkuBottomNav));

        // Sticky Cart Bar in PosView sits strictly ABOVE KasirkuBottomNav
        final bayarRect = tester.getRect(find.text('Bayar'));
        expect(bayarRect.bottom, lessThanOrEqualTo(navRectPos.top));

        // Switch to Produk tab -> bottom nav does not move, FAB sits strictly above nav
        await tester.tap(find.text('Produk'));
        await tester.pumpAndSettle();
        expect(navController.currentIndex.value, MainNavController.tabProducts);
        expect(find.byType(KasirkuBottomNav), findsOneWidget);
        final navRectProducts = tester.getRect(find.byType(KasirkuBottomNav));
        expect(navRectProducts, navRectPos);

        final fabRect = tester.getRect(find.text('+ Produk Baru'));
        expect(fabRect.bottom, lessThanOrEqualTo(navRectProducts.top));

        // Switch to Laporan tab -> large Rp 125.500.000 & 3-col stat bar render cleanly
        await tester.tap(find.text('Laporan'));
        await tester.pumpAndSettle();
        expect(navController.currentIndex.value, MainNavController.tabReport);
        expect(tester.getRect(find.byType(KasirkuBottomNav)), navRectPos);
        expect(find.text('Laporan Harian'), findsOneWidget);

        // Switch to Akun tab -> renders cleanly with stationary bottom nav
        await tester.tap(find.text('Akun'));
        await tester.pumpAndSettle();
        expect(navController.currentIndex.value, MainNavController.tabAccount);
        expect(tester.getRect(find.byType(KasirkuBottomNav)), navRectPos);
        expect(find.text('Akun Warung'), findsOneWidget);
      },
    );
  });

  group('Phase 9 Auth Loading Isolation & Google Sign-In Cancel Handling', () {
    tearDown(() {
      Get.reset();
    });

    testWidgets(
      'logout resets all loading states before navigating to /login and Google cancel leaves zero errors',
      (tester) async {
        final fakeAuthService = _FakeGoogleCancelAuthService();
        Get.put<AuthService>(fakeAuthService, permanent: true);

        await tester.pumpWidget(
          const KasirkuApp(initialRoute: AppRoutes.account),
        );
        await tester.pumpAndSettle();

        final authController = Get.find<AuthController>();
        expect(authController.isEmailLoading.value, isFalse);
        expect(authController.isGoogleLoading.value, isFalse);
        expect(authController.isLogoutLoading.value, isFalse);
        expect(find.byType(CircularProgressIndicator), findsNothing);

        // Perform logout -> navigates to /login with ZERO lingering spinners
        await authController.logout();
        await tester.pumpAndSettle();

        expect(Get.currentRoute, AppRoutes.login);
        expect(authController.isEmailLoading.value, isFalse);
        expect(authController.isGoogleLoading.value, isFalse);
        expect(authController.isLogoutLoading.value, isFalse);
        expect(find.byType(CircularProgressIndicator), findsNothing);

        // Tap Google Sign-In when user cancels popup -> returns cleanly without error
        await authController.loginWithGoogle();
        await tester.pumpAndSettle();

        expect(authController.isGoogleLoading.value, isFalse);
        expect(authController.errorMessage.value, isEmpty);
        expect(find.byType(CircularProgressIndicator), findsNothing);
      },
    );
  });

  group('Phase 10 Recently Scanned Auto-Pin to Top in POS', () {
    tearDown(() {
      Get.reset();
    });

    testWidgets(
      'scanned items float to index 0 of posDisplayProducts, show Baru Discan badge, reset mismatched filters, and restore order on clearCart',
      (tester) async {
        final now = DateTime(2026, 12, 10, 20, 30);
        await tester.pumpWidget(
          const KasirkuApp(initialRoute: AppRoutes.main),
        );
        await tester.pumpAndSettle();

        final productController = Get.find<ProductController>();
        final cartController = Get.find<CartController>();

        final prodA = ProductModel(
          id: 'p_a',
          barcode: '1111',
          nama: 'Aqua Botol 600ml',
          kategori: 'Minuman',
          harga: 4000,
          stok: 20,
          minStok: 5,
          updatedAt: now,
        );
        final prodB = ProductModel(
          id: 'p_b',
          barcode: '2222',
          nama: 'Bimoli 1L',
          kategori: 'Sembako',
          harga: 18500,
          stok: 10,
          minStok: 5,
          updatedAt: now,
        );
        final prodC = ProductModel(
          id: 'p_c',
          barcode: '3333',
          nama: 'Chitato Sapi Panggang',
          kategori: 'Makanan',
          harga: 11000,
          stok: 15,
          minStok: 5,
          updatedAt: now,
        );

        productController.products.assignAll([prodA, prodB, prodC]);
        productController.setFilter('Minuman');
        productController.setSearchQuery('Aqua');
        await tester.pumpAndSettle();

        // Scan prodC (Makanan) while filter is Minuman + search "Aqua"
        expect(cartController.addToCart(prodC, fromScan: true), isTrue);
        productController.ensureProductVisibleAfterScan(prodC);
        await tester.pumpAndSettle();

        // Filter reset to Semua, search cleared, prodC pinned at index 0
        expect(productController.selectedFilter.value, ProductController.filterAll);
        expect(productController.searchQuery.value, isEmpty);
        expect(
          productController.posDisplayProducts.map((p) => p.id).toList(),
          ['p_c', 'p_a', 'p_b'],
        );
        // Product management default order remains untouched
        expect(
          productController.filteredProducts.map((p) => p.id).toList(),
          ['p_a', 'p_b', 'p_c'],
        );

        // Visual verification: Baru Discan badge appears and prodC sits above prodA
        expect(find.text('Baru Discan'), findsOneWidget);
        expect(
          tester.getTopLeft(find.text('Chitato Sapi Panggang')).dy,
          lessThan(tester.getTopLeft(find.text('Aqua Botol 600ml')).dy),
        );

        // Scan prodB -> moves to index 0 ahead of prodC
        cartController.addToCart(prodB, fromScan: true);
        await tester.pumpAndSettle();
        expect(
          productController.posDisplayProducts.map((p) => p.id).toList(),
          ['p_b', 'p_c', 'p_a'],
        );

        // Decrement prodB to 0 -> removed from recentlyScannedIds
        cartController.decrementQty(prodB.id);
        await tester.pumpAndSettle();
        expect(cartController.recentlyScannedIds, ['p_c']);
        expect(
          productController.posDisplayProducts.map((p) => p.id).toList(),
          ['p_c', 'p_a', 'p_b'],
        );

        // Clear cart -> restores default catalog order and hides Baru Discan badge
        cartController.clearCart();
        await tester.pumpAndSettle();
        expect(cartController.recentlyScannedIds, isEmpty);
        expect(
          productController.posDisplayProducts.map((p) => p.id).toList(),
          ['p_a', 'p_b', 'p_c'],
        );
        expect(find.text('Baru Discan'), findsNothing);
      },
    );
  });

  group('Phase 11 Monthly Report', () {
    tearDown(() {
      Get.reset();
    });

    testWidgets(
      'switches between Harian & Bulanan on 360x800, computes dailyBreakdown, drills down to daily, and navigates across years',
      (tester) async {
        tester.view.physicalSize = const Size(360, 800);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final reportController = Get.put<ReportController>(ReportController());
        final sampleProduct = ProductModel(
          id: 'p_m1',
          barcode: '8998866200578',
          nama: 'Indomie Goreng Original',
          kategori: 'Makanan',
          harga: 5000,
          stok: 50,
          minStok: 5,
          updatedAt: DateTime(2026, 12, 10),
        );

        final dec10a = TransactionModel(
          id: 't_m1',
          invoiceCode: '#TRX-101',
          items: [CartItemModel(product: sampleProduct, qty: 4)],
          total: 20000,
          bayar: 20000,
          kembalian: 0,
          tanggal: DateTime(2026, 12, 10, 14, 15),
          isSynced: true,
        );
        final dec10b = TransactionModel(
          id: 't_m2',
          invoiceCode: '#TRX-102',
          items: [CartItemModel(product: sampleProduct, qty: 2)],
          total: 10000,
          bayar: 10000,
          kembalian: 0,
          tanggal: DateTime(2026, 12, 10, 9, 30),
          isSynced: false,
        );
        final dec05 = TransactionModel(
          id: 't_m3',
          invoiceCode: '#TRX-098',
          items: [CartItemModel(product: sampleProduct, qty: 4)],
          total: 20000,
          bayar: 50000,
          kembalian: 30000,
          tanggal: DateTime(2026, 12, 5, 16, 45),
          isSynced: true,
        );

        reportController.selectedDate.value = DateTime(2026, 12, 10);
        reportController.selectedMonth.value = DateTime(2026, 12, 1);
        reportController.transactions.assignAll([dec10a, dec10b, dec05]);

        await tester.pumpWidget(
          const KasirkuApp(initialRoute: AppRoutes.report),
        );
        await tester.pumpAndSettle();

        // Default opens in Daily mode
        expect(reportController.selectedPeriod.value, ReportPeriod.daily);
        expect(find.text('Laporan Harian'), findsOneWidget);
        expect(find.text('Total Omzet'), findsOneWidget);

        // Tap 'Bulanan' toggle -> switches to Monthly mode cleanly on 360x800
        await tester.tap(find.text('Bulanan'));
        await tester.pumpAndSettle();

        expect(reportController.selectedPeriod.value, ReportPeriod.monthly);
        expect(find.text('Laporan Bulanan'), findsOneWidget);
        expect(find.text('Total Omzet'), findsOneWidget);
        expect(find.text('Rekap Per Hari'), findsOneWidget);
        expect(find.text('2 Hari'), findsOneWidget);
        expect(reportController.dailyBreakdown.length, 2);
        expect(reportController.dailyRevenue, 50000);
        expect(reportController.averageDailyRevenue, 25000);
        expect(reportController.maxDailyRevenueInMonth, 30000);
        expect(
          find.text('Rata-rata/Hari: Rp 25.000 • 2 Hari Aktif'),
          findsOneWidget,
        );

        // Drill down by tapping the '5 Des 2026' daily summary card
        await tester.ensureVisible(find.text('5 Des 2026'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('5 Des 2026'));
        await tester.pumpAndSettle();

        expect(reportController.selectedPeriod.value, ReportPeriod.daily);
        expect(find.text('Laporan Harian'), findsOneWidget);
        expect(reportController.selectedDate.value, DateTime(2026, 12, 5));

        // Switch back to Monthly, pick Jan 2026 via Month Picker dialog, and test cross-year (< / >)
        await tester.ensureVisible(find.text('Bulanan'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Bulanan'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(
          find.bySemanticsLabel('Pilih bulan dan tahun'),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.bySemanticsLabel('Pilih bulan dan tahun'));
        await tester.pumpAndSettle();
        expect(find.text('Pilih Bulan Laporan'), findsOneWidget);

        await tester.tap(find.text('Jan'));
        await tester.pumpAndSettle();
        expect(reportController.selectedMonth.value, DateTime(2026, 1, 1));
        expect(find.text('Januari 2026'), findsOneWidget);

        // Previous month crosses from Jan 2026 -> Des 2025
        await tester.tap(find.bySemanticsLabel('Bulan sebelumnya'));
        await tester.pumpAndSettle();
        expect(reportController.selectedMonth.value, DateTime(2025, 12, 1));
        expect(find.text('Desember 2025'), findsOneWidget);

        // Next month crosses back from Des 2025 -> Jan 2026
        await tester.tap(find.bySemanticsLabel('Bulan berikutnya'));
        await tester.pumpAndSettle();
        expect(reportController.selectedMonth.value, DateTime(2026, 1, 1));
        expect(find.text('Januari 2026'), findsOneWidget);
      },
    );
  });

  group('Phase 12 Multi-Account Data Isolation', () {
    tearDown(() {
      Get.reset();
    });

    testWidgets(
      'logout clears products, filteredProducts, cartItems, recentlyScannedIds, transactions, and globalUnsyncedCount',
      (tester) async {
        final localDb = await LocalDbService().init(uid: null);
        expect(localDb.activeUid, isNull);
        expect(localDb.isInitialized, isFalse);

        Get.put<LocalDbService>(localDb, permanent: true);
        final fakeAuthService = _FakeGoogleCancelAuthService();
        Get.put<AuthService>(fakeAuthService, permanent: true);
        final authController = Get.put<AuthController>(
          AuthController(authService: fakeAuthService),
          permanent: true,
        );

        await tester.pumpWidget(
          const KasirkuApp(initialRoute: AppRoutes.main),
        );
        await tester.pumpAndSettle();

        final productController = Get.find<ProductController>();
        final cartController = Get.find<CartController>();
        final reportController = Get.find<ReportController>();

        final now = DateTime(2026, 12, 11, 10, 0);
        final accountAProduct = ProductModel(
          id: 'acc_a_p1',
          barcode: '8991234567890',
          nama: 'Teh Botol Warung A',
          kategori: 'Minuman',
          harga: 5000,
          stok: 24,
          minStok: 5,
          updatedAt: now,
        );
        final accountATrx = TransactionModel(
          id: 'acc_a_trx1',
          invoiceCode: '#TRX-001',
          items: [CartItemModel(product: accountAProduct, qty: 2)],
          total: 10000,
          bayar: 10000,
          kembalian: 0,
          tanggal: now,
          isSynced: false,
        );

        // Simulate active Account A session data in memory
        authController.currentUser.value = UserModel(
          uid: 'uid_warung_a',
          email: 'warunga@example.com',
          namaToko: 'Warung A',
          createdAt: now,
        );
        productController.products.assignAll([accountAProduct]);
        productController.setFilter(ProductController.filterAll);
        cartController.addToCart(accountAProduct, fromScan: true);
        reportController.transactions.assignAll([accountATrx]);
        reportController.globalUnsyncedCount.value = 2;
        await tester.pumpAndSettle();

        // Pre-logout sanity assertions
        expect(productController.products, isNotEmpty);
        expect(productController.filteredProducts, isNotEmpty);
        expect(cartController.cartItems, isNotEmpty);
        expect(cartController.recentlyScannedIds, ['acc_a_p1']);
        expect(reportController.transactions, isNotEmpty);
        expect(reportController.globalUnsyncedCount.value, 2);

        // Logout -> must wipe all in-memory user data and route cleanly to /login
        await authController.logout();
        await tester.pumpAndSettle();

        expect(productController.products, isEmpty);
        expect(productController.filteredProducts, isEmpty);
        expect(cartController.cartItems, isEmpty);
        expect(cartController.recentlyScannedIds, isEmpty);
        expect(reportController.transactions, isEmpty);
        expect(reportController.globalUnsyncedCount.value, 0);
        expect(localDb.activeUid, isNull);
        expect(authController.currentUser.value, isNull);
        expect(authController.isAnyLoading, isFalse);
        expect(Get.currentRoute, AppRoutes.login);
      },
    );
  });
}

class _FakeGoogleCancelAuthService extends AuthService {
  @override
  Future<UserModel?> signInWithGoogle() async => null;

  @override
  Future<void> logout() async {}
}
