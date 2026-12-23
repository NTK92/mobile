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
class CartTab extends StatelessWidget {
  const CartTab({super.key, required this.facade, required this.onShowOrders});

  final CoffeeShopFacade facade;
  final VoidCallback onShowOrders;

  /// Оформление: «вперёд» на экран оформления, «назад» получаем созданный заказ,
  /// затем снова «вперёд» — на экран успеха, передавая ему этот заказ.
  Future<void> _checkout(BuildContext context, Cart cart) async {
    final order = await Navigator.push<Order>(
      context,
      MaterialPageRoute(
        builder: (_) => CheckoutScreen(facade: facade, cart: cart),
      ),
    );
    if (order == null || !context.mounted) return; // пользователь вернулся без заказа

    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => OrderSuccessScreen(order: order, onShowOrders: onShowOrders),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Cart>(
      valueListenable: facade.cart,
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
                    onDismissed: (_) => facade.removeFromCart(item.id),
                    child: _CartItemTile(
                      item: item,
                      onChanged: (newQuantity) =>
                          facade.changeQuantity(item.id, newQuantity - item.quantity),
                    ),
                  );
                },
              ),
            ),
            _Summary(cart: cart, onCheckout: () => _checkout(context, cart)),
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

/// Нижняя панель: сумма и кнопка оформления.
class _Summary extends StatelessWidget {
  const _Summary({required this.cart, required this.onCheckout});

  final Cart cart;
  final VoidCallback onCheckout;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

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
          PriceRow(label: 'Итого', value: rub(cart.total)),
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
