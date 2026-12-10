import 'package:get/get.dart';
import 'package:kasirku/controllers/product_controller.dart';
import 'package:kasirku/services/auth_service.dart';
import 'package:kasirku/services/firestore_service.dart';
import 'package:kasirku/services/local_db_service.dart';
import 'package:kasirku/services/notification_service.dart';

/// GetX dependency binding for Product Management, Product Form, and Scanner routes.
class ProductBinding extends Bindings {
  @override
  void dependencies() {
    if (!Get.isRegistered<LocalDbService>()) {
      Get.put<LocalDbService>(LocalDbService(), permanent: true);
    }
    if (!Get.isRegistered<AuthService>()) {
      Get.put<AuthService>(AuthService(), permanent: true);
    }
    if (!Get.isRegistered<FirestoreService>()) {
      Get.put<FirestoreService>(FirestoreService(), permanent: true);
    }
    if (!Get.isRegistered<NotificationService>()) {
      Get.put<NotificationService>(NotificationService(), permanent: true);
    }
    if (!Get.isRegistered<ProductController>()) {
      Get.put<ProductController>(ProductController(), permanent: true);
    }
  }
}
