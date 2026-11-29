import 'package:flutter/material.dart';

import '../../../core/constants/app_assets.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/formatters.dart';
import '../../../shared/models/gold_price.dart';
import '../../../shared/widgets/pixel_image.dart';
import '../../../shared/widgets/price_card.dart';
import '../data/mock_gold_repository.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({
    super.key,
    this.repository = const MockGoldRepository(),
  });

  final MockGoldRepository repository;

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  late final List<PricePoint> _history;

  @override
  void initState() {
    super.initState();
    // Geçmiş bir kez üretilir; ekran yeniden çizilince saatler kaymasın.
    _history = widget.repository.history();
  }

  double _percent(double change, double previous) {
    // Referans fiyat sıfır veya geçersizse yüzde hesaplanmaz.
    if (previous <= 0) return 0;
    return change / previous * 100;
  }

  @override
  Widget build(BuildContext context) {
    final lastPoint = _history.last;
    final prevPoint = _history[_history.length - 2];
    final latest = widget.repository.toPrice(lastPoint);

    final buyChange = lastPoint.buy - prevPoint.buy;
    final sellChange = lastPoint.sell - prevPoint.sell;

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          const _Header(),
          const SizedBox(height: 14),
          if (latest.isMock) const _DemoBadge(),
          const SizedBox(height: 16),
          PriceCard(
            title: 'Gram altın · Kuyumcu alış',
            subtitle: 'Kuyumcu alış (sen satarken)',
            price: latest.buyPrice,
            change: buyChange,
            changePercent: _percent(buyChange, prevPoint.buy),
            series: _history.map((p) => p.buy).toList(),
            tint: AppColors.pinkSoft,
          ),
          const SizedBox(height: 16),
          PriceCard(
            title: 'Gram altın · Kuyumcu satış',
            subtitle: 'Kuyumcu satış (sen alırken)',
            price: latest.sellPrice,
            change: sellChange,
            changePercent: _percent(sellChange, prevPoint.sell),
            series: _history.map((p) => p.sell).toList(),
            tint: AppColors.cream,
          ),
          const SizedBox(height: 16),
          _InfoCard(latest: latest),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Alarm oluşturma yakında eklenecek.'),
                ),
              );
            },
            icon: const Icon(Icons.notifications_active_rounded),
            label: const Text('Alarm oluştur'),
          ),
          const SizedBox(height: 16),
          const Text(
            'Bu uygulama yatırım tavsiyesi vermez. Alım satım yapmadan önce '
            'kuyumcudaki veya işlem yapacağın platformdaki fiyatı kontrol et.',
            textAlign: TextAlign.center,
            style: AppTextStyles.caption,
          ),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return const Row(
      children: [
        PixelImage(AppAssets.mascot, width: 60, height: 60),
        SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Goldie Alert',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.appTitle,
              ),
              SizedBox(height: 4),
              Text(
                'Bugünün altın takibi',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.subtitle,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Fiyatların gerçek olmadığını açıkça belirten rozet.
class _DemoBadge extends StatelessWidget {
  const _DemoBadge();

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
        child: const Text(
          'DEMO VERİ · gerçek fiyat değil',
          style: AppTextStyles.badge,
        ),
      ),
    );
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.latest});

  final GoldPrice latest;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.pinkPrimary.withValues(alpha: 0.25)),
      ),
      child: Column(
        children: [
          _InfoRow(
            label: 'Son güncelleme',
            value: Formatters.dateTime(latest.fetchedAt),
          ),
          const SizedBox(height: 8),
          _InfoRow(label: 'Kaynak', value: latest.source),
          const SizedBox(height: 8),
          // Alarm sistemi Faz 3'te gelecek; şimdilik sabit 0.
          const _InfoRow(label: 'Aktif alarm', value: '0'),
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
