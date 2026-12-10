/// Named GetX route constants for KASIRKU.
abstract final class AppRoutes {
  static const String splash = '/splash';
  static const String login = '/login';
  static const String register = '/register';

  /// Primary persistent bottom-navigation shell hosting Kasir, Produk, Laporan, Akun.
  static const String main = '/main';
  static const String home = main;
  static const String pos = '/pos';
  static const String products = '/products';
  static const String report = '/report';
  static const String account = '/account';

  /// Secondary detail & modal routes pushed on top of `MainShellView` (no bottom nav).
  static const String cartCheckout = '/cart-checkout';
  static const String cart = cartCheckout;
  static const String scanner = '/scanner';
  static const String barcodeScanner = scanner;
  static const String productForm = '/product-form';
  static const String receiptDetail = '/receipt-detail';
  static const String receipt = receiptDetail;
}
