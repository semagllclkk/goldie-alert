import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import 'alarm_repository.dart';

class LocalNotificationService implements PriceAlertNotifier {
  LocalNotificationService({FlutterLocalNotificationsPlugin? plugin})
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;

  Future<void> _initialize() async {
    if (_initialized) return;
    final target = defaultTargetPlatform;
    if (target != TargetPlatform.android && target != TargetPlatform.iOS) {
      throw const PriceAlertException(
        'Alarm bildirimleri Android ve iOS cihazlarda kullanılabilir.',
      );
    }
    try {
      final initialized = await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('ic_gold_notification'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: false,
            requestBadgePermission: false,
            requestSoundPermission: false,
          ),
        ),
      );
      if (initialized != true) {
        throw const PriceAlertException('Alarm bildirimleri başlatılamadı.');
      }
      _initialized = true;
    } on PlatformException catch (error) {
      throw PriceAlertException(
        'Alarm bildirimleri başlatılamadı: ${error.message ?? error.code}',
      );
    } on MissingPluginException catch (error) {
      throw PriceAlertException(
        'Alarm bildirim eklentisi kullanılamıyor: $error',
      );
    }
  }

  @override
  Future<bool> requestPermission() async {
    await _initialize();
    try {
      if (defaultTargetPlatform == TargetPlatform.android) {
        final plugin = _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        return await plugin?.requestNotificationsPermission() ?? false;
      }
      final plugin = _plugin
          .resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin
          >();
      return await plugin?.requestPermissions(
            alert: true,
            badge: true,
            sound: true,
          ) ??
          false;
    } on PlatformException catch (error) {
      throw PriceAlertException(
        'Bildirim izni alınamadı: ${error.message ?? error.code}',
      );
    }
  }

  @override
  Future<void> show({
    required int id,
    required String title,
    required String body,
  }) async {
    await _initialize();
    try {
      await _plugin.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            'gold_price_alerts',
            'Altın fiyat alarmları',
            channelDescription: 'Hedef fiyatına ulaşan altın alarmları',
            importance: Importance.max,
            priority: Priority.high,
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentSound: true,
            presentBanner: true,
            presentList: true,
          ),
        ),
      );
    } on PlatformException catch (error) {
      throw PriceAlertException(
        'Alarm bildirimi gösterilemedi: ${error.message ?? error.code}',
      );
    }
  }
}
