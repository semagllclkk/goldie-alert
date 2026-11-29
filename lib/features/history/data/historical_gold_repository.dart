import 'package:flutter/foundation.dart';

import '../../../shared/models/historical_gold_price.dart';
import 'historical_gold_price_provider.dart';

class HistoricalGoldRepository extends ChangeNotifier {
  HistoricalGoldRepository(this._provider, {DateTime Function()? now})
    : _now = now ?? DateTime.now;

  static const _cacheDuration = Duration(hours: 1);

  final HistoricalGoldPriceProvider _provider;
  final DateTime Function() _now;

  List<HistoricalGoldPricePoint> _points = const [];
  DateTime? _lastFetchedAt;
  Future<void>? _activeFetch;
  String? _error;
  bool _isLoading = false;

  List<HistoricalGoldPricePoint> get points => List.unmodifiable(_points);
  String? get error => _error;
  bool get isLoading => _isLoading;

  Future<void> refresh({bool force = false}) {
    final activeFetch = _activeFetch;
    if (activeFetch != null) return activeFetch;
    final lastFetchedAt = _lastFetchedAt;
    if (!force &&
        lastFetchedAt != null &&
        _now().difference(lastFetchedAt) < _cacheDuration) {
      return Future<void>.value();
    }

    _isLoading = true;
    _error = null;
    notifyListeners();
    final fetch = _fetch();
    _activeFetch = fetch;
    return fetch.whenComplete(() {
      if (identical(_activeFetch, fetch)) _activeFetch = null;
    });
  }

  Future<void> _fetch() async {
    try {
      final points = await _provider.fetch(now: _now());
      _points = points;
      _lastFetchedAt = _now();
    } on HistoricalGoldPriceException catch (error) {
      debugPrint('Geçmiş fiyat hatası: ${error.debugDetail ?? error.message}');
      _error = error.message;
    } catch (error) {
      debugPrint('Beklenmeyen geçmiş fiyat hatası: $error');
      _error = 'Geçmiş fiyatlar alınırken bir sorun oluştu.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
