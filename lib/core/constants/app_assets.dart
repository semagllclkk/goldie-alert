/// Görsel dosya yolları tek yerde tutulur. Dosya adı değişirse sadece burası değişir.
/// Yollar pubspec.yaml'daki `assets/images/` kaydıyla eşleşmelidir.
class AppAssets {
  AppAssets._();

  static const _dir = 'assets/images';

  static const logo = '$_dir/goldie_alert_logo.png';
  static const home = '$_dir/home_icon_pixel.png';
  static const mascot = '$_dir/01_goldie_mascot.png';
  static const goldCoin = '$_dir/02_gold_coin.png';
  static const coinStack = '$_dir/03_stack_of_coins.png';
  static const tinyCoin = '$_dir/04_tiny_coin.png';
  static const hearts = '$_dir/05_pink_hearts.png';
  static const sparkles = '$_dir/06_stars_and_sparkles.png';
  static const bell = '$_dir/07_notification_bell.png';
  static const chartUp = '$_dir/08_upward_chart.png';
  static const chartDown = '$_dir/09_downward_chart.png';
  static const percent = '$_dir/10_percent_sign.png';
  static const check = '$_dir/13_check_icon.png';
  static const cross = '$_dir/14_cross_icon.png';
  static const settings = '$_dir/15_settings_icon.png';
}
