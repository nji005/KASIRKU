import 'package:get/get.dart';
import 'package:kasirku/bindings/auth_binding.dart';
import 'package:kasirku/bindings/product_binding.dart';
import 'package:kasirku/controllers/cart_controller.dart';

/// GetX dependency binding for POS & Cart/Checkout routes (`/pos`, `/cart`).
/// Injects [ProductController] and [CartController] alongside core services.
class PosBinding extends Bindings {
  @override
  void dependencies() {
    AuthBinding().dependencies();
    ProductBinding().dependencies();

    if (!Get.isRegistered<CartController>()) {
      Get.put<CartController>(CartController(), permanent: true);
    }
  }
}
