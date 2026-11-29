import 'package:flutter/material.dart';

import '../../core/theme/app_text_styles.dart';
import 'pixel_image.dart';

/// Henüz geliştirilmemiş sekmeler için geçici ekran.
class PlaceholderPage extends StatelessWidget {
  const PlaceholderPage({
    super.key,
    required this.title,
    required this.message,
    required this.imageAsset,
  });

  final String title;
  final String message;
  final String imageAsset;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              PixelImage(imageAsset, width: 96, height: 96),
              const SizedBox(height: 16),
              Text(
                title,
                style: AppTextStyles.appTitle.copyWith(fontSize: 22),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: AppTextStyles.body.copyWith(
                  color: AppTextStyles.caption.color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
