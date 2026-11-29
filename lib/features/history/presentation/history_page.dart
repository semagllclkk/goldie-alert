import 'package:flutter/material.dart';

import '../../../core/theme/app_text_styles.dart';
import 'historical_gold_chart_section.dart';
import '../data/historical_gold_repository.dart';

class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key, required this.repository});

  final HistoricalGoldRepository repository;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
        children: [
          Text('Fiyat geçmişi', style: AppTextStyles.appTitle),
          const SizedBox(height: 4),
          const Text(
            'Son 7 günün küresel spot fiyatı; kuyumcu alış/satışından farklıdır.',
            style: AppTextStyles.subtitle,
          ),
          const SizedBox(height: 16),
          HistoricalGoldChartSection(repository: repository),
        ],
      ),
    );
  }
}
