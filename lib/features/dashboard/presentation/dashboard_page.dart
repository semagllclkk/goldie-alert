import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/models/gold_price.dart';
import '../../../shared/widgets/pixel_image.dart';
import '../../../shared/widgets/price_card.dart';
import '../../alarms/data/alarm_repository.dart';
import '../../alarms/presentation/alarm_form_dialog.dart';
import '../../history/data/historical_gold_repository.dart';
import '../../history/presentation/historical_gold_chart_section.dart';
import '../data/gold_repository.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({
    super.key,
    required this.repository,
    required this.historyRepository,
    this.alarmRepository,
    this.autoRefresh = true,
  });

  final GoldRepository repository;
  final HistoricalGoldRepository historyRepository;
  final AlarmRepository? alarmRepository;
  final bool autoRefresh;

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage>
    with WidgetsBindingObserver {
  static const _interval = Duration(seconds: 60);

  Timer? _timer;
  Future<void>? _activeRefresh;
  bool _loading = true;
  String? _error;
  String? _alarmError;
  DateTime? _lastCheckedAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
    if (widget.autoRefresh) {
      _timer = Timer.periodic(_interval, (_) => _refresh());
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && widget.autoRefresh) {
      _refresh();
    }
  }

  Future<void> _refresh() {
    final activeRefresh = _activeRefresh;
    if (activeRefresh != null) return activeRefresh;

    final refresh = _performRefresh();
    _activeRefresh = refresh;
    return refresh.whenComplete(() {
      if (identical(_activeRefresh, refresh)) {
        _activeRefresh = null;
      }
    });
  }

  Future<void> _performRefresh() async {
    if (mounted) setState(() => _loading = true);
    final error = await widget.repository.refresh();
    final latest = widget.repository.last;
    if (error == null && latest != null) {
      await widget.alarmRepository?.checkPrice(latest);
    }
    if (!mounted) return;
    setState(() {
      _loading = false;
      _error = error;
      _alarmError = widget.alarmRepository?.notificationError;
      _lastCheckedAt = DateTime.now();
    });
  }

  Future<void> _createAlarm() async {
    final alarmRepository = widget.alarmRepository;
    if (alarmRepository == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Alarm servisi kullanılamıyor.')),
      );
      return;
    }
    await showAlarmFormDialog(context, alarmRepository);
    if (mounted) setState(() {});
  }

  double _percent(double change, double previous) {
    if (previous <= 0) return 0;
    return change / previous * 100;
  }

  @override
  Widget build(BuildContext context) {
    final repository = widget.repository;
    final latest = repository.last;
    final history = repository.history;

    return SafeArea(
      child: RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            const _Header(),
            const SizedBox(height: 14),
            if (latest == null)
              _EmptyState(loading: _loading, error: _error, onRetry: _refresh)
            else ...[
              if (latest.isMock) const _Badge('DEMO VERİ · gerçek fiyat değil'),
              if (_error != null)
                _Notice(icon: Icons.cloud_off_rounded, text: _error!),
              if (_alarmError != null)
                _Notice(
                  icon: Icons.notifications_off_outlined,
                  text: _alarmError!,
                ),
              if (_error == null && repository.isStale)
                _Notice(
                  icon: Icons.schedule_rounded,
                  text:
                      'Veri eski olabilir. Son güncelleme: '
                      '${Formatters.dateTime(latest.fetchedAt.toLocal())}',
                ),
              const SizedBox(height: 16),
              ..._cards(latest, history),
              const SizedBox(height: 16),
              HistoricalGoldChartSection(repository: widget.historyRepository),
              const SizedBox(height: 16),
              _InfoCard(
                latest: latest,
                loading: _loading,
                lastCheckedAt: _lastCheckedAt,
                activeAlarmCount: widget.alarmRepository?.activeCount ?? 0,
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _createAlarm,
                icon: const PixelImage(AppAssets.bell, width: 24, height: 24),
                label: const Text('Alarm oluştur'),
              ),
              const SizedBox(height: 16),
              const Text(
                'Bu uygulama yatırım tavsiyesi vermez. Fiyatlar piyasa referansıdır '
                've kuyumcu tabelasından farklı olabilir. Alım satım yapmadan önce '
                'işlem yapacağın yerdeki fiyatı kontrol et.',
                textAlign: TextAlign.center,
                style: AppTextStyles.caption,
              ),
            ],
          ],
        ),
      ),
    );
  }

  List<Widget> _cards(GoldPrice latest, List<PricePoint> history) {
    final hasPrevious = history.length >= 2;
    final previous = hasPrevious ? history[history.length - 2] : null;
    final buyChange = previous == null ? 0.0 : latest.buyPrice - previous.buy;
    final sellChange = previous == null
        ? 0.0
        : latest.sellPrice - previous.sell;

    return [
      PriceCard(
        title: 'Gram altın · Kuyumcu alış',
        subtitle: 'Kuyumcu alış (sen satarken)',
        price: latest.buyPrice,
        change: buyChange,
        changePercent: previous == null ? 0 : _percent(buyChange, previous.buy),
        series: history.map((point) => point.buy).toList(),
        tint: AppColors.pinkSoft,
      ),
      const SizedBox(height: 16),
      PriceCard(
        title: 'Gram altın · Kuyumcu satış',
        subtitle: 'Kuyumcu satış (sen alırken)',
        price: latest.sellPrice,
        change: sellChange,
        changePercent: previous == null
            ? 0
            : _percent(sellChange, previous.sell),
        series: history.map((point) => point.sell).toList(),
        tint: AppColors.cream,
      ),
      if (!hasPrevious)
        const Padding(
          padding: EdgeInsets.only(top: 8),
          child: Text(
            'Değişim ve grafik, ikinci ölçümden sonra görünür.',
            textAlign: TextAlign.center,
            style: AppTextStyles.caption,
          ),
        ),
    ];
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        PixelImage(
          AppAssets.logo,
          width: 280,
          height: 68,
          semanticLabel: 'Goldie Alert',
        ),
        SizedBox(height: 4),
        Text(
          'Bugünün altın takibi',
          textAlign: TextAlign.center,
          style: AppTextStyles.subtitle,
        ),
      ],
    );
  }
}

