import 'package:flutter/material.dart';

/// Tüm renkler burada tanımlanır. Widget'larda doğrudan renk kodu yazılmaz.
class AppColors {
  AppColors._();

  static const background = Color(0xFFFFF7FB);
  static const surface = Color(0xFFFFFFFF);
  static const pinkPrimary = Color(0xFFF2A7C6);
  static const pinkSoft = Color(0xFFFCE1EC);
  static const pinkDeep = Color(0xFFD96B9A);
  static const lavender = Color(0xFFE9DDFC);
  static const cream = Color(0xFFFFF0D8);
  static const gold = Color(0xFFE6B84A);
  static const textPrimary = Color(0xFF4A3441);

  // Brief'teki #927C89 beyaz üzerinde küçük metinde düşük kontrastlı kalıyor,
  // bu yüzden biraz koyulaştırıldı.
  static const textSecondary = Color(0xFF7E6873);

  // Grafik çizgileri ve ikonlar için.
  static const success = Color(0xFF69A987);
  static const danger = Color(0xFFD96B78);

  // Küçük metinlerde pastel ton yerine bu koyu tonlar kullanılır.
  static const successText = Color(0xFF3B7A59);
  static const dangerText = Color(0xFFB5465A);

  // Pixel coin tonları.
  static const coinOutline = Color(0xFF7A4B1E);
  static const coinHighlight = Color(0xFFFFE08A);
  static const coinBody = gold;
  static const coinShadow = Color(0xFFC28A2E);
  static const coinMark = Color(0xFFB57A28);
}
