import 'package:get/get.dart';
import 'package:kasirku/bindings/auth_binding.dart';
import 'package:kasirku/bindings/pos_binding.dart';
import 'package:kasirku/bindings/product_binding.dart';
import 'package:kasirku/bindings/report_binding.dart';
import 'package:kasirku/controllers/main_nav_controller.dart';

/// Unified GetX dependency binding for the persistent `MainShellView`.
/// Ensures Auth, Product, Cart, Report, and MainNav controllers remain alive
/// across all four primary tabs.
class MainBinding extends Bindings {
  @override
  void dependencies() {
    AuthBinding().dependencies();
    ProductBinding().dependencies();
    PosBinding().dependencies();
    ReportBinding().dependencies();

    if (!Get.isRegistered<MainNavController>()) {
      Get.put<MainNavController>(MainNavController(), permanent: true);
    }
  }
}
