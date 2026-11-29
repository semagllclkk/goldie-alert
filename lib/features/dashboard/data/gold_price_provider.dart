import '../../../shared/models/gold_price.dart';

/// Fiyat kaynağı soyutlaması. Kaynak değişirse yalnızca yeni bir sınıf yazılır.
abstract class GoldPriceProvider {
  Future<GoldPrice> fetch();
}

/// Kullanıcıya gösterilebilecek kısa Türkçe mesaj taşıyan hata.
/// Teknik ayrıntı [debugDetail] içinde kalır, arayüzde gösterilmez.
class GoldPriceException implements Exception {
  const GoldPriceException(this.userMessage, {this.debugDetail});

  final String userMessage;
  final String? debugDetail;

  @override
  String toString() => 'GoldPriceException: $userMessage ($debugDetail)';
}
