import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../../shared/models/gold_price.dart';
import 'gold_price_provider.dart';

/// Truncgil Finans API (https://finans.truncgil.com/v4/today.json).
///
/// Doğrulanan yanıt biçimi:
///   "GRA": {"Selling": 5964.82, "Type": "Gold", "Name": "GRAMALTIN",
///           "Change": 2.58, "Buying": 5963.87}
///   "Update_Date": "2026-11-28 21:09:01"
///
/// Dokümanda NET OLMAYANLAR (bu yüzden varsayım olarak işaretli):
///  - Buying/Selling'in kimin perspektifinden olduğu yazmıyor. Burada
///    Buying -> kuyumcu alış, Selling -> kuyumcu satış kabul edilir.
///  - Update_Date saat dilimi yazmıyor; Türkiye saati (+03:00) kabul edilir.
///  - Güncelleme sıklığı, rate limit ve kullanım koşulları yazmıyor.
///  - Fiyat piyasa referansı gibi görünüyor; kuyumcu fiyatıyla aynı olmayabilir.
class TruncgilGoldProvider implements GoldPriceProvider {
  TruncgilGoldProvider({http.Client? client})
    : _client = client ?? http.Client();

  static final Uri endpoint = Uri.parse(
    'https://finans.truncgil.com/v4/today.json',
  );
  static const sourceName = 'Truncgil Finans API';
  static const _goldKey = 'GRA';

  final http.Client _client;

  @override
  Future<GoldPrice> fetch() async {
    final http.Response response;
    try {
      response = await _client
          .get(endpoint)
          .timeout(const Duration(seconds: 10));
    } on TimeoutException catch (error) {
      throw GoldPriceException(
        'Fiyat sunucusu zamanında yanıt vermedi.',
        debugDetail: '$error',
      );
    } catch (error) {
      throw GoldPriceException(
        'Fiyat alınamadı. İnternet bağlantını kontrol et.',
        debugDetail: '$error',
      );
    }

    if (response.statusCode != 200) {
      throw GoldPriceException(
        'Fiyat servisi şu an kullanılamıyor.',
        debugDetail: 'HTTP ${response.statusCode}',
      );
    }

    final Object? decoded;
    try {
      decoded = jsonDecode(utf8.decode(response.bodyBytes));
    } catch (error) {
      throw GoldPriceException(
        'Fiyat servisinden beklenmeyen yanıt geldi.',
        debugDetail: 'JSON çözülemedi: $error',
      );
    }

    if (decoded is! Map<String, dynamic>) {
      throw const GoldPriceException(
        'Fiyat servisinden beklenmeyen yanıt geldi.',
        debugDetail: 'Kök JSON bir nesne değil',
      );
    }

    return parse(decoded);
  }

  /// Ağdan bağımsız, test edilebilir ayrıştırma ve doğrulama.
  @visibleForTesting
  static GoldPrice parse(Map<String, dynamic> json) {
    const bad = 'Fiyat servisinden beklenmeyen yanıt geldi.';

    final entry = json[_goldKey];
    if (entry is! Map<String, dynamic>) {
      throw const GoldPriceException(bad, debugDetail: 'GRA kaydı yok');
    }

    final buy = _toDouble(entry['Buying']);
    final sell = _toDouble(entry['Selling']);
    if (buy == null || sell == null || buy <= 0 || sell <= 0) {
      throw GoldPriceException(
        bad,
        debugDetail: 'Geçersiz fiyat: ${entry['Buying']} / ${entry['Selling']}',
      );
    }
    if (buy > sell) {
      throw GoldPriceException(
        bad,
        debugDetail: 'Alış satıştan yüksek: $buy > $sell',
      );
    }

    final raw = json['Update_Date'];
    final time = raw is String ? _parseTurkeyTime(raw) : null;
    if (time == null) {
      throw GoldPriceException(bad, debugDetail: 'Update_Date okunamadı: $raw');
    }

    return GoldPrice(
      symbol: 'GRAM_GOLD',
      buyPrice: buy,
      sellPrice: sell,
      currency: 'TRY',
      source: sourceName,
      fetchedAt: time,
    );
  }

  static double? _toDouble(Object? value) {
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value.trim());
    return null;
  }

  static DateTime? _parseTurkeyTime(String value) {
    return DateTime.tryParse('${value.trim().replaceFirst(' ', 'T')}+03:00');
  }
}
