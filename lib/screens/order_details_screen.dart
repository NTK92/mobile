import 'package:flutter/material.dart';

import '../facade/coffee_shop_facade.dart';
import '../models/order.dart';
import '../utils/format.dart';
import '../widgets/common.dart';
import '../widgets/product_image.dart';

/// Детали заказа: прогресс статуса, позиции, суммы.
/// Кнопки: «Обновить статус» (сеть → SQLite) и «Повторить заказ» (SQLite → файл корзины).
class OrderDetailsScreen extends StatefulWidget {
  const OrderDetailsScreen({super.key, required this.facade, required this.order});

  final CoffeeShopFacade facade;
  final Order order;

  @override
  State<OrderDetailsScreen> createState() => _OrderDetailsScreenState();
}

class _OrderDetailsScreenState extends State<OrderDetailsScreen> {
  // Копия заказа в состоянии: статус может обновиться.
  late Order _order = widget.order;
  bool _refreshing = false;

  Future<void> _refreshStatus() async {
    setState(() => _refreshing = true);
    try {
      final updated = await widget.facade.refreshOrderStatus(_order);
      if (!mounted) return;
      setState(() => _order = updated);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Статус: ${updated.status.title}')),
      );
    } on Exception catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  Future<void> _repeat() async {
    await widget.facade.repeatOrder(_order);
    if (!mounted) return;
    Navigator.pop(context, true); // «назад» с результатом: заказ повторён
  }

  @override
  Widget build(BuildContext context) {
    final order = _order;
    final theme = Theme.of(context);
    final comment = order.comment;
    final promoCode = order.promoCode;

    return Scaffold(
      appBar: AppBar(title: Text('Заказ ${order.number}')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    formatDateTime(order.createdAt),
                    style: theme.textTheme.bodyMedium,
                  ),
                ),
                StatusChip(order.status),
              ],
            ),
          ),
          _StatusProgress(status: order.status),
          const SectionTitle('Состав заказа'),
          for (final item in order.items)
            ListTile(
              leading: ProductImage(item.image, width: 48, height: 48, borderRadius: 8),
              title: Text('${item.title} × ${item.quantity}'),
              subtitle: Text(item.optionsLabel),
              trailing: Text(rub(item.total)),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                const Divider(),
                PriceRow(label: 'Сумма', value: rub(order.subtotal)),
                if (order.discount > 0)
                  PriceRow(
                    label: promoCode != null ? 'Скидка ($promoCode)' : 'Скидка',
                    value: rub(-order.discount),
                  ),
                PriceRow(label: 'Итого', value: rub(order.total), bold: true),
              ],
            ),
          ),
          if (comment != null) ...[
            const SectionTitle('Комментарий'),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(comment),
            ),
          ],
          const SizedBox(height: 24),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: (_refreshing || !order.isActive) ? null : _refreshStatus,
                    icon: _refreshing
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.refresh),
                    label: const Text('Статус'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: _repeat,
                    icon: const Icon(Icons.replay),
                    label: const Text('Повторить'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Прогресс заказа: ● принят ── ● готовится ── ● готов.
/// Хороший пример Row + Expanded: линии-соединители растягиваются между кружками.
class _StatusProgress extends StatelessWidget {
  const _StatusProgress({required this.status});

  final OrderStatus status;

  static const _steps = [
    (OrderStatus.accepted, Icons.receipt, 'Принят'),
    (OrderStatus.preparing, Icons.coffee_maker, 'Готовится'),
    (OrderStatus.ready, Icons.check_circle, 'Готов'),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // index у enum — порядковый номер значения (0, 1, 2, 3)
    final current = status.index;

    final children = <Widget>[];
    for (var i = 0; i < _steps.length; i++) {
      final (stepStatus, icon, label) = _steps[i]; // деструктуризация record
      final done = current >= stepStatus.index;
      final color = done ? theme.colorScheme.primary : theme.colorScheme.outlineVariant;

      if (i > 0) {
        children.add(Expanded(
          child: Container(
            height: 3,
            margin: const EdgeInsets.only(bottom: 18),
            color: color,
          ),
        ));
      }
      children.add(Column(
        children: [
          CircleAvatar(
            radius: 20,
            backgroundColor: color,
            child: Icon(icon, color: Colors.white, size: 20),
          ),
          const SizedBox(height: 4),
          Text(label, style: theme.textTheme.labelSmall),
        ],
      ));
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(children: children),
    );
  }
}