/// Fiyatların gerçek olmadığını açıkça belirten rozet.
class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.loading,
    required this.error,
    required this.onRetry,
  });

  final bool loading;
  final String? error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 48),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    return Column(
      children: [
        _Notice(
          icon: Icons.cloud_off_rounded,
          text: error ?? 'Fiyat alınamadı.',
        ),
        const SizedBox(height: 12),
        FilledButton(onPressed: onRetry, child: const Text('Tekrar dene')),
      ],
    );
  }
}

class _Notice extends StatelessWidget {
  const _Notice({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 4),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.lavender,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: AppColors.textPrimary),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: AppTextStyles.body)),
        ],
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.lavender,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(text, style: AppTextStyles.badge),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.latest,
    required this.loading,
    required this.lastCheckedAt,
    required this.activeAlarmCount,
  });

  final GoldPrice latest;
  final bool loading;
  final DateTime? lastCheckedAt;
  final int activeAlarmCount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: AppColors.pinkPrimary.withValues(alpha: 0.25),
        ),
      ),
      child: Column(
        children: [
          _InfoRow(
            label: 'Son güncelleme',
            value: Formatters.dateTime(latest.fetchedAt.toLocal()),
          ),
          const SizedBox(height: 8),
          _InfoRow(label: 'Kaynak', value: latest.source),
          const SizedBox(height: 8),
          _InfoRow(
            label: 'Son kontrol',
            value: loading
                ? 'Yenileniyor…'
                : lastCheckedAt == null
                ? '—'
                : Formatters.dateTime(lastCheckedAt!.toLocal()),
          ),
          const SizedBox(height: 8),
          const _InfoRow(label: 'Otomatik kontrol', value: 'Dakikada bir'),
          const SizedBox(height: 8),
          _InfoRow(label: 'Aktif alarm', value: activeAlarmCount.toString()),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: AppTextStyles.caption),
        Flexible(
          child: Text(
            value,
            style: AppTextStyles.body.copyWith(fontWeight: FontWeight.w700),
            textAlign: TextAlign.end,
          ),
        ),
      ],
    );
  }
}
