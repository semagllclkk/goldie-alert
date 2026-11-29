import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'package:goldie_alert/app.dart';
import 'package:goldie_alert/core/constants/app_assets.dart';
import 'package:goldie_alert/core/utils/formatters.dart';
import 'package:goldie_alert/features/dashboard/data/gold_price_provider.dart';
import 'package:goldie_alert/features/dashboard/data/gold_repository.dart';
import 'package:goldie_alert/features/dashboard/data/mock_gold_repository.dart';
import 'package:goldie_alert/shared/models/gold_price.dart';
import 'package:goldie_alert/shared/widgets/placeholder_page.dart';

class _FakeProvider implements GoldPriceProvider {
  _FakeProvider({this.error, this.fetchedAt});

  final String? error;
  final DateTime? fetchedAt;

  @override
  Future<GoldPrice> fetch() async {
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
        autoRefresh: false,
      ),
    );
    await tester.pumpAndSettle();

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
    expect(
      find.descendant(
        of: find.byType(PlaceholderPage),
        matching: find.text('Bildirimler'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('Fiyat alınamazsa hata ve tekrar dene butonu gösterilir', (
    tester,
  ) async {
    await tester.pumpWidget(
      GoldieApp(
        repository: GoldRepository(_FakeProvider(error: 'Fiyat alınamadı.')),
        autoRefresh: false,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Fiyat alınamadı.'), findsOneWidget);
    expect(find.text('Tekrar dene'), findsOneWidget);
  });
}
