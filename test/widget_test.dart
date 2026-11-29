import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:goldie_alert/app.dart';
import 'package:goldie_alert/core/constants/app_assets.dart';
import 'package:goldie_alert/core/utils/formatters.dart';
import 'package:goldie_alert/features/dashboard/data/gold_price_provider.dart';
import 'package:goldie_alert/features/dashboard/data/gold_repository.dart';
import 'package:goldie_alert/features/dashboard/data/mock_gold_repository.dart';
import 'package:goldie_alert/features/dashboard/data/price_history_store.dart';
import 'package:goldie_alert/features/history/data/historical_gold_price_provider.dart';
import 'package:goldie_alert/features/history/data/historical_gold_repository.dart';
import 'package:goldie_alert/shared/models/historical_gold_price.dart';
import 'package:goldie_alert/shared/models/gold_price.dart';
import 'package:goldie_alert/shared/widgets/weekly_gold_chart.dart';

class _FakeProvider implements GoldPriceProvider {
  _FakeProvider({this.error, this.fetchedAt});

  final String? error;
  final DateTime? fetchedAt;
  var fetchCount = 0;

  @override
  Future<GoldPrice> fetch() async {
    fetchCount++;
    if (error != null) {
      throw GoldPriceException(error!, debugDetail: 'test provider failure');
    }

    return GoldPrice(
      symbol: 'GRAM_GOLD',
      buyPrice: 6500,
      sellPrice: 6510,
      currency: 'TRY',
      source: 'Test kaynağı',
      fetchedAt: fetchedAt ?? DateTime(2026, 11, 28, 12),
    );
  }
}

class _MemoryPriceHistoryStore implements PriceHistoryStore {
  List<PricePoint> points = [];

  @override
  Future<List<PricePoint>> load() async => List.of(points);

  @override
  Future<void> save(List<PricePoint> points) async {
    this.points = List.of(points);
  }
}

class _FakeHistoricalGoldPriceProvider implements HistoricalGoldPriceProvider {
  @override
  Future<List<HistoricalGoldPricePoint>> fetch({required DateTime now}) async =>
      [];
}

HistoricalGoldRepository _testHistoricalRepository() =>
    HistoricalGoldRepository(_FakeHistoricalGoldPriceProvider());

