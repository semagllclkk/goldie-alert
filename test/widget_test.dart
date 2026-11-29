import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:goldie_alert/app.dart';
import 'package:goldie_alert/core/utils/formatters.dart';
import 'package:goldie_alert/features/dashboard/data/mock_gold_repository.dart';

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

  testWidgets('Ana ekran alış ve satış kartlarını ve demo rozetini gösterir', (
    tester,
  ) async {
    // Gerçekçi bir telefon boyutu: 360x800 mantıksal piksel.
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(const GoldieApp());
    await tester.pump();

    expect(find.bySemanticsLabel('Goldie Alert'), findsOneWidget);
    expect(find.text('Kuyumcu alış (sen satarken)'), findsOneWidget);
    expect(find.text('Kuyumcu satış (sen alırken)'), findsOneWidget);
    expect(find.text('DEMO VERİ · gerçek fiyat değil'), findsOneWidget);
    expect(find.text('Alarmlar'), findsOneWidget); // alt navigasyon
  });
}
