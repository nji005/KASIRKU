import 'package:get/get.dart';
import 'package:kasirku/bindings/auth_binding.dart';
import 'package:kasirku/bindings/main_binding.dart';
import 'package:kasirku/bindings/pos_binding.dart';
import 'package:kasirku/bindings/product_binding.dart';
import 'package:kasirku/bindings/report_binding.dart';
import 'package:kasirku/controllers/auth_controller.dart';
import 'package:kasirku/controllers/main_nav_controller.dart';
import 'package:kasirku/routes/app_routes.dart';
import 'package:kasirku/services/auth_service.dart';
import 'package:kasirku/views/auth/login_view.dart';
import 'package:kasirku/views/auth/register_view.dart';
import 'package:kasirku/views/main_shell_view.dart';
import 'package:kasirku/views/pos/cart_checkout_view.dart';
import 'package:kasirku/views/pos/scanner_view.dart';
import 'package:kasirku/views/product/product_form_view.dart';
import 'package:kasirku/views/report/receipt_detail_view.dart';

/// GetX named page registry for KASIRKU.
abstract final class AppPages {
  /// Automatically routes to `/main` (Persistent Shell) when a Firebase Auth
  /// session is already active, or to `/login` when signed out.
  static String get initial {
    if (Get.isRegistered<AuthController>()) {
      return Get.find<AuthController>().initialRoute;
    }
    if (Get.isRegistered<AuthService>()) {
      return Get.find<AuthService>().isLoggedIn
          ? AppRoutes.main
          : AppRoutes.login;
    }
    return AppRoutes.login;
  }

  static final List<GetPage<dynamic>> routes = [
    GetPage(
      name: AppRoutes.splash,
      page: () => const LoginView(),
      binding: AuthBinding(),
    ),
    GetPage(
      name: AppRoutes.login,
      page: () => const LoginView(),
      binding: AuthBinding(),
    ),
    GetPage(
      name: AppRoutes.register,
      page: () => const RegisterView(),
      binding: AuthBinding(),
    ),
    // Persistent Bottom-Navigation Shell routes
    GetPage(
      name: AppRoutes.main,
      page: () => const MainShellView(),
      binding: MainBinding(),
    ),
    GetPage(
      name: AppRoutes.pos,
      page: () => const MainShellView(
        initialTabIndex: MainNavController.tabPos,
      ),
      binding: MainBinding(),
    ),
    GetPage(
      name: AppRoutes.products,
      page: () => const MainShellView(
        initialTabIndex: MainNavController.tabProducts,
      ),
      binding: MainBinding(),
    ),
    GetPage(
      name: AppRoutes.report,
      page: () => const MainShellView(
        initialTabIndex: MainNavController.tabReport,
      ),
      binding: MainBinding(),
    ),
    GetPage(
      name: AppRoutes.account,
      page: () => const MainShellView(
        initialTabIndex: MainNavController.tabAccount,
      ),
      binding: MainBinding(),
    ),
    // Secondary detail & flow routes pushed above MainShellView (without bottom nav)
    GetPage(
      name: AppRoutes.cartCheckout,
      page: () => const CartCheckoutView(),
      binding: PosBinding(),
    ),
    GetPage(
      name: AppRoutes.scanner,
      page: () => const ScannerView(),
      binding: PosBinding(),
    ),
    GetPage(
      name: AppRoutes.productForm,
      page: () => const ProductFormView(),
      binding: ProductBinding(),
    ),
    GetPage(
      name: AppRoutes.receiptDetail,
      page: () => const ReceiptDetailView(),
      binding: ReportBinding(),
    ),
  ];
}
