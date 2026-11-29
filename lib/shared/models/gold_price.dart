/// Uygulamanın standart fiyat modeli. Gerçek API yanıtları bu modele dönüştürülür.
///
/// [buyPrice]  = kuyumcu alış fiyatı  (sen altını satarken)
/// [sellPrice] = kuyumcu satış fiyatı (sen altını alırken)
class GoldPrice {
  final String symbol;
  final double buyPrice;
  final double sellPrice;
  final String currency;
  final String source;
  final DateTime fetchedAt;

  /// true ise veri gerçek değil, demo amaçlı üretilmiştir.
  final bool isMock;

  const GoldPrice({
    required this.symbol,
    required this.buyPrice,
    required this.sellPrice,
    required this.currency,
    required this.source,
    required this.fetchedAt,
    this.isMock = false,
  });
}

/// Fiyat geçmişindeki tek bir cihaz ölçümü.
class PricePoint {
  /// Uygulamanın fiyatı aldığı yerel zaman.
  final DateTime time;
  final double buy;
  final double sell;

  const PricePoint({required this.time, required this.buy, required this.sell});
}
