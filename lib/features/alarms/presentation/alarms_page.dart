import 'package:flutter/material.dart';

import '../../../core/constants/app_assets.dart';
import '../../../shared/widgets/placeholder_page.dart';

class AlarmsPage extends StatelessWidget {
  const AlarmsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderPage(
      title: 'Bildirimler',
      message: 'Hedef fiyat ve yüzde değişim alarmların burada listelenecek.',
      imageAsset: AppAssets.bell,
    );
  }
}
