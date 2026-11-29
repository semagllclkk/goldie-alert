import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/app_text_styles.dart';
import '../../../shared/widgets/weekly_gold_chart.dart';
import '../data/historical_gold_repository.dart';

class HistoricalGoldChartSection extends StatefulWidget {
  const HistoricalGoldChartSection({super.key, required this.repository});

  final HistoricalGoldRepository repository;

  @override
  State<HistoricalGoldChartSection> createState() =>
      _HistoricalGoldChartSectionState();
}

class _HistoricalGoldChartSectionState
    extends State<HistoricalGoldChartSection> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(widget.repository.refresh());
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.repository,
      builder: (context, _) {
        final repository = widget.repository;
        if (repository.isLoading) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Column(
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 12),
                  Text('Geçmiş fiyatlar yükleniyor.'),
                ],
              ),
            ),
          );
        }

        final error = repository.error;
        if (error != null) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(error, style: AppTextStyles.body),
              const SizedBox(height: 8),
              OutlinedButton(
                onPressed: () => unawaited(repository.refresh(force: true)),
                child: const Text('Tekrar dene'),
              ),
            ],
          );
        }

        return WeeklyGoldChart(history: repository.points, now: DateTime.now());
      },
    );
  }
}
