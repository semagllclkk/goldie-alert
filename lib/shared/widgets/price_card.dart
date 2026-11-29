import 'package:flutter/material.dart';

import '../../core/constants/app_assets.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/utils/formatters.dart';
import 'mini_sparkline.dart';
import 'pixel_image.dart';

/// Alış veya satış fiyatını gösteren kart.
/// Dokununca kısa bir scale animasyonu yapar; sistem animasyonları kapalıysa yapmaz.
class PriceCard extends StatefulWidget {
  const PriceCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.price,
    required this.change,
    required this.changePercent,
    required this.series,
    required this.tint,
  });

  final String title;
  final String subtitle;
  final double price;

  /// Bir önceki ölçüme göre TL farkı.
  final double change;
  final double changePercent;
  final List<double> series;
  final Color tint;

  @override
  State<PriceCard> createState() => _PriceCardState();
}

class _PriceCardState extends State<PriceCard> {
  bool _pressed = false;

  void _setPressed(bool value) => setState(() => _pressed = value);

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    final up = widget.change > 0;
    final down = widget.change < 0;
    final textColor = up
        ? AppColors.successText
        : (down ? AppColors.dangerText : AppColors.textSecondary);
    final lineColor = up
        ? AppColors.success
        : (down ? AppColors.danger : AppColors.pinkPrimary);
    final icon = up
        ? Icons.arrow_upward_rounded
        : (down ? Icons.arrow_downward_rounded : Icons.remove_rounded);

    return GestureDetector(
      onTapDown: (_) => _setPressed(true),
      onTapUp: (_) => _setPressed(false),
      onTapCancel: () => _setPressed(false),
      child: AnimatedScale(
        scale: _pressed ? 0.97 : 1.0,
        duration: reduceMotion ? Duration.zero : const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: widget.tint,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: AppColors.pinkPrimary.withValues(alpha: 0.35),
            ),
            boxShadow: [
              BoxShadow(
                color: AppColors.pinkDeep.withValues(alpha: 0.10),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const PixelImage(AppAssets.tinyCoin, width: 22, height: 22),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(widget.title, style: AppTextStyles.cardTitle),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(widget.subtitle, style: AppTextStyles.caption),
              const SizedBox(height: 12),
              Text(Formatters.money(widget.price), style: AppTextStyles.price),
              const SizedBox(height: 6),
              Row(
                children: [
                  Icon(icon, size: 16, color: textColor),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      '${Formatters.signedMoney(widget.change)} '
                      '(${Formatters.percent(widget.changePercent)})',
                      style: AppTextStyles.change.copyWith(color: textColor),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              const Text(
                'Bir önceki ölçüme göre',
                style: AppTextStyles.caption,
              ),
              const SizedBox(height: 12),
              SizedBox(
                height: 56,
                child: MiniSparkline(values: widget.series, color: lineColor),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
