import 'package:get/get.dart';
import 'package:kasirku/bindings/auth_binding.dart';
import 'package:kasirku/controllers/report_controller.dart';
import 'package:kasirku/services/firestore_service.dart';
import 'package:kasirku/services/local_db_service.dart';
import 'package:kasirku/services/notification_service.dart';
import 'package:kasirku/services/receipt_service.dart';

/// GetX dependency binding for Daily Report, Receipt Detail, and Account routes.
class ReportBinding extends Bindings {
  @override
  void dependencies() {
    AuthBinding().dependencies();

    if (!Get.isRegistered<LocalDbService>()) {
      Get.put<LocalDbService>(LocalDbService(), permanent: true);
    }
    if (!Get.isRegistered<FirestoreService>()) {
      Get.put<FirestoreService>(FirestoreService(), permanent: true);
    }
    if (!Get.isRegistered<NotificationService>()) {
      Get.put<NotificationService>(NotificationService(), permanent: true);
    }
    if (!Get.isRegistered<ReceiptService>()) {
      Get.put<ReceiptService>(ReceiptService(), permanent: true);
    }
    if (!Get.isRegistered<ReportController>()) {
      Get.put<ReportController>(ReportController(), permanent: true);
    }
  }
}
