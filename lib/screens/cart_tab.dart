import 'package:flutter/material.dart';

import '../facade/coffee_shop_facade.dart';
import '../models/cart.dart';
import '../models/order.dart';
import '../utils/format.dart';
import '../widgets/common.dart';
import '../widgets/product_image.dart';
import 'checkout_screen.dart';
import 'order_success_screen.dart';

/// Вкладка «Корзина». Данные — из JSON-файла (через фасад).
///
/// Экран не загружает корзину сам: он ПОДПИСАН на `facade.cart` (ValueNotifier)
/// через ValueListenableBuilder и перерисовывается при любом изменении корзины —
/// в том числе сделанном на другом экране (например, «Повторить заказ»).
class CartTab extends StatefulWidget {
  const CartTab({super.key, required this.facade, required this.onShowOrders});

  final CoffeeShopFacade facade;
  final VoidCallback onShowOrders;

  @override
  State<CartTab> createState() => _CartTabState();
}

class _CartTabState extends State<CartTab> {
  final _promoController = TextEditingController();
  bool _applyingPromo = false;

  @override
  void dispose() {
    _promoController.dispose();
    super.dispose();
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _applyPromo() async {
    final code = _promoController.text.trim();
    if (code.isEmpty) return;
    FocusScope.of(context).unfocus(); // спрятать клавиатуру

    setState(() => _applyingPromo = true);
    try {
      final promo = await widget.facade.applyPromoCode(code);
      if (!mounted) return;
      _promoController.clear();
      _showMessage('Промокод применён: ${promo.description}');
    } on Exception catch (e) {
      if (mounted) _showMessage('$e');
    } finally {
      // finally выполняется всегда — и при успехе, и при ошибке
      if (mounted) setState(() => _applyingPromo = false);
    }
  }

  /// Оформление: «вперёд» на экран оформления, «назад» получаем созданный заказ,
  /// затем снова «вперёд» — на экран успеха, передавая ему этот заказ.
  Future<void> _checkout(Cart cart) async {
    final order = await Navigator.push<Order>(
      context,
      MaterialPageRoute(
        builder: (_) => CheckoutScreen(facade: widget.facade, cart: cart),
      ),
    );
    if (order == null || !mounted) return; // пользователь вернулся без заказа

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OrderSuccessScreen(order: order, onShowOrders: widget.onShowOrders),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Cart>(
      valueListenable: widget.facade.cart,
      builder: (context, cart, _) {
        if (cart.isEmpty) {
          return const EmptyState(
            icon: Icons.shopping_bag_outlined,
            title: 'Корзина пуста',
            message: 'Загляните в меню — там много вкусного',
          );
        }

        return Column(
          children: [
            Expanded(
              // ListView.builder создаёт элементы лениво — только видимые на экране.
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(vertical: 8),
                itemCount: cart.items.length,
                itemBuilder: (context, index) {
                  final item = cart.items[index];
                  // Dismissible — удаление свайпом влево.
                  return Dismissible(
                    key: ValueKey(item.id),
                    direction: DismissDirection.endToStart,
                    background: Container(
                      color: Theme.of(context).colorScheme.errorContainer,
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: const Align(
                        alignment: Alignment.centerRight,
                        child: Icon(Icons.delete_outline),
                      ),
                    ),
                    onDismissed: (_) => widget.facade.removeFromCart(item.id),
                    child: _CartItemTile(
                      item: item,
                      onChanged: (newQuantity) => widget.facade
                          .changeQuantity(item.id, newQuantity - item.quantity),
                    ),
                  );
                },
              ),
            ),
            _Summary(
              cart: cart,
              promoController: _promoController,
              applyingPromo: _applyingPromo,
              onApplyPromo: _applyPromo,
              onRemovePromo: widget.facade.removePromoCode,
              onCheckout: () => _checkout(cart),
            ),
          ],
        );
      },
    );
  }
}

/// Строка корзины.
class _CartItemTile extends StatelessWidget {
  const _CartItemTile({required this.item, required this.onChanged});

  final CartItem item;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        children: [
          ProductImage(item.image, width: 64, height: 64, borderRadius: 12),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.title, style: theme.textTheme.titleSmall),
                Text(item.optionsLabel, style: theme.textTheme.bodySmall),
                const SizedBox(height: 4),
                Text(rub(item.total), style: theme.textTheme.titleSmall?.copyWith(
                  color: theme.colorScheme.primary,
                )),
              ],
            ),
          ),
          // min: 0 — уменьшение до нуля удаляет позицию (это делает фасад)
          QuantityStepper(value: item.quantity, min: 0, onChanged: onChanged),
        ],
      ),
    );
  }
}

/// Нижняя панель: промокод, суммы и кнопка оформления.
class _Summary extends StatelessWidget {
  const _Summary({
    required this.cart,
    required this.promoController,
    required this.applyingPromo,
    required this.onApplyPromo,
    required this.onRemovePromo,
    required this.onCheckout,
  });

  final Cart cart;
  final TextEditingController promoController;
  final bool applyingPromo;
  final VoidCallback onApplyPromo;
  final VoidCallback onRemovePromo;
  final VoidCallback onCheckout;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final promo = cart.promo;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        boxShadow: const [BoxShadow(color: Color(0x22000000), blurRadius: 12)],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (promo == null)
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: promoController,
                    textCapitalization: TextCapitalization.characters,
                    decoration: const InputDecoration(
                      hintText: 'Промокод (например, COFFEE10)',
                      prefixIcon: Icon(Icons.local_offer_outlined),
                      isDense: true,
                      border: OutlineInputBorder(),
                    ),
                    onSubmitted: (_) => onApplyPromo(),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.tonal(
                  onPressed: applyingPromo ? null : onApplyPromo,
                  child: applyingPromo
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Text('Применить'),
                ),
              ],
            )
          else ...[
            Row(
              children: [
                Icon(Icons.local_offer, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Expanded(child: Text('${promo.code}: ${promo.description}')),
                IconButton(
                  tooltip: 'Убрать промокод',
                  onPressed: onRemovePromo,
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            // Промокод есть, но сумма меньше минимальной — подсказываем.
            if (cart.subtotal < promo.minTotal)
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Добавьте ещё на ${rub(promo.minTotal - cart.subtotal)}, чтобы получить скидку',
                  style: TextStyle(color: theme.colorScheme.error, fontSize: 12),
                ),
              ),
          ],
          const SizedBox(height: 8),
          PriceRow(label: 'Сумма', value: rub(cart.subtotal)),
          if (cart.discount > 0) PriceRow(label: 'Скидка', value: rub(-cart.discount)),
          PriceRow(label: 'Итого', value: rub(cart.total), bold: true),
          const SizedBox(height: 12),
          FilledButton.icon(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(50)),
            onPressed: onCheckout,
            icon: const Icon(Icons.shopping_bag),
            label: const Text('Оформить заказ'),
          ),
        ],
      ),
    );
  }
}
