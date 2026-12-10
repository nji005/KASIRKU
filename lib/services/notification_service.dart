import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:kasirku/models/product_model.dart';

/// Handles Firebase Cloud Messaging (FCM) and instant local low-stock alerts
/// (`stok <= minStok`) via `flutter_local_notifications`.
class NotificationService extends GetxService {
  static const String lowStockChannelId = 'kasirku_low_stock_channel';
  static const String lowStockChannelName = 'Peringatan Stok Menipis';
  static const String lowStockChannelDesc =
      'Notifikasi instan saat stok produk mencapai batas minimum.';

  static const String generalChannelId = 'kasirku_general_channel';
  static const String generalChannelName = 'Info KASIRKU';
  static const String generalChannelDesc =
      'Pemberitahuan umum dan pesan push dari KASIRKU.';

  static const AndroidNotificationChannel _lowStockChannel =
      AndroidNotificationChannel(
    lowStockChannelId,
    lowStockChannelName,
    description: lowStockChannelDesc,
    importance: Importance.high,
  );

  static const AndroidNotificationChannel _generalChannel =
      AndroidNotificationChannel(
    generalChannelId,
    generalChannelName,
    description: generalChannelDesc,
    importance: Importance.defaultImportance,
  );

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  StreamSubscription<RemoteMessage>? _fcmForegroundSub;
  StreamSubscription<String>? _fcmRegisteredSub;
  String? _fcmRegistrationId;
  bool _isInitialized = false;

  bool get isInitialized => _isInitialized;
  bool get isFirebaseReady => Firebase.apps.isNotEmpty;
  String? get fcmRegistrationId => _fcmRegistrationId;

  /// Initializes local notification channels, requests notification permission,
  /// and attaches FCM foreground listeners when Firebase is configured.
  Future<NotificationService> init() async {
    if (_isInitialized) return this;

    try {
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinInit = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );
      const initSettings = InitializationSettings(
        android: androidInit,
        iOS: darwinInit,
        macOS: darwinInit,
      );

      await _localNotifications.initialize(settings: initSettings);

      final androidPlugin = _localNotifications
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.createNotificationChannel(_lowStockChannel);
      await androidPlugin?.createNotificationChannel(_generalChannel);
      await androidPlugin?.requestNotificationsPermission();

      _isInitialized = true;
    } catch (e) {
      debugPrint('NotificationService local init warning: $e');
    }

    await _initFcmSafely();
    return this;
  }

  Future<void> _initFcmSafely() async {
    if (!isFirebaseReady) return;
    try {
      final messaging = FirebaseMessaging.instance;
      await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );

      _fcmRegisteredSub?.cancel();
      _fcmRegisteredSub = messaging.onRegistered.listen((id) {
        _fcmRegistrationId = id;
      });
      await messaging.register();

      _fcmForegroundSub?.cancel();
      _fcmForegroundSub = FirebaseMessaging.onMessage.listen((message) {
        final notification = message.notification;
        if (notification == null) return;
        showGeneralNotification(
          title: notification.title ?? 'KASIRKU',
          body: notification.body ?? '',
          payload: message.data['route']?.toString(),
        );
      });
    } catch (e) {
      debugPrint('NotificationService FCM init warning: $e');
    }
  }

  /// Registers this device with FCM when Firebase is configured and returns
  /// the latest cached registration ID if already available.
  Future<String?> registerFcm() async {
    if (!isFirebaseReady) return null;
    try {
      await FirebaseMessaging.instance.register();
      return _fcmRegistrationId;
    } catch (e) {
      debugPrint('NotificationService registerFcm warning: $e');
      return null;
    }
  }

  /// Displays an immediate local notification when [product.stok] <= [product.minStok].
  Future<void> showLowStockAlert(ProductModel product) async {
    if (product.stok > product.minStok) return;

    if (!_isInitialized) {
      await init();
    }

    final isEmpty = product.stok <= 0;
    final title = isEmpty
        ? 'Stok Habis: ${product.nama}'
        : 'Stok Menipis: ${product.nama}';
    final body = isEmpty
        ? 'Stok produk ${product.nama} sudah habis (0). Segera restok barang!'
        : 'Sisa stok ${product.stok} (batas min. ${product.minStok}). Segera restok barang!';

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        lowStockChannelId,
        lowStockChannelName,
        channelDescription: lowStockChannelDesc,
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );

    try {
      await _localNotifications.show(
        id: product.id.hashCode & 0x7FFFFFFF,
        title: title,
        body: body,
        notificationDetails: details,
        payload: product.id,
      );
    } catch (e) {
      debugPrint('NotificationService showLowStockAlert warning: $e');
    }
  }

  /// Checks a list of products and triggers low-stock alerts for qualifying items.
  Future<void> showLowStockAlerts(List<ProductModel> products) async {
    for (final product in products) {
      if (product.isLowStock) {
        await showLowStockAlert(product);
      }
    }
  }

  Future<void> showGeneralNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    if (!_isInitialized) {
      await init();
    }

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        generalChannelId,
        generalChannelName,
        channelDescription: generalChannelDesc,
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
      ),
      iOS: DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      ),
    );

    try {
      await _localNotifications.show(
        id: DateTime.now().millisecondsSinceEpoch & 0x7FFFFFFF,
        title: title,
        body: body,
        notificationDetails: details,
        payload: payload,
      );
    } catch (e) {
      debugPrint('NotificationService showGeneralNotification warning: $e');
    }
  }

  @override
  void onClose() {
    _fcmForegroundSub?.cancel();
    _fcmRegisteredSub?.cancel();
    super.onClose();
  }
}
