import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../shared/models/historical_gold_price.dart';

abstract interface class HistoricalGoldPriceProvider {
  Future<List<HistoricalGoldPricePoint>> fetch({required DateTime now});
}

class GoldPriceDevHistoricalProvider implements HistoricalGoldPriceProvider {
  GoldPriceDevHistoricalProvider({http.Client? client}) : this._(client);

  GoldPriceDevHistoricalProvider._(this._client);

  static const _goldPerTroyOunceInGrams = 31.1034768;
  static final _barsEndpoint = Uri.https('api.goldprice.dev', '/v1/bars');
  static final _ratesEndpoint = Uri.https('api.frankfurter.dev', '/v2/rates');

  final http.Client? _client;

  @override
  Future<List<HistoricalGoldPricePoint>> fetch({required DateTime now}) async {
    final end = DateTime.utc(now.year, now.month, now.day);
    final start = end.subtract(const Duration(days: 7));
    final from = _dateString(start);
    final to = _dateString(end);
    final barsUri = _barsEndpoint.replace(
      queryParameters: {
        'symbol': 'XAU-USD-SPOT',
        'interval': '1d',
        'from': from,
        'to': to,
        'limit': '100',
      },
    );
    final ratesUri = _ratesEndpoint.replace(
      queryParameters: {'from': from, 'to': to, 'base': 'USD', 'quotes': 'TRY'},
    );

    final responses = await Future.wait([_get(barsUri), _get(ratesUri)]);
    final bars = _decodeBars(responses[0].body);
    final rates = _decodeRates(responses[1].body);

    final points = <HistoricalGoldPricePoint>[];
    for (final bar in bars) {
      final rate = rates[_dateString(bar.time)];
      if (rate == null) continue;
      points.add(
        HistoricalGoldPricePoint(
          time: bar.time,
          tryPerGram: bar.usdPerTroyOunce * rate / _goldPerTroyOunceInGrams,
        ),
      );
    }

    if (bars.isNotEmpty && points.isEmpty) {
      throw const HistoricalGoldPriceException(
        'Tarihsel altın ve döviz verileri eşleştirilemedi.',
      );
    }

    points.sort((a, b) => a.time.compareTo(b.time));
    return points;
  }

  Future<http.Response> _get(Uri uri) async {
    try {
      final response = await (_client?.get(uri) ?? http.get(uri)).timeout(
        const Duration(seconds: 12),
      );
      if (response.statusCode != 200) {
        throw HistoricalGoldPriceException(
          'Geçmiş fiyat servisi şu an kullanılamıyor '
          '(HTTP ${response.statusCode}).',
          debugDetail: '${uri.host}${uri.path}: HTTP ${response.statusCode}',
        );
      }
      return response;
    } on TimeoutException catch (error) {
      throw HistoricalGoldPriceException(
        'Geçmiş fiyat servisi zamanında yanıt vermedi.',
        debugDetail: '$uri: $error',
      );
    } on HistoricalGoldPriceException {
      rethrow;
    } catch (error) {
      throw HistoricalGoldPriceException(
        'Geçmiş fiyatlar alınamadı. İnternet bağlantını kontrol et.',
        debugDetail: '$uri: $error',
      );
    }
  }

  static List<_GoldBar> _decodeBars(String body) {
    final Object? decoded;
    try {
      decoded = jsonDecode(body);
    } on FormatException catch (error) {
      throw HistoricalGoldPriceException(
        'Geçmiş fiyat servisinden beklenmeyen yanıt geldi.',
        debugDetail: 'Altın verisi JSON değil: $error',
      );
    }
    if (decoded is! Map<String, dynamic> || decoded['bars'] is! List) {
      throw const HistoricalGoldPriceException(
        'Geçmiş fiyat servisinden beklenmeyen yanıt geldi.',
        debugDetail: 'Altın verisi bars listesi içermiyor',
      );
    }

    final bars = <_GoldBar>[];
    for (final item in decoded['bars'] as List) {
      if (item is! Map<String, dynamic>) {
        throw const HistoricalGoldPriceException(
          'Geçmiş fiyat servisinden beklenmeyen yanıt geldi.',
          debugDetail: 'Geçersiz günlük altın barı',
        );
      }
      final rawTime = item['bar_start'];
      final rawClose = item['close'];
      final time = rawTime is String ? DateTime.tryParse(rawTime) : null;
      if (time == null) {
        throw HistoricalGoldPriceException(
          'Geçmiş fiyat servisinden beklenmeyen yanıt geldi.',
          debugDetail: 'Geçersiz günlük altın barı: $item',
        );
      }
      if (rawClose == null) continue;
      final close = _toDouble(rawClose);
      if (close == null || close <= 0) {
        throw HistoricalGoldPriceException(
          'Geçmiş fiyat servisinden beklenmeyen yanıt geldi.',
          debugDetail: 'Geçersiz günlük altın barı: $item',
        );
      }
      bars.add(_GoldBar(time.toUtc(), close));
    }
    return bars;
  }

  static Map<String, double> _decodeRates(String body) {
    final Object? decoded;
    try {
      decoded = jsonDecode(body);
    } on FormatException catch (error) {
      throw HistoricalGoldPriceException(
        'Döviz servisi beklenmeyen yanıt verdi.',
        debugDetail: 'Kur verisi JSON değil: $error',
      );
    }
    if (decoded is! List) {
      throw const HistoricalGoldPriceException(
        'Döviz servisi beklenmeyen yanıt verdi.',
        debugDetail: 'Kur verisi liste değil',
      );
    }

    final rates = <String, double>{};
    for (final item in decoded) {
      if (item is! Map<String, dynamic>) {
        throw const HistoricalGoldPriceException(
          'Döviz servisi beklenmeyen yanıt verdi.',
          debugDetail: 'Geçersiz döviz kuru kaydı',
        );
      }
      final date = item['date'];
      final rate = _toDouble(item['rate']);
      if (date is! String ||
          DateTime.tryParse(date) == null ||
          rate == null ||
          rate <= 0) {
        throw HistoricalGoldPriceException(
          'Döviz servisi beklenmeyen yanıt verdi.',
          debugDetail: 'Geçersiz döviz kuru kaydı: $item',
        );
      }
      rates[date] = rate;
    }
    return rates;
  }

  static double? _toDouble(Object? value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value);
    return null;
  }

  static String _dateString(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';
}

class HistoricalGoldPriceException implements Exception {
  const HistoricalGoldPriceException(this.message, {this.debugDetail});

  final String message;
  final String? debugDetail;

  @override
  String toString() => 'HistoricalGoldPriceException: $message ($debugDetail)';
}

class _GoldBar {
  const _GoldBar(this.time, this.usdPerTroyOunce);

  final DateTime time;
  final double usdPerTroyOunce;
}
