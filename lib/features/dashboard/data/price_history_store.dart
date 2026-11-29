import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../shared/models/gold_price.dart';

abstract interface class PriceHistoryStore {
  Future<List<PricePoint>> load();
  Future<void> save(List<PricePoint> points);
}

class SharedPreferencesPriceHistoryStore implements PriceHistoryStore {
  static const _key = 'gold_price_history_v1';

  @override
  Future<List<PricePoint>> load() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final raw = preferences.getString(_key);
      if (raw == null) return [];

      final decoded = jsonDecode(raw);
      if (decoded is! List) {
        throw const FormatException('Price history must be a JSON list.');
      }

      return decoded.map((item) {
        if (item is! Map<String, dynamic>) {
          throw const FormatException('Invalid price history entry.');
        }
        final rawTime = item['time'];
        if (rawTime is! String) {
          throw const FormatException('Invalid price history timestamp.');
        }
        final time = DateTime.tryParse(rawTime);
        final buy = item['buy'];
        final sell = item['sell'];
        if (time == null ||
            buy is! num ||
            sell is! num ||
            buy <= 0 ||
            sell <= 0) {
          throw const FormatException('Invalid price history values.');
        }
        return PricePoint(
          time: time.toLocal(),
          buy: buy.toDouble(),
          sell: sell.toDouble(),
        );
      }).toList();
    } on PlatformException catch (error) {
      throw PriceHistoryStoreException(
        'Cihazdaki fiyat geçmişi okunamadı: ${error.message ?? error.code}',
      );
    } on MissingPluginException catch (error) {
      throw PriceHistoryStoreException(
        'Cihazdaki fiyat geçmişi saklama özelliği kullanılamıyor: $error',
      );
    } on FormatException catch (error) {
      throw PriceHistoryStoreException(
        'Cihazdaki fiyat geçmişi bozuk olduğu için okunamadı: ${error.message}',
      );
    }
  }

  @override
  Future<void> save(List<PricePoint> points) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final encoded = jsonEncode(
        points
            .map(
              (point) => {
                'time': point.time.toUtc().toIso8601String(),
                'buy': point.buy,
                'sell': point.sell,
              },
            )
            .toList(),
      );
      if (!await preferences.setString(_key, encoded)) {
        throw const PriceHistoryStoreException(
          'Cihazdaki fiyat geçmişi kaydedilemedi.',
        );
      }
    } on PlatformException catch (error) {
      throw PriceHistoryStoreException(
        'Cihazdaki fiyat geçmişi kaydedilemedi: ${error.message ?? error.code}',
      );
    } on MissingPluginException catch (error) {
      throw PriceHistoryStoreException(
        'Cihazdaki fiyat geçmişi saklama özelliği kullanılamıyor: $error',
      );
    }
  }
}

class PriceHistoryStoreException implements Exception {
  const PriceHistoryStoreException(this.message);

  final String message;

  @override
  String toString() => message;
}
