import 'package:get/get.dart';
import 'package:kasirku/controllers/product_controller.dart';
import 'package:kasirku/controllers/report_controller.dart';
import 'package:kasirku/routes/app_routes.dart';

/// GetX controller driving the persistent bottom navigation shell (`MainShellView`).
/// Keeps `KasirkuBottomNav` stationary while swapping tab bodies via `IndexedStack`.
class MainNavController extends GetxController {
  static const int tabPos = 0;
  static const int tabProducts = 1;
  static const int tabReport = 2;
  static const int tabAccount = 3;

  final RxInt currentIndex = tabPos.obs;

  /// Switches the active tab index and triggers lightweight refreshes where needed.
  void changeTab(int index) {
    final safeIndex = index.clamp(tabPos, tabAccount);
    currentIndex.value = safeIndex;

    if (safeIndex == tabReport && Get.isRegistered<ReportController>()) {
      Get.find<ReportController>().loadTransactions(showLoading: false);
    } else if ((safeIndex == tabPos || safeIndex == tabProducts) &&
        Get.isRegistered<ProductController>()) {
      final productCtrl = Get.find<ProductController>();
      if (productCtrl.products.isEmpty && !productCtrl.isLoading.value) {
        productCtrl.loadProducts(showLoading: false);
      }
    }
  }

  /// Jumps to the Produk tab pre-filtered to "Stok Menipis".
  void openLowStockProducts() {
    if (Get.isRegistered<ProductController>()) {
      Get.find<ProductController>().setFilter(ProductController.filterLowStock);
    }
    changeTab(tabProducts);
  }

  /// Jumps to the Akun tab inside the persistent shell.
  void openAccountTab() {
    changeTab(tabAccount);
  }

  /// Returns to the main persistent shell from any secondary route (e.g. Receipt/Cart)
  /// and activates [tabIndex] without recreating the shell when already in the stack.
  void returnToShell({int tabIndex = tabPos}) {
    changeTab(tabIndex);
    if (Get.currentRoute == AppRoutes.main) return;

    var reachedMain = false;
    Get.until((route) {
      if (route.settings.name == AppRoutes.main) {
        reachedMain = true;
        return true;
      }
      return route.isFirst;
    });

    if (!reachedMain && Get.currentRoute != AppRoutes.main) {
      Get.offAllNamed(AppRoutes.main);
    }
  }
}
