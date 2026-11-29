import 'package:flutter/material.dart';

import '../../../core/constants/app_assets.dart';
import '../../../shared/widgets/placeholder_page.dart';

class HistoryPage extends StatelessWidget {
  const HistoryPage({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderPage(
      title: 'Geçmiş',
      message: 'Alış ve satış fiyatı grafiklerin burada olacak.',
      imageAsset: AppAssets.chartUp,
    );
  }
}
