import 'package:flutter/material.dart';

import '../models/promo.dart';
import 'product_image.dart';

/// Баннер акции. Главный пример виджета STACK — слои накладываются друг на друга:
///
///   Stack
///   ├─ 1. картинка на весь баннер
///   ├─ 2. полупрозрачный градиент (чтобы текст читался)
///   ├─ 3. Align(centerLeft) → текст акции
///   ├─ 4. Align(topRight) → значок «%» или «→»
///   └─ 5. прозрачный InkWell поверх всего — ловит нажатие
class PromoBannerCard extends StatelessWidget {
  const PromoBannerCard({super.key, required this.banner, required this.onTap});

  final PromoBanner banner;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final code = banner.promoCode;

    return SizedBox(
      width: 300,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Stack(
          children: [
            // 1. Фон-картинка
            Positioned.fill(child: ProductImage(banner.image)),
            // 2. Градиент слева направо: тёмный → прозрачный
            Positioned.fill(
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Color(0xCC000000), Color(0x00000000)],
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                  ),
                ),
              ),
            ),
            // 3. Текст
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: SizedBox(
                  width: 180,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        banner.title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      // Flexible: если места по высоте мало (крупный шрифт в настройках
                      // телефона), подзаголовок сожмётся, а не «вылезет» за баннер.
                      Flexible(
                        child: Text(
                          banner.subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(color: Color(0xDDFFFFFF), fontSize: 12),
                        ),
                      ),
                      if (code != null) ...[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            border: Border.all(color: Colors.white),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            code,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 1.5,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            // 4. Значок в правом верхнем углу
            Align(
              alignment: Alignment.topRight,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: CircleAvatar(
                  radius: 14,
                  backgroundColor: Colors.white,
                  child: Icon(
                    code != null ? Icons.percent : Icons.arrow_forward,
                    size: 16,
                    color: const Color(0xFF5D4037),
                  ),
                ),
              ),
            ),
            // 5. Нажатие по всему баннеру
            Positioned.fill(
              child: Material(
                color: Colors.transparent,
                child: InkWell(onTap: onTap),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
