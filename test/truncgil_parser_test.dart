import 'package:flutter_test/flutter_test.dart';

import 'package:goldie_alert/features/dashboard/data/gold_price_provider.dart';
import 'package:goldie_alert/features/dashboard/data/truncgil_gold_provider.dart';

Map<String, dynamic> _json({Object? buy = 5963.87, Object? sell = 5964.82}) => {
  'Update_Date': '2026-11-28 21:09:01',
  'GRA': {
    'Selling': sell,
    'Type': 'Gold',
    'Name': 'GRAMALTIN',
    'Change': 2.58,
    'Buying': buy,
  },
};

void main() {
  test('gerçek yanıt biçimini doğru eşler', () {
    final price = TruncgilGoldProvider.parse(_json());

    expect(price.buyPrice, 5963.87);
    expect(price.sellPrice, 5964.82);
    expect(price.currency, 'TRY');
    expect(price.isMock, isFalse);
    expect(price.fetchedAt.toUtc(), DateTime.utc(2026, 11, 28, 18, 9, 1));
  });

  test('string biçimindeki fiyatları da kabul eder', () {
    final price = TruncgilGoldProvider.parse(
      _json(buy: '5963.87', sell: '5964.82'),
    );

    expect(price.buyPrice, 5963.87);
  });

  test('geçersiz fiyatları reddeder', () {
    for (final buy in [null, 'abc', 0, -5]) {
      expect(
        () => TruncgilGoldProvider.parse(_json(buy: buy)),
        throwsA(isA<GoldPriceException>()),
      );
    }
  });

  test('alış satıştan yüksekse reddeder', () {
    expect(
      () => TruncgilGoldProvider.parse(_json(buy: 6000, sell: 5900)),
      throwsA(isA<GoldPriceException>()),
    );
  });

  test('GRA kaydı veya tarih yoksa reddeder', () {
    expect(
      () => TruncgilGoldProvider.parse({'Update_Date': '2026-11-28 21:09:01'}),
      throwsA(isA<GoldPriceException>()),
    );

    final noDate = _json()..remove('Update_Date');
    expect(
      () => TruncgilGoldProvider.parse(noDate),
      throwsA(isA<GoldPriceException>()),
    );
  });
}
