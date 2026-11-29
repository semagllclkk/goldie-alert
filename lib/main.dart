import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app.dart';

Future<void> main() async {
  // main() içinde await kullandığımız için Flutter motorunun hazır olduğundan emin oluruz.
  WidgetsFlutterBinding.ensureInitialized();

  // intl paketi tarih biçimlerini (Kas, Ara...) kullanmadan önce dil verisini yüklemeyi ister.
  await initializeDateFormatting('tr_TR');

  runApp(const GoldieApp());
}
