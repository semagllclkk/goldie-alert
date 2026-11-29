import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../../core/utils/formatters.dart';
import '../data/alarm_repository.dart';
import '../data/price_alarm.dart';
import 'alarm_form_dialog.dart';

class AlarmsPage extends StatelessWidget {
  const AlarmsPage({super.key, this.repository});

  final AlarmRepository? repository;

  @override
  Widget build(BuildContext context) {
    final alarmRepository = repository;
    if (alarmRepository == null) {
      return const SafeArea(
        child: Center(child: Text('Alarm servisi kullanılamıyor.')),
      );
    }

    return AnimatedBuilder(
      animation: alarmRepository,
      builder: (context, _) => SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Bildirimler', style: AppTextStyles.appTitle),
                      const SizedBox(height: 4),
                      const Text(
                        'Gram altın fiyatı uygulama açıkken dakikada bir '
                        'kontrol edilir.',
                        style: AppTextStyles.subtitle,
                      ),
                    ],
                  ),
                ),
                IconButton.filled(
                  tooltip: 'Alarm ekle',
                  onPressed: () => _createAlarm(context, alarmRepository),
                  icon: const Icon(Icons.add_rounded),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (!alarmRepository.notificationsEnabled)
              _NoticeCard(
                text:
                    'Alarmların bildirim göndermesi için Ayarlar’dan '
                    'bildirim iznini aç.',
                icon: Icons.notifications_off_outlined,
              ),
            if (alarmRepository.notificationError case final error?)
              _NoticeCard(text: error, icon: Icons.error_outline_rounded),
            if (alarmRepository.alarms.isEmpty)
              const _EmptyAlarms()
            else
              for (final alarm in alarmRepository.alarms)
                _AlarmTile(
                  alarm: alarm,
                  onToggle: (enabled) => _updateAlarm(
                    context,
                    () => alarmRepository.setAlarmEnabled(alarm.id, enabled),
                  ),
                  onDelete: () => _updateAlarm(
                    context,
                    () => alarmRepository.deleteAlarm(alarm.id),
                  ),
                ),
          ],
        ),
      ),
    );
  }

  Future<void> _createAlarm(
    BuildContext context,
    AlarmRepository alarmRepository,
  ) async {
    await showAlarmFormDialog(context, alarmRepository);
  }

  Future<void> _updateAlarm(
    BuildContext context,
    Future<void> Function() update,
  ) async {
    try {
      await update();
    } on AlarmStoreException catch (error) {
      if (context.mounted) _showError(context, error.message);
    } on Exception catch (error) {
      if (context.mounted) _showError(context, 'İşlem tamamlanamadı: $error');
    }
  }

  void _showError(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}

class _AlarmTile extends StatelessWidget {
  const _AlarmTile({
    required this.alarm,
    required this.onToggle,
    required this.onDelete,
  });

  final PriceAlarm alarm;
  final ValueChanged<bool> onToggle;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final priceLabel = alarm.priceKind == AlarmPriceKind.buy
        ? 'Alış · sen satarken'
        : 'Satış · sen alırken';
    final conditionLabel = alarm.direction == AlarmDirection.above
        ? 'şu fiyata yükselince'
        : 'şu fiyata düşünce';
    final status = alarm.triggeredAt != null
        ? 'Tetiklendi · ${Formatters.dateTime(alarm.triggeredAt!.toLocal())}'
        : alarm.enabled
        ? 'Etkin'
        : 'Duraklatıldı';

    return Card(
      color: AppColors.surface,
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
        child: Row(
          children: [
            Icon(
              alarm.priceKind == AlarmPriceKind.buy
                  ? Icons.south_west_rounded
                  : Icons.north_east_rounded,
              color: AppColors.pinkDeep,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(priceLabel, style: AppTextStyles.cardTitle),
                  Text(
                    '$conditionLabel ${Formatters.money(alarm.target)}',
                    style: AppTextStyles.body,
                  ),
                  Text(status, style: AppTextStyles.caption),
                ],
              ),
            ),
            Switch(value: alarm.enabled, onChanged: onToggle),
            IconButton(
              tooltip: 'Alarmı sil',
              onPressed: onDelete,
              icon: const Icon(Icons.delete_outline_rounded),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyAlarms extends StatelessWidget {
  const _EmptyAlarms();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.lavender,
        borderRadius: BorderRadius.circular(20),
      ),
      child: const Column(
        children: [
          Icon(Icons.notifications_active_outlined, size: 36),
          SizedBox(height: 8),
          Text('Henüz alarmın yok.', style: AppTextStyles.cardTitle),
          SizedBox(height: 4),
          Text(
            'Bir hedef fiyat belirleyip değişimi takip etmeye başla.',
            textAlign: TextAlign.center,
            style: AppTextStyles.body,
          ),
        ],
      ),
    );
  }
}

class _NoticeCard extends StatelessWidget {
  const _NoticeCard({required this.text, required this.icon});

  final String text;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.cream,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Icon(icon, color: AppColors.textPrimary),
            const SizedBox(width: 10),
            Expanded(child: Text(text, style: AppTextStyles.body)),
          ],
        ),
      ),
    );
  }
}
