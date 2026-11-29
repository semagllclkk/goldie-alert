import 'package:flutter/foundation.dart';

import '../../../shared/models/gold_price.dart';
import 'gold_price_provider.dart';
import 'price_history_store.dart';

/// Sağlayıcıdan fiyat alır, saatlik ölçümleri saklar ve eskime durumunu yönetir.
class GoldRepository extends ChangeNotifier {
  GoldRepository(
    this._provider, {
    this.staleAfter = const Duration(minutes: 30),
    this._historyStore,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  final GoldPriceProvider _provider;
  final PriceHistoryStore? _historyStore;
  final DateTime Function() _now;

  /// Sağlayıcının güncelleme sıklığı dokümante edilmediği için seçilmiş geçici eşik.
  final Duration staleAfter;

  final List<PricePoint> _history = [];
  GoldPrice? _last;
  bool _historyLoaded = false;
  bool _historyDirty = false;

  static const _historyRetention = Duration(days: 8);
  static const _millisecondsPerHour = 60 * 60 * 1000;

  /// Son geçerli fiyat. Hata olsa da korunur.
  GoldPrice? get last => _last;
  List<PricePoint> get history => List.unmodifiable(_history);

  bool get isStale =>
      _last != null && _now().difference(_last!.fetchedAt) > staleAfter;

  /// Başarılıysa null, başarısızsa kullanıcıya gösterilecek mesajı döndürür.
  Future<String?> refresh() async {
    try {
      await _loadHistory();
      final price = await _provider.fetch();
      _last = price;
      _record(price);
      if (_historyDirty && _historyStore != null) {
        await _historyStore.save(history);
        _historyDirty = false;
      }
      return null;
    } on PriceHistoryStoreException catch (error) {
      debugPrint('Fiyat geçmişi saklama hatası: $error');
      return error.message;
    } on GoldPriceException catch (error) {
      debugPrint('Fiyat hatası: ${error.debugDetail}');
      return error.userMessage;
    } catch (error) {
      debugPrint('Beklenmeyen hata: $error');
      return 'Fiyat alınırken bir sorun oluştu.';
    } finally {
      notifyListeners();
    }
  }

  Future<void> _loadHistory() async {
    if (_historyLoaded || _historyStore == null) return;

    final loaded = await _historyStore.load();
    loaded.sort((a, b) => a.time.compareTo(b.time));
    _history
      ..clear()
      ..addAll(loaded);
    _pruneHistory();
    _historyLoaded = true;

    if (_history.isNotEmpty) {
      final latest = _history.last;
      _last ??= GoldPrice(
        symbol: 'GRAM_GOLD',
        buyPrice: latest.buy,
        sellPrice: latest.sell,
        currency: 'TRY',
        source: 'Cihazda kayıtlı geçmiş',
        fetchedAt: latest.time,
      );
    }
  }

  void _record(GoldPrice price) {
    final time = _now();
    if (_history.isNotEmpty) {
      final latest = _history.last;
      if (time.isBefore(latest.time)) return;

      final sameHour =
          time.toUtc().millisecondsSinceEpoch ~/ _millisecondsPerHour ==
          latest.time.toUtc().millisecondsSinceEpoch ~/ _millisecondsPerHour;
      if (sameHour) {
        if (latest.buy == price.buyPrice && latest.sell == price.sellPrice) {
          return;
        }
        _history[_history.length - 1] = PricePoint(
          time: time,
          buy: price.buyPrice,
          sell: price.sellPrice,
        );
        _historyDirty = true;
        return;
      }
    }

    _history.add(
      PricePoint(time: time, buy: price.buyPrice, sell: price.sellPrice),
    );
    _historyDirty = true;
    _pruneHistory();
  }

  void _pruneHistory() {
    final cutoff = _now().subtract(_historyRetention);
    final previousLength = _history.length;
    _history.removeWhere((point) => point.time.isBefore(cutoff));
    if (_history.length != previousLength) _historyDirty = true;
  }
}
