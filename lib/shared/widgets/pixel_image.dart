import 'package:flutter/material.dart';

/// Pixel-art PNG göstermek için ortak widget.
///
/// Görseller ~300 px boyunda, ekranda ise 24-60 dp (yaklaşık 70-180 fiziksel piksel)
/// gösteriliyor. Yani KÜÇÜLTME yapılıyor. Bu durumda FilterQuality.none
/// kenarları tırtıklı gösterir; medium daha temiz sonuç verir.
/// Görseli ekranda kendi boyutundan BÜYÜK göstermeye başlarsan `none` kullan.
class PixelImage extends StatelessWidget {
  const PixelImage(
    this.asset, {
    super.key,
    this.width,
    this.height,
    this.semanticLabel,
  });

  final String asset;
  final double? width;
  final double? height;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      asset,
      width: width,
      height: height,
      fit: BoxFit.contain,
      filterQuality: FilterQuality.medium,
      // Dekoratif görseller ekran okuyucuda gürültü yapmasın.
      excludeFromSemantics: semanticLabel == null,
      semanticLabel: semanticLabel,
      // Dosya bulunamazsa uygulama çökmesin; boşluk bırak.
      errorBuilder: (context, error, stack) =>
          SizedBox(width: width, height: height),
    );
  }
}