void main() {
  setUpAll(() async {
    await initializeDateFormatting('tr_TR');
  });

  group('Formatters', () {
    test('yüzdeyi Türkçe biçimde yazar', () {
      expect(Formatters.percent(0.5), '+%0,50');
      expect(Formatters.percent(-0.6), '-%0,60');
      expect(Formatters.percent(0), '%0,00');
      expect(Formatters.percent(0.001), '%0,00');
    });

    test('parayı Türkçe biçimde yazar', () {
      expect(Formatters.money(6500), contains('6.500,00'));
      expect(Formatters.signedMoney(12.4), startsWith('+'));
    });
  });

  group('MockGoldRepository', () {
    test('48 nokta üretir ve alış her zaman satıştan düşüktür', () {
      final history = const MockGoldRepository().history();
      expect(history.length, 48);
      for (final p in history) {
        expect(p.buy, greaterThan(0));
        expect(p.buy, lessThan(p.sell));
      }
    });

    test('aynı zaman için aynı veriyi üretir', () {
      final now = DateTime(2026, 1, 1, 12);
      final a = const MockGoldRepository().history(now: now);
      final b = const MockGoldRepository().history(now: now);
      expect(a.last.buy, b.last.buy);
    });
  });

  group('GoldRepository', () {
    test('başarılı çekimde son fiyatı ve geçmişi tutar', () async {
      final repository = GoldRepository(_FakeProvider());

      expect(await repository.refresh(), isNull);
      expect(repository.last?.buyPrice, 6500);
      expect(repository.history, hasLength(1));
    });

    test('hata olursa mesaj döner ve son fiyat boş kalır', () async {
      final repository = GoldRepository(
        _FakeProvider(error: 'Fiyat alınamadı.'),
      );

      expect(await repository.refresh(), 'Fiyat alınamadı.');
      expect(repository.last, isNull);
    });

    test('eski fiyatı tespit eder', () async {
      final fetchedAt = DateTime(2026, 11, 28, 12);
      final repository = GoldRepository(
        _FakeProvider(fetchedAt: fetchedAt),
        now: () => fetchedAt.add(const Duration(hours: 1)),
      );

      await repository.refresh();

      expect(repository.isStale, isTrue);
    });

    test('geçmişi saklar, saatlik ölçer ve yeniden yükler', () async {
      final store = _MemoryPriceHistoryStore();
      var now = DateTime(2026, 11, 29, 12);
      final repository = GoldRepository(
        _FakeProvider(),
        historyStore: store,
        now: () => now,
      );

      expect(await repository.refresh(), isNull);
      now = now.add(const Duration(minutes: 30));
      expect(await repository.refresh(), isNull);
      expect(repository.history, hasLength(1));

      now = DateTime(2026, 11, 29, 13);
      expect(await repository.refresh(), isNull);
      expect(store.points, hasLength(2));

      final offlineRepository = GoldRepository(
        _FakeProvider(error: 'İnternet bağlantısı yok.'),
        historyStore: store,
        now: () => now,
      );
      expect(await offlineRepository.refresh(), 'İnternet bağlantısı yok.');
      expect(offlineRepository.history, hasLength(2));
      expect(offlineRepository.last?.source, 'Cihazda kayıtlı geçmiş');
    });
  });

  test('Cihaz deposu fiyat geçmişini saklayıp geri yükler', () async {
    SharedPreferences.setMockInitialValues({});
    final store = SharedPreferencesPriceHistoryStore();
    final points = [
      PricePoint(time: DateTime(2026, 11, 29, 12), buy: 6500, sell: 6510),
    ];

    await store.save(points);

    final restored = await store.load();
    expect(restored, hasLength(1));
    expect(restored.single.time, points.single.time);
    expect(restored.single.buy, points.single.buy);
    expect(restored.single.sell, points.single.sell);
  });

  testWidgets('Haftalık grafik eski ölçümleri dışarıda bırakır', (
    tester,
  ) async {
    final now = DateTime(2026, 11, 29, 12);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: WeeklyGoldChart(
            now: now,
            history: [
              HistoricalGoldPricePoint(
                time: now.subtract(const Duration(days: 8)),
                tryPerGram: 6400,
              ),
              HistoricalGoldPricePoint(
                time: now.subtract(const Duration(days: 6)),
                tryPerGram: 6500,
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('weekly-price-chart')), findsOneWidget);
    expect(find.text(Formatters.money(6500)), findsOneWidget);
    expect(find.text(Formatters.money(6400)), findsNothing);
  });

  testWidgets('Grafiğe dokununca seçilen spot fiyatı gösterilir', (
    tester,
  ) async {
    final now = DateTime(2026, 11, 29, 12);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: WeeklyGoldChart(
            now: now,
            history: [
              HistoricalGoldPricePoint(
                time: now.subtract(const Duration(hours: 2)),
                tryPerGram: 6000,
              ),
              HistoricalGoldPricePoint(
                time: now.subtract(const Duration(hours: 1)),
                tryPerGram: 6500,
              ),
              HistoricalGoldPricePoint(time: now, tryPerGram: 7000),
            ],
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(Formatters.money(7000)), findsOneWidget);
    final chartRect = tester.getRect(
      find.byKey(const Key('weekly-price-chart')),
    );
    await tester.tapAt(Offset(chartRect.left + 50, chartRect.bottom - 42));
    await tester.pumpAndSettle();

    expect(find.text(Formatters.money(6000)), findsOneWidget);
  });

  testWidgets('Tek günlük veri varsa seçilen spot fiyatı gösterilir', (
    tester,
  ) async {
    final now = DateTime(2026, 11, 29, 12);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: WeeklyGoldChart(
            now: now,
            history: [
              HistoricalGoldPricePoint(
                time: now.subtract(const Duration(days: 1)),
                tryPerGram: 6500,
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.byKey(const Key('weekly-price-chart')), findsOneWidget);
    expect(find.text(Formatters.money(6500)), findsOneWidget);
  });

  testWidgets('Ana ekran fiyatları, logoyu ve bildirimler sekmesini gösterir', (
    tester,
  ) async {
    // Gerçekçi bir telefon boyutu: 360x800 mantıksal piksel.
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      GoldieApp(
        repository: GoldRepository(_FakeProvider()),
        historyRepository: _testHistoricalRepository(),
        autoRefresh: false,
      ),
    );
    await tester.pumpAndSettle();

    expect(
      tester.widget<MaterialApp>(find.byType(MaterialApp)).title,
      'Goldie Alert',
    );
    final logo = find.bySemanticsLabel('Goldie Alert');
    expect(logo, findsOneWidget);
    expect(tester.getRect(logo).center.dx, closeTo(180, 1));
    expect(find.text('Kuyumcu alış (sen satarken)'), findsOneWidget);
    expect(find.text('Kuyumcu satış (sen alırken)'), findsOneWidget);
    expect(find.text('Bildirimler'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Test kaynağı'), 200);
    expect(find.text('Test kaynağı'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Alarm oluştur'), 200);
    final alarmButton = find.widgetWithText(FilledButton, 'Alarm oluştur');
    final alarmImage = find.descendant(
      of: alarmButton,
      matching: find.byType(Image),
    );
    expect(alarmImage, findsOneWidget);
    final image = tester.widget<Image>(alarmImage);
    expect((image.image as AssetImage).assetName, AppAssets.bell);

    await tester.tap(find.text('Bildirimler'));
    await tester.pumpAndSettle();
    expect(find.text('Alarm servisi kullanılamıyor.'), findsOneWidget);
  });

  testWidgets('Fiyat alınamazsa hata ve tekrar dene butonu gösterilir', (
    tester,
  ) async {
    await tester.pumpWidget(
      GoldieApp(
        repository: GoldRepository(_FakeProvider(error: 'Fiyat alınamadı.')),
        historyRepository: _testHistoricalRepository(),
        autoRefresh: false,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Fiyat alınamadı.'), findsOneWidget);
    expect(find.text('Tekrar dene'), findsOneWidget);
  });

  testWidgets('Uygulama yeniden açılınca fiyat otomatik yenilenir', (
    tester,
  ) async {
    final provider = _FakeProvider();

    await tester.pumpWidget(
      GoldieApp(
        repository: GoldRepository(provider),
        historyRepository: _testHistoricalRepository(),
      ),
    );
    await tester.pumpAndSettle();
    expect(provider.fetchCount, 1);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(provider.fetchCount, 2);
  });

  testWidgets('Fiyatlar uygulama açıkken dakikada bir yenilenir', (
    tester,
  ) async {
    final provider = _FakeProvider();

    await tester.pumpWidget(
      GoldieApp(
        repository: GoldRepository(provider),
        historyRepository: _testHistoricalRepository(),
      ),
    );
    await tester.pumpAndSettle();
    expect(provider.fetchCount, 1);

    await tester.pump(const Duration(minutes: 1));
    await tester.pumpAndSettle();

    expect(provider.fetchCount, 2);
  });
}
