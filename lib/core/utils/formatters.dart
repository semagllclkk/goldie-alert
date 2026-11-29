import 'package:intl/intl.dart';

/// Türkçe (tr_TR) sayı ve tarih biçimlendirme.
/// Tarih biçimleri için main() içinde initializeDateFormatting('tr_TR') çağrılmış olmalı.
class Formatters {
  Formatters._();

  static const _locale = 'tr_TR';

  static final NumberFormat _money = NumberFormat.currency(
    locale: _locale,
    symbol: '₺',
    decimalDigits: 2,
  );
  static final NumberFormat _plain = NumberFormat('#,##0.00', _locale);
  static final DateFormat _dateTime = DateFormat('d MMM, HH:mm', _locale);

  /// 6500 -> ₺6.500,00
  static String money(double value) => _money.format(value);

  /// Pozitif değerlerin önüne + koyar: +₺12,40 / -₺8,00
  static String signedMoney(double value) {
    return value > 0 ? '+${money(value)}' : money(value);
  }

  /// 0.5 -> +%0,50, -0.6 -> -%0,60, 0 -> %0,00
  static String percent(double value) {
    // İki basamağa yuvarlanınca 0 olan değerlere işaret koyma.
    final rounded = (value * 100).round() / 100;
    final sign = rounded > 0 ? '+' : (rounded < 0 ? '-' : '');
    return '$sign%${_plain.format(rounded.abs())}';
  }

  static String dateTime(DateTime time) => _dateTime.format(time);
}
