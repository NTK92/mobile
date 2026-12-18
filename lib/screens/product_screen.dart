import 'package:flutter/material.dart';

import '../facade/coffee_shop_facade.dart';
import '../models/product.dart';
import '../utils/format.dart';
import '../widgets/common.dart';
import '../widgets/product_image.dart';

/// Экран товара: выбор размера, добавок, количества и добавление в корзину.
///
/// ПЕРЕДАЧА ДАННЫХ:
///  * «вперёд» — краткий [product] приходит через конструктор из меню;
///    его сразу показываем, а полные данные (размеры, добавки) догружаем по сети;
///  * «назад» — при добавлении в корзину закрываем экран через
///    `Navigator.pop(context, true)`, и меню узнаёт, что товар добавлен.
class ProductScreen extends StatefulWidget {
  const ProductScreen({super.key, required this.facade, required this.product});

  final CoffeeShopFacade facade;
  final Product product;

  @override
  State<ProductScreen> createState() => _ProductScreenState();
}

class _ProductScreenState extends State<ProductScreen> {
  Product? _details; // null, пока полные данные не загружены
  Object? _error; // ошибка загрузки (или null)

  ProductSize? _size; // выбранный размер
  final Set<String> _addonIds = {}; // выбранные добавки
  int _quantity = 1;
  bool _adding = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _error = null);
    try {
      final details = await widget.facade.getProduct(widget.product.id);
      if (!mounted) return;
      setState(() {
        _details = details;
        // firstOrNull — null, если размеров нет (защита от «пустых» данных сервера)
        _size = details.sizes.firstOrNull;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = e);
    }
  }

  /// Пока детали не загружены — показываем краткие данные из меню.
  Product get _product => _details ?? widget.product;

  List<Addon> get _selectedAddons =>
      _product.addons.where((a) => _addonIds.contains(a.id)).toList();

  int get _unitPrice =>
      (_size?.price ?? _product.price) +
      _selectedAddons.fold(0, (sum, a) => sum + a.price);

  Future<void> _addToCart() async {
    final size = _size;
    if (size == null) return;

    setState(() => _adding = true);
    await widget.facade.addToCart(
      product: _product,
      size: size,
      addons: _selectedAddons,
      quantity: _quantity,
    );
    if (!mounted) return;
    // Навигация «назад» С РЕЗУЛЬТАТОМ: true = товар добавлен.
    Navigator.pop(context, true);
  }

  @override
  Widget build(BuildContext context) {
    final product = _product;
    final theme = Theme.of(context);
    final composition = product.composition;
    final description = product.description;

    return Scaffold(
      appBar: AppBar(title: Text(product.title)),
      body: ListView(
        children: [
          _Header(product: product),

          // ---- Row из двух равных колонок (Expanded делит ширину поровну) ----
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
            child: Row(
              children: [
                Expanded(
                  child: _InfoTile(
                    icon: Icons.payments_outlined,
                    title: 'Цена',
                    value: 'от ${rub(product.price)}',
                  ),
                ),
                Expanded(
                  child: _InfoTile(
                    icon: Icons.straighten,
                    title: 'Размеров',
                    value: _details == null ? '…' : '${product.sizes.length}',
                  ),
                ),
              ],
            ),
          ),

          if (description != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: Text(description, style: theme.textTheme.bodyLarge),
            ),

          // ---- Детали: загрузка / ошибка / форма выбора ----
          if (_error != null)
            EmptyState(
              icon: Icons.cloud_off,
              title: 'Не удалось загрузить детали',
              message: '$_error',
              actionLabel: 'Повторить',
              onAction: _load,
            )
          else if (_details == null)
            const Padding(
              padding: EdgeInsets.all(32),
              child: Center(child: CircularProgressIndicator()),
            )
          else ...[
            if (composition != null) ...[
              const SectionTitle('Состав'),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(composition),
              ),
            ],
            const SectionTitle('Размер'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final s in product.sizes)
                    ChoiceChip(
                      label: Text('${s.label} · ${rub(s.price)}'),
                      selected: _size?.code == s.code,
                      onSelected: (_) => setState(() => _size = s),
                    ),
                ],
              ),
            ),
            if (product.addons.isNotEmpty) ...[
              const SectionTitle('Добавки'),
              for (final addon in product.addons)
                CheckboxListTile(
                  value: _addonIds.contains(addon.id),
                  title: Text(addon.title),
                  secondary: Text(addon.price == 0 ? 'бесплатно' : '+${rub(addon.price)}'),
                  controlAffinity: ListTileControlAffinity.leading,
                  onChanged: (checked) => setState(() {
                    // checked имеет тип bool? (nullable) — поэтому сравниваем с true
                    if (checked == true) {
                      _addonIds.add(addon.id);
                    } else {
                      _addonIds.remove(addon.id);
                    }
                  }),
                ),
            ],
            const SectionTitle('Количество'),
            Align(
              alignment: Alignment.centerLeft,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: QuantityStepper(
                  value: _quantity,
                  onChanged: (v) => setState(() => _quantity = v),
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ],
      ),
      // ---- Кнопка внизу экрана ----
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            // null делает кнопку неактивной, пока детали не загружены
            onPressed: (_size == null || _adding) ? null : _addToCart,
            icon: const Icon(Icons.add_shopping_cart),
            label: Text('В корзину · ${rub(_unitPrice * _quantity)}'),
          ),
        ),
      ),
    );
  }
}

/// Шапка товара: картинка + градиент + название + цена (виджет Stack).
class _Header extends StatelessWidget {
  const _Header({required this.product});

  final Product product;

  @override
  Widget build(BuildContext context) {
    final tag = product.tag;
    final oldPrice = product.oldPrice;

    return SizedBox(
      height: 240,
      child: Stack(
        children: [
          Positioned.fill(
            child: Hero(
              tag: 'product-image-${product.id}',
              child: ProductImage(product.image),
            ),
          ),
          // Затемнение снизу, чтобы белый текст читался на любой картинке.
          Positioned.fill(
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0x00000000), Color(0xAA000000)],
                ),
              ),
            ),
          ),
          // Метка «Хит/Новинка» — в левом верхнем углу.
          if (tag != null)
            Align(
              alignment: Alignment.topLeft,
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Chip(
                  avatar: const Icon(Icons.star, size: 16, color: Colors.amber),
                  label: Text(tag),
                ),
              ),
            ),
          // Скидка — в правом верхнем углу.
          if (product.hasDiscount && oldPrice != null)
            Align(
              alignment: Alignment.topRight,
              child: Container(
                margin: const EdgeInsets.all(12),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFE53935),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Было ${rub(oldPrice)}',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          // Название — внизу слева.
          Align(
            alignment: Alignment.bottomLeft,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                product.title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Колонка «иконка / подпись / значение».
class _InfoTile extends StatelessWidget {
  const _InfoTile({required this.icon, required this.title, required this.value});

  final IconData icon;
  final String title;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      children: [
        Icon(icon, color: theme.colorScheme.primary),
        const SizedBox(height: 4),
        Text(title, style: theme.textTheme.labelSmall),
        Text(value, style: theme.textTheme.titleSmall),
      ],
    );
  }
}
