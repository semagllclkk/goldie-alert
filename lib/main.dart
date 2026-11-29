import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app.dart';
import 'features/dashboard/data/gold_repository.dart';
import 'features/dashboard/data/truncgil_gold_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('tr_TR');

  runApp(GoldieApp(repository: GoldRepository(TruncgilGoldProvider())));
}
