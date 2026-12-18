import 'package:flutter/material.dart';

import '../models/product.dart';
import '../utils/format.dart';
import 'product_image.dart';

/// Карточка товара в меню (StatelessWidget).
///
/// Схема разметки:
///   Card
///   └─ InkWell (нажатие)
///      └─ Padding
///         └─ Row
///            ├─ ProductImage (картинка 88×88)
///            └─ Expanded  ← занимает всё оставшееся место по ширине
///               └─ Column
///                  ├─ Row [название | метка «Хит»]
///                  ├─ описание
///                  └─ Row [цена | старая цена]
class ProductCard extends StatelessWidget {
  const ProductCard({super.key, required this.product, required this.onTap});

  final Product product;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tag = product.tag;
    final description = product.description;
    final oldPrice = product.oldPrice;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(10),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Hero(
                // Hero — плавный «перелёт» картинки на экран товара
                tag: 'product-image-${product.id}',
                child: ProductImage(product.image, width: 88, height: 88, borderRadius: 12),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            product.title,
                            style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                          ),
                        ),
                        if (tag != null) _TagLabel(tag),
                      ],
                    ),
                    if (description != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall,
                      ),
                    ],
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Text(
                          'от ${rub(product.price)}',
                          style: theme.textTheme.titleSmall?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (product.hasDiscount && oldPrice != null) ...[
                          const SizedBox(width: 6),
                          Text(
                            rub(oldPrice),
                            style: theme.textTheme.bodySmall?.copyWith(
                              decoration: TextDecoration.lineThrough,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Метка «Хит» / «Новинка».
class _TagLabel extends StatelessWidget {
  const _TagLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(left: 6),
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: text == 'Новинка' ? const Color(0xFF43A047) : const Color(0xFFE53935),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
      ),
    );
  }
}
