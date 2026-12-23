import 'package:flutter/material.dart';

import '../facade/coffee_shop_facade.dart';
import '../models/order.dart';
import '../utils/format.dart';
import '../widgets/common.dart';
import '../widgets/product_image.dart';
import 'order_details_screen.dart';

/// Вкладка «Мои заказы». Данные — из SQLite (через фасад), работает и без сети.
///
/// Здесь вместо FutureBuilder показан «ручной» способ загрузки:
/// флаги _loading / _error и список _orders в состоянии виджета.
class OrdersTab extends StatefulWidget {
  const OrdersTab({super.key, required this.facade, required this.onOpenCart});

  final CoffeeShopFacade facade;
  final VoidCallback onOpenCart;

  @override
  State<OrdersTab> createState() => _OrdersTabState();
}

class _OrdersTabState extends State<OrdersTab> {
  List<Order> _orders = [];
  bool _loading = true;
  Object? _error;

  @override
  void initState() {
    super.initState();
    // Подписка: при любом изменении истории (новый заказ, статус, удаление)
    // фасад увеличит ordersRevision, и мы перечитаем список из SQLite.
    widget.facade.ordersRevision.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    widget.facade.ordersRevision.removeListener(_load); // обязательно отписываемся
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final orders = await widget.facade.getOrderHistory();
      if (!mounted) return;
      setState(() {
        _orders = orders;
        _loading = false;
        _error = null;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _error = e;
      });
    }
  }

  Future<void> _openDetails(Order order) async {
    // Экран деталей вернёт true, если пользователь нажал «Повторить заказ».
    final repeated = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (_) => OrderDetailsScreen(facade: widget.facade, order: order),
      ),
    );
    if (repeated == true) widget.onOpenCart();
  }

  Future<void> _delete(Order order) async {
    // Сначала убираем из списка на экране (этого требует Dismissible),
    // потом удаляем из базы.
    setState(() => _orders = _orders.where((o) => o.id != order.id).toList());
    await widget.facade.deleteOrder(order.id);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Заказ ${order.number} удалён из истории')),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Center(child: CircularProgressIndicator());

    final error = _error;
    if (error != null) {
      return EmptyState(
        icon: Icons.error_outline,
        title: 'Не удалось прочитать историю',
        message: '$error',
        actionLabel: 'Повторить',
        onAction: _load,
      );
    }

    if (_orders.isEmpty) {
      return const EmptyState(
        icon: Icons.receipt_long_outlined,
        title: 'Заказов пока нет',
        message: 'Оформленные заказы появятся здесь и сохранятся на устройстве',
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: _orders.length,
      itemBuilder: (context, index) {
        final order = _orders[index];
        return Dismissible(
          key: ValueKey(order.id),
          direction: DismissDirection.startToEnd,
          background: Container(
            color: Theme.of(context).colorScheme.errorContainer,
            alignment: Alignment.centerRight,
            padding: const EdgeInsets.only(right: 24),
            child: const Icon(Icons.delete_outline),
          ),
          onDismissed: (_) => _delete(order),
          child: _OrderCard(order: order, onTap: () => _openDetails(order)),
        );
      },
    );
  }
}

/// Карточка заказа в списке.
class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order, required this.onTap});

  final Order order;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Покажем картинки первых трёх позиций.
    final previews = order.items.take(3).toList();

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    'Заказ ${order.number}',
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                  ),
                  const Spacer(),
                  StatusChip(order.status),
                ],
              ),
              const SizedBox(height: 4),
              Text(formatDateTime(order.createdAt), style: theme.textTheme.bodySmall),
              const SizedBox(height: 10),
              Row(
                children: [
                  for (final item in previews)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: ProductImage(item.image, width: 40, height: 40, borderRadius: 8),
                    ),
                  if (order.items.length > previews.length)
                    Text('+${order.items.length - previews.length}'),
                  const Spacer(),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('${order.itemCount} шт.', style: theme.textTheme.bodySmall),
                      Text(
                        rub(order.total),
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
