import 'package:flutter/material.dart';

/// Картинка товара (виджет Image).
///
/// Сервер присылает строку `image`. Если это URL — грузим из сети
/// (Image.network), иначе — из ресурсов приложения (Image.asset).
/// Если картинку загрузить не удалось — показываем заглушку с иконкой.
class ProductImage extends StatelessWidget {
  const ProductImage(
    this.image, {
    super.key,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius = 0,
  });

  final String image;
  final double? width; // null — займёт сколько даст родитель
  final double? height;
  final BoxFit fit;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    final Widget picture = image.startsWith('http')
        ? Image.network(
            image,
            width: width,
            height: height,
            fit: fit,
            errorBuilder: (context, error, stack) => _placeholder(),
          )
        : Image.asset(
            'assets/images/$image',
            width: width,
            height: height,
            fit: fit,
            errorBuilder: (context, error, stack) => _placeholder(),
          );

    if (borderRadius == 0) return picture;
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: picture,
    );
  }

  Widget _placeholder() => Container(
        width: width,
        height: height,
        color: const Color(0xFFD7CCC8),
        child: const Center(
          child: Icon(Icons.local_cafe, color: Color(0xFF6D4C41), size: 32),
        ),
      );
}
