import 'package:get/get.dart';
import 'package:kasirku/controllers/auth_controller.dart';
import 'package:kasirku/services/auth_service.dart';

/// GetX dependency binding for Authentication routes (`/login`, `/register`).
class AuthBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<AuthService>()) {
      Get.put<AuthService>(AuthService(), permanent: true);
    }
    if (!Get.isRegistered<AuthController>()) {
      Get.put<AuthController>(AuthController(), permanent: true);
    }
  }
}
