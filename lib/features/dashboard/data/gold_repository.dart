import 'package:flutter/foundation.dart';

import '../../../shared/models/gold_price.dart';
import 'gold_price_provider.dart';

/// Sağlayıcıdan fiyat alır, oturum boyunca geçmiş tutar, hata ve eskime durumunu yönetir.
/// Geçmiş şimdilik yalnızca bellekte: uygulama kapanınca sıfırlanır.
class GoldRepository {
  GoldRepository(
    this._provider, {
    this.staleAfter = const Duration(minutes: 30),
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final GoldPriceProvider _provider;
  final DateTime Function() _now;

  /// Sağlayıcının güncelleme sıklığı dokümante edilmediği için seçilmiş geçici eşik.
  final Duration staleAfter;

  final List<PricePoint> _history = [];
  GoldPrice? _last;

  /// Son geçerli fiyat. Hata olsa da korunur.
  GoldPrice? get last => _last;
  List<PricePoint> get history => List.unmodifiable(_history);

  bool get isStale =>
      _last != null && _now().difference(_last!.fetchedAt) > staleAfter;

  /// Başarılıysa null, başarısızsa kullanıcıya gösterilecek mesajı döndürür.
  Future<String?> refresh() async {
    try {
      final price = await _provider.fetch();
      _last = price;
      if (_history.isEmpty || price.fetchedAt.isAfter(_history.last.time)) {
        _history.add(
          PricePoint(
            time: price.fetchedAt,
            buy: price.buyPrice,
            sell: price.sellPrice,
          ),
        );
      }
      return null;
    } on GoldPriceException catch (error) {
      debugPrint('Fiyat hatası: ${error.debugDetail}');
      return error.userMessage;
    } catch (error) {
      debugPrint('Beklenmeyen hata: $error');
      return 'Fiyat alınırken bir sorun oluştu.';
    }
  }
}
