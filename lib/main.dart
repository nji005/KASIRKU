import 'package:firebase_core/firebase_core.dart';
import 'package:get/get.dart';
import 'package:kasirku/bindings/auth_binding.dart';
import 'package:kasirku/firebase_options.dart';
import 'package:kasirku/routes/app_pages.dart';
import 'package:kasirku/services/auth_service.dart';
import 'package:kasirku/services/firestore_service.dart';
import 'package:kasirku/services/local_db_service.dart';
import 'package:kasirku/services/notification_service.dart';
import 'package:kasirku/services/receipt_service.dart';
import 'package:kasirku/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await _bootstrapCoreServices();
  runApp(const KasirkuApp());
}

/// Safely initializes Firebase (with offline/local fallback if `firebase_options.dart`
/// or native Firebase config is not yet added) and registers core singleton services.
Future<void> _bootstrapCoreServices() async {
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
    }
  } catch (e) {
    debugPrint(
      'Firebase belum dikonfigurasi — berjalan dalam mode lokal/offline: $e',
    );
  }

  final authService = Get.put<AuthService>(AuthService(), permanent: true);
  await Get.putAsync<LocalDbService>(
    () => LocalDbService().init(uid: authService.currentUid),
    permanent: true,
  );
  Get.put<FirestoreService>(FirestoreService(), permanent: true);
  Get.put<ReceiptService>(ReceiptService(), permanent: true);
  await Get.putAsync<NotificationService>(
    () => NotificationService().init(),
    permanent: true,
  );
  AuthBinding().dependencies();
}

class KasirkuApp extends StatelessWidget {
  const KasirkuApp({super.key, this.initialRoute});

  final String? initialRoute;

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'KASIRKU',
      debugShowCheckedModeBanner: false,
      localizationsDelegates: const [
        DefaultMaterialLocalizations.delegate,
        DefaultWidgetsLocalizations.delegate,
      ],
      builder: (context, child) {
        return Theme(
          data: AppTheme.lightTheme,
          child: ScaffoldMessenger(
            child: child ?? const SizedBox.shrink(),
          ),
        );
      },
      initialRoute: initialRoute ?? AppPages.initial,
      getPages: AppPages.routes,
      defaultTransition: Transition.cupertino,
    );
  }
}
