import 'package:flutter/material.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'app.dart';
import 'features/alarms/data/alarm_repository.dart';
import 'features/alarms/data/local_notification_service.dart';
import 'features/dashboard/data/gold_repository.dart';
import 'features/dashboard/data/price_history_store.dart';
import 'features/dashboard/data/truncgil_gold_provider.dart';
import 'features/history/data/historical_gold_price_provider.dart';
import 'features/history/data/historical_gold_repository.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('tr_TR');
  final alarmRepository = AlarmRepository(
    store: SharedPreferencesAlarmStore(),
    notifier: LocalNotificationService(),
  );
  await alarmRepository.initialize();

  runApp(
    GoldieApp(
      repository: GoldRepository(
        TruncgilGoldProvider(),
        historyStore: SharedPreferencesPriceHistoryStore(),
      ),
      historyRepository: HistoricalGoldRepository(
        GoldPriceDevHistoricalProvider(),
      ),
      alarmRepository: alarmRepository,
    ),
  );
}
