import 'package:flutter/material.dart';

import '../../../core/constants/app_assets.dart';
import '../../../shared/widgets/placeholder_page.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderPage(
      title: 'Ayarlar',
      message: 'Bildirim izni, veri kaynağı ve gizlilik notu burada olacak.',
      imageAsset: AppAssets.settings,
    );
  }
}
