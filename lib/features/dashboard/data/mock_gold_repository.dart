import 'dart:math' as math;

import '../../../shared/models/gold_price.dart';

/// Faz 1 için SAHTE veri üretir. Gerçek altın fiyatı değildir.
/// Faz 2'de aynı arayüzle gerçek kaynaktan veri alan bir sınıfla değiştirilecek.
class MockGoldRepository {
  const MockGoldRepository();

  static const _intervalMinutes = 15;

  /// Eskiden yeniye sıralı [points] adet nokta üretir. Aynı girdi aynı çıktıyı verir.
  List<PricePoint> history({int points = 48, DateTime? now}) {
    final end = now ?? DateTime.now();
    return List.generate(points, (i) {
      final mid = 6500 + 40 * math.sin(i / 4) + 15 * math.cos(i / 1.7);
      final time = end.subtract(
        Duration(minutes: _intervalMinutes * (points - 1 - i)),
      );
      return PricePoint(
        time: time,
        buy: _round2(mid - 45),
        sell: _round2(mid + 45),
      );
    });
  }

  GoldPrice toPrice(PricePoint point) {
    return GoldPrice(
      symbol: 'GRAM_GOLD',
      buyPrice: point.buy,
      sellPrice: point.sell,
      currency: 'TRY',
      source: 'Demo (sahte veri)',
      fetchedAt: point.time,
      isMock: true,
    );
  }

  static double _round2(double v) => (v * 100).round() / 100;
}
