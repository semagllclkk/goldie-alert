import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_text_styles.dart';
import '../../alarms/data/alarm_repository.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, this.alarmRepository});

  final AlarmRepository? alarmRepository;

  @override
  Widget build(BuildContext context) {
    final repository = alarmRepository;
    if (repository == null) {
      return const SafeArea(
        child: Center(child: Text('Ayarlar kullanılamıyor.')),
      );
    }

    return AnimatedBuilder(
      animation: repository,
      builder: (context, _) => SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          children: [
            Text('Ayarlar', style: AppTextStyles.appTitle),
            const SizedBox(height: 4),
            const Text(
              'Uygulamanın çalışma tercihlerini yönet.',
              style: AppTextStyles.subtitle,
            ),
            const SizedBox(height: 18),
            Card(
              color: AppColors.surface,
              child: SwitchListTile(
                secondary: const Icon(Icons.notifications_active_outlined),
                title: const Text('Alarm bildirimleri'),
                subtitle: Text(
                  repository.notificationsEnabled
                      ? 'Fiyat hedefin gerçekleştiğinde bildirim alırsın.'
                      : 'Kapalı. Bildirim almak için izni aç.',
                ),
                value: repository.notificationsEnabled,
                onChanged: (enabled) =>
                    _setNotifications(context, repository, enabled),
              ),
            ),
            const SizedBox(height: 12),
            const _SettingsCard(
              icon: Icons.currency_exchange_rounded,
              title: 'Fiyat kaynağı',
              body:
                  'Gram altın alış ve satış verileri Truncgil Finans’tan '
                  'alınır. Uygulama açıkken dakikada bir, yeniden açıldığında '
                  'hemen yenileme dener. Haftalık grafik GoldPrice.dev spot '
                  'verisini ve Frankfurter tarihsel USD/TRY kurunu kullanır; '
                  'spot fiyat 15 dakika gecikmeli olabilir.',
            ),
            const SizedBox(height: 12),
            const _SettingsCard(
              icon: Icons.storage_outlined,
              title: 'Veri ve gizlilik',
              body:
                  'Fiyat geçmişin ve alarmların bu cihazda saklanır. Hesap '
                  'oluşturulmaz. Fiyat isteği için yalnızca seçili fiyat '
                  'sağlayıcısına bağlanılır.',
            ),
            const SizedBox(height: 12),
            const _SettingsCard(
              icon: Icons.info_outline_rounded,
              title: 'Fiyatların kullanımı',
              body:
                  'Grafik ve alarm değerleri fiyat sağlayıcısının piyasa '
                  'referansıdır; kuyumcu teklifi veya yatırım tavsiyesi '
                  'değildir.',
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _setNotifications(
    BuildContext context,
    AlarmRepository repository,
    bool enabled,
  ) async {
    try {
      final granted = await repository.setNotificationsEnabled(enabled);
      if (!granted && context.mounted) {
        _showMessage(
          context,
          'Bildirim izni verilmedi. İzni cihaz ayarlarından açabilirsin.',
        );
      }
    } on AlarmStoreException catch (error) {
      if (context.mounted) _showMessage(context, error.message);
    } on PriceAlertException catch (error) {
      if (context.mounted) _showMessage(context, error.message);
    } on Exception catch (error) {
      if (context.mounted) {
        _showMessage(context, 'Bildirim ayarı değiştirilemedi: $error');
      }
    }
  }

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message)));
  }
}

class _SettingsCard extends StatelessWidget {
  const _SettingsCard({
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: AppColors.surface,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: AppColors.pinkDeep),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppTextStyles.cardTitle),
                  const SizedBox(height: 4),
                  Text(body, style: AppTextStyles.body),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
