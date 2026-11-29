import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/utils/formatters.dart';
import '../../../shared/models/gold_price.dart';
import 'price_alarm.dart';

abstract interface class AlarmStore {
  Future<List<PriceAlarm>> loadAlarms();
  Future<void> saveAlarms(List<PriceAlarm> alarms);
  Future<bool> loadNotificationsEnabled();
  Future<void> saveNotificationsEnabled(bool enabled);
}

class SharedPreferencesAlarmStore implements AlarmStore {
  static const _alarmsKey = 'price_alarms_v1';
  static const _notificationsKey = 'price_alarm_notifications_enabled_v1';

  @override
  Future<List<PriceAlarm>> loadAlarms() async {
    final preferences = await SharedPreferences.getInstance();
    final raw = preferences.getString(_alarmsKey);
    if (raw == null) return [];

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        throw const FormatException('Saved alarms must be a JSON list.');
      }
      return decoded.map((item) {
        if (item is! Map<String, dynamic>) {
          throw const FormatException('Invalid saved alarm entry.');
        }
        return PriceAlarm.fromJson(item);
      }).toList();
    } on FormatException catch (error) {
      throw AlarmStoreException(
        'Kaydedilmiş alarmlar okunamadı: ${error.message}',
      );
    }
  }

  @override
  Future<void> saveAlarms(List<PriceAlarm> alarms) async {
    final preferences = await SharedPreferences.getInstance();
    final value = jsonEncode(alarms.map((alarm) => alarm.toJson()).toList());
    if (!await preferences.setString(_alarmsKey, value)) {
      throw const AlarmStoreException('Alarmlar cihaza kaydedilemedi.');
    }
  }

  @override
  Future<bool> loadNotificationsEnabled() async {
    final preferences = await SharedPreferences.getInstance();
    return preferences.getBool(_notificationsKey) ?? false;
  }

  @override
  Future<void> saveNotificationsEnabled(bool enabled) async {
    final preferences = await SharedPreferences.getInstance();
    if (!await preferences.setBool(_notificationsKey, enabled)) {
      throw const AlarmStoreException('Bildirim tercihi cihaza kaydedilemedi.');
    }
  }
}

abstract interface class PriceAlertNotifier {
  Future<bool> requestPermission();

  Future<void> show({
    required int id,
    required String title,
    required String body,
  });
}

class AlarmRepository extends ChangeNotifier {
  AlarmRepository({
    required this._store,
    required this._notifier,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final AlarmStore _store;
  final PriceAlertNotifier _notifier;
  final DateTime Function() _now;
  List<PriceAlarm> _alarms = [];
  bool _notificationsEnabled = false;
  String? _notificationError;

  List<PriceAlarm> get alarms => List.unmodifiable(_alarms);
  bool get notificationsEnabled => _notificationsEnabled;
  String? get notificationError => _notificationError;
  int get activeCount => _alarms.where((alarm) => alarm.enabled).length;

  Future<void> initialize() async {
    _alarms = await _store.loadAlarms();
    _notificationsEnabled = await _store.loadNotificationsEnabled();
    notifyListeners();
  }

  Future<bool> setNotificationsEnabled(bool enabled) async {
    if (enabled && !await _notifier.requestPermission()) return false;
    await _store.saveNotificationsEnabled(enabled);
    _notificationsEnabled = enabled;
    _notificationError = null;
    notifyListeners();
    return true;
  }

  Future<void> addAlarm({
    required AlarmPriceKind priceKind,
    required AlarmDirection direction,
    required double target,
  }) async {
    if (!target.isFinite || target <= 0) {
      throw const AlarmStoreException('Hedef fiyat sıfırdan büyük olmalı.');
    }
    final now = _now();
    final alarm = PriceAlarm(
      id: '${now.microsecondsSinceEpoch}-${_alarms.length}',
      priceKind: priceKind,
      direction: direction,
      target: target,
      enabled: true,
      createdAt: now,
    );
    final updated = [alarm, ..._alarms];
    await _store.saveAlarms(updated);
    _alarms = updated;
    notifyListeners();
  }

  Future<void> setAlarmEnabled(String id, bool enabled) async {
    final updated = _alarms
        .map(
          (alarm) => alarm.id == id
              ? alarm.copyWith(enabled: enabled, clearTriggeredAt: enabled)
              : alarm,
        )
        .toList();
    await _store.saveAlarms(updated);
    _alarms = updated;
    notifyListeners();
  }

  Future<void> deleteAlarm(String id) async {
    final updated = _alarms.where((alarm) => alarm.id != id).toList();
    await _store.saveAlarms(updated);
    _alarms = updated;
    notifyListeners();
  }

  Future<void> evaluate(GoldPrice price) async {
    if (!_notificationsEnabled) return;

    for (final alarm in List<PriceAlarm>.of(_alarms)) {
      if (!alarm.enabled || !alarm.isReached(price.buyPrice, price.sellPrice)) {
        continue;
      }

      final reachedPrice = alarm.priceFor(price.buyPrice, price.sellPrice);
      await _notifier.show(
        id: alarm.id.hashCode & 0x7fffffff,
        title: 'Altın fiyat alarmı',
        body:
            '${_priceKindLabel(alarm.priceKind)} ${_directionLabel(alarm.direction)} '
            '${Formatters.money(alarm.target)} oldu. Güncel: '
            '${Formatters.money(reachedPrice)}.',
      );
      final updated = _alarms
          .map(
            (item) => item.id == alarm.id
                ? item.copyWith(enabled: false, triggeredAt: _now())
                : item,
          )
          .toList();
      await _store.saveAlarms(updated);
      _alarms = updated;
      notifyListeners();
    }
    _notificationError = null;
  }

  String _priceKindLabel(AlarmPriceKind kind) {
    return switch (kind) {
      AlarmPriceKind.buy => 'Alış fiyatı',
      AlarmPriceKind.sell => 'Satış fiyatı',
    };
  }

  String _directionLabel(AlarmDirection direction) {
    return switch (direction) {
      AlarmDirection.above => 'hedefin üzerine çıktı:',
      AlarmDirection.below => 'hedefin altına indi:',
    };
  }

  Future<void> checkPrice(GoldPrice price) async {
    try {
      await evaluate(price);
    } on PlatformException catch (error) {
      _notificationError =
          'Bildirim gönderilemedi: ${error.message ?? error.code}';
      debugPrint('Alarm bildirimi hatası: $error');
      notifyListeners();
    } on AlarmStoreException catch (error) {
      _notificationError = error.message;
      debugPrint('Alarm saklama hatası: $error');
      notifyListeners();
    } on PriceAlertException catch (error) {
      _notificationError = error.message;
      debugPrint('Alarm bildirimi hatası: $error');
      notifyListeners();
    } on Exception catch (error) {
      _notificationError = 'Alarm işlenirken bir hata oluştu.';
      debugPrint('Alarm işleme hatası: $error');
      notifyListeners();
    }
  }
}

class AlarmStoreException implements Exception {
  const AlarmStoreException(this.message);

  final String message;

  @override
  String toString() => message;
}

class PriceAlertException implements Exception {
  const PriceAlertException(this.message);

  final String message;

  @override
  String toString() => message;
}
