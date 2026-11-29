import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:goldie_alert/features/alarms/data/alarm_repository.dart';
import 'package:goldie_alert/features/alarms/data/price_alarm.dart';
import 'package:goldie_alert/features/alarms/presentation/alarms_page.dart';
import 'package:goldie_alert/features/settings/presentation/settings_page.dart';
import 'package:goldie_alert/shared/models/gold_price.dart';

class _MemoryAlarmStore implements AlarmStore {
  List<PriceAlarm> alarms = [];
  bool notificationsEnabled = false;

  @override
  Future<List<PriceAlarm>> loadAlarms() async => List.of(alarms);

  @override
  Future<bool> loadNotificationsEnabled() async => notificationsEnabled;

  @override
  Future<void> saveAlarms(List<PriceAlarm> alarms) async {
    this.alarms = List.of(alarms);
  }

  @override
  Future<void> saveNotificationsEnabled(bool enabled) async {
    notificationsEnabled = enabled;
  }
}

class _FakeNotifier implements PriceAlertNotifier {
  var granted = true;
  final alerts = <String>[];

  @override
  Future<bool> requestPermission() async => granted;

  @override
  Future<void> show({
    required int id,
    required String title,
    required String body,
  }) async {
    alerts.add(body);
  }
}

void main() {
  test(
    'hedef fiyatı görür ve tek kullanımlık alarmı bir kez tetikler',
    () async {
      final store = _MemoryAlarmStore();
      final notifier = _FakeNotifier();
      final repository = AlarmRepository(
        store: store,
        notifier: notifier,
        now: () => DateTime(2026, 11, 29, 15),
      );
      await repository.initialize();
      expect(await repository.setNotificationsEnabled(true), isTrue);
      await repository.addAlarm(
        priceKind: AlarmPriceKind.buy,
        direction: AlarmDirection.above,
        target: 6500,
      );

      final price = GoldPrice(
        symbol: 'GRAM_GOLD',
        buyPrice: 6500,
        sellPrice: 6510,
        currency: 'TRY',
        source: 'Test',
        fetchedAt: DateTime(2026, 11, 29, 15),
      );
      await repository.evaluate(price);
      await repository.evaluate(price);

      expect(notifier.alerts, hasLength(1));
      expect(repository.activeCount, 0);
      expect(repository.alarms.single.triggeredAt, isNotNull);
    },
  );

  test('bildirim izni verilmezse tercihi etkinleştirmez', () async {
    final store = _MemoryAlarmStore();
    final notifier = _FakeNotifier()..granted = false;
    final repository = AlarmRepository(store: store, notifier: notifier);
    await repository.initialize();

    expect(await repository.setNotificationsEnabled(true), isFalse);
    expect(repository.notificationsEnabled, isFalse);
    expect(store.notificationsEnabled, isFalse);
  });

  test('pasif koşulda alarm bildirim göndermez', () async {
    final notifier = _FakeNotifier();
    final repository = AlarmRepository(
      store: _MemoryAlarmStore(),
      notifier: notifier,
    );
    await repository.initialize();
    await repository.setNotificationsEnabled(true);
    await repository.addAlarm(
      priceKind: AlarmPriceKind.sell,
      direction: AlarmDirection.below,
      target: 6000,
    );

    await repository.evaluate(
      GoldPrice(
        symbol: 'GRAM_GOLD',
        buyPrice: 6500,
        sellPrice: 6510,
        currency: 'TRY',
        source: 'Test',
        fetchedAt: DateTime(2026, 11, 29, 15),
      ),
    );

    expect(notifier.alerts, isEmpty);
    expect(repository.activeCount, 1);
  });

  test('alarm depolaması uygulama yeniden açıldığında ayarları korur', () async {
    SharedPreferences.setMockInitialValues({});
    final store = SharedPreferencesAlarmStore();
    final alarm = PriceAlarm(
      id: 'alarm-1',
      priceKind: AlarmPriceKind.sell,
      direction: AlarmDirection.below,
      target: 6400,
      enabled: true,
      createdAt: DateTime(2026, 11, 29, 15),
    );
    await store.saveAlarms([alarm]);
    await store.saveNotificationsEnabled(true);

    final repository = AlarmRepository(
      store: store,
      notifier: _FakeNotifier(),
    );
    await repository.initialize();

    expect(repository.alarms.single.target, 6400);
    expect(repository.alarms.single.priceKind, AlarmPriceKind.sell);
    expect(repository.notificationsEnabled, isTrue);
  });

  testWidgets(
    'alarm formu hedefi kaydeder ve ayarlar bildirim iznini yönetir',
    (tester) async {
      final store = _MemoryAlarmStore();
      final notifier = _FakeNotifier();
      final repository = AlarmRepository(store: store, notifier: notifier);
      await repository.initialize();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: AlarmsPage(repository: repository)),
        ),
      );
      await tester.tap(find.byTooltip('Alarm ekle'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField), '6500');
      await tester.tap(find.text('Alarm kur'));
      await tester.pumpAndSettle();

      expect(repository.activeCount, 1);
      expect(find.text('Alış · sen satarken'), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(body: SettingsPage(alarmRepository: repository)),
        ),
      );
      expect(find.textContaining('Truncgil Finans’tan'), findsOneWidget);
      expect(find.text('Veri ve gizlilik'), findsOneWidget);
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();

      expect(repository.notificationsEnabled, isTrue);
      expect(store.notificationsEnabled, isTrue);
    },
  );
}
