import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import '../models/historical_gold_price.dart';

class WeeklyGoldChart extends StatefulWidget {
  const WeeklyGoldChart({super.key, required this.history, required this.now});

  final List<HistoricalGoldPricePoint> history;
  final DateTime now;

  @override
  State<WeeklyGoldChart> createState() => _WeeklyGoldChartState();
}

class _WeeklyGoldChartState extends State<WeeklyGoldChart> {
  DateTime? _selectedTime;

  @override
  Widget build(BuildContext context) {
    final cutoff = DateTime(
      widget.now.year,
      widget.now.month,
      widget.now.day,
    ).subtract(const Duration(days: 7));
    final points =
        widget.history
            .where(
              (point) =>
                  !point.time.isBefore(cutoff) &&
                  !point.time.isAfter(widget.now),
            )
            .toList()
          ..sort((a, b) => a.time.compareTo(b.time));

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: AppColors.pinkPrimary.withValues(alpha: 0.35),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Son 7 gün', style: AppTextStyles.cardTitle),
          const SizedBox(height: 4),
          const Text(
            'Günlük küresel 24 ayar spot · teorik TRY/gram '
            '(kaynak 15 dk gecikmeli)',
            style: AppTextStyles.caption,
          ),
          const SizedBox(height: 16),
          if (points.isEmpty)
            const Text(
              'Bu tarih aralığı için geçmiş fiyat verisi bulunamadı.',
              style: AppTextStyles.body,
            )
          else
            _buildChart(points),
          const SizedBox(height: 14),
          const Text(
            'Kuyumcu alış/satış teklifi değildir; son günlük bar '
            'tamamlanmamış olabilir.',
            style: AppTextStyles.caption,
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 4,
            children: [
              _SourceLink(
                label: 'Kaynak: GoldPrice.dev',
                url: Uri.parse('https://goldprice.dev'),
              ),
              _SourceLink(
                label: '· kur: Frankfurter',
                url: Uri.parse('https://frankfurter.dev'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildChart(List<HistoricalGoldPricePoint> points) {
    final selectedIndex = _selectedIndex(points);
    final selected = points[selectedIndex];
    final start = points.first.time;
    final xValues = points
        .map((point) => point.time.difference(start).inMinutes.toDouble())
        .toList();
    final maxX = math.max(xValues.last, 1.0).toDouble();
    final values = points.map((point) => point.tryPerGram).toList();
    final minValue = values.reduce(math.min);
    final maxValue = values.reduce(math.max);
    final yPadding = math.max((maxValue - minValue) * 0.15, maxValue * 0.001);
    final xInterval = maxX / 3;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          DateFormat('d MMM yyyy', 'tr_TR').format(selected.time.toLocal()),
          style: AppTextStyles.caption,
        ),
        const SizedBox(height: 8),
        _SelectedPrice(price: selected.tryPerGram),
        const SizedBox(height: 12),
        SizedBox(
          key: const Key('weekly-price-chart'),
          height: 190,
          child: LayoutBuilder(
            builder: (context, constraints) => GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTapDown: (details) => _selectAtX(
                details.localPosition.dx,
                constraints.maxWidth,
                points,
                maxX,
              ),
              onPanStart: (details) => _selectAtX(
                details.localPosition.dx,
                constraints.maxWidth,
                points,
                maxX,
              ),
              onPanUpdate: (details) => _selectAtX(
                details.localPosition.dx,
                constraints.maxWidth,
                points,
                maxX,
              ),
              child: LineChart(
                LineChartData(
                  minX: 0,
                  maxX: maxX,
                  minY: minValue - yPadding,
                  maxY: maxValue + yPadding,
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false,
                    horizontalInterval: math.max(yPadding, 1),
                    getDrawingHorizontalLine: (_) => FlLine(
                      color: AppColors.textSecondary.withValues(alpha: 0.12),
                      strokeWidth: 1,
                    ),
                  ),
                  titlesData: FlTitlesData(
                    topTitles: const AxisTitles(
                      sideTitles: SideTitles(showTitles: false),
                    ),
                    leftTitles: const AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: false,
                        reservedSize: 0,
                      ),
                    ),
                    rightTitles: const AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: false,
                        reservedSize: 0,
                      ),
                    ),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        interval: xInterval,
                        reservedSize: 28,
                        getTitlesWidget: (value, meta) {
                          final time = start.add(
                            Duration(minutes: value.round()),
                          );
                          return SideTitleWidget(
                            meta: meta,
                            child: Text(
                              DateFormat('d/M', 'tr_TR').format(time.toLocal()),
                              style: AppTextStyles.caption.copyWith(
                                fontSize: 10,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  extraLinesData: ExtraLinesData(
                    verticalLines: [
                      VerticalLine(
                        x: xValues[selectedIndex],
                        color: AppColors.textSecondary.withValues(alpha: 0.5),
                        strokeWidth: 1,
                        dashArray: [4, 4],
                      ),
                    ],
                  ),
                  lineTouchData: const LineTouchData(enabled: false),
                  lineBarsData: [
                    LineChartBarData(
                      spots: [
                        for (var index = 0; index < xValues.length; index++)
                          FlSpot(xValues[index], values[index]),
                      ],
                      color: AppColors.pinkDeep,
                      barWidth: 2.5,
                      dotData: const FlDotData(show: true),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        const Row(
          children: [
            _LegendItem(color: AppColors.pinkDeep, label: 'Spot · TRY/gram'),
          ],
        ),
      ],
    );
  }

  int _selectedIndex(List<HistoricalGoldPricePoint> points) {
    final selectedTime = _selectedTime;
    if (selectedTime == null) return points.length - 1;
    var closestIndex = 0;
    var closestDifference = points.first.time.difference(selectedTime).abs();
    for (var index = 1; index < points.length; index++) {
      final difference = points[index].time.difference(selectedTime).abs();
      if (difference < closestDifference) {
        closestIndex = index;
        closestDifference = difference;
      }
    }
    return closestIndex;
  }

  void _selectAtX(
    double x,
    double width,
    List<HistoricalGoldPricePoint> points,
    double maxX,
  ) {
    if (width <= 0 || points.length < 2) return;
    final targetTime = points.first.time.add(
      Duration(minutes: (x / width * maxX).round()),
    );
    var index = 0;
    var closestDifference = points.first.time.difference(targetTime).abs();
    for (var candidate = 1; candidate < points.length; candidate++) {
      final difference = points[candidate].time.difference(targetTime).abs();
      if (difference < closestDifference) {
        index = candidate;
        closestDifference = difference;
      }
    }
    if (index != _selectedIndex(points)) {
      setState(() => _selectedTime = points[index].time);
    }
  }
}

class _SelectedPrice extends StatelessWidget {
  const _SelectedPrice({required this.price});

  final double price;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Spot · TRY/gram',
          style: AppTextStyles.caption.copyWith(color: AppColors.pinkDeep),
        ),
        Text(
          Formatters.money(price),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTextStyles.change,
        ),
      ],
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 6),
        Text(label, style: AppTextStyles.caption),
      ],
    );
  }
}

class _SourceLink extends StatelessWidget {
  const _SourceLink({required this.label, required this.url});

  final String label;
  final Uri url;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () async {
        try {
          final opened = await launchUrl(
            url,
            mode: LaunchMode.externalApplication,
          );
          if (!opened && context.mounted) {
            _showOpenError(context);
          }
        } on Exception {
          if (context.mounted) _showOpenError(context);
        }
      },
      child: Text(
        label,
        style: AppTextStyles.caption.copyWith(
          color: AppColors.pinkDeep,
          decoration: TextDecoration.underline,
        ),
      ),
    );
  }

  void _showOpenError(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Kaynak bağlantısı açılamadı.')),
    );
  }
}
