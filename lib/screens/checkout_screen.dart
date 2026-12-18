import 'package:flutter/material.dart';

import '../facade/coffee_shop_facade.dart';
import '../models/cart.dart';
import '../utils/format.dart';
import '../widgets/common.dart';

/// Оформление заказа: время самовывоза, комментарий, подтверждение.
///
/// Получает корзину через конструктор («вперёд»), а созданный заказ
/// возвращает через `Navigator.pop(context, order)` («назад»).
class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key, required this.facade, required this.cart});

  final CoffeeShopFacade facade;
  final Cart cart;

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  static const _pickupOptions = [5, 15, 30];

  int _pickupInMinutes = 15;
  final _commentController = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _confirm() async {
    setState(() => _sending = true);
    final comment = _commentController.text.trim();

    try {
      // Один вызов фасада = сеть (POST /orders) + SQLite (история) + файл (очистка корзины).
      final order = await widget.facade.placeOrder(
        pickupInMinutes: _pickupInMinutes,
        comment: comment.isEmpty ? null : comment, // пустую строку не храним
      );
      if (!mounted) return;
      Navigator.pop(context, order); // возвращаем заказ предыдущему экрану
    } on Exception catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Заказ не оформлен: $e'),
        backgroundColor: Theme.of(context).colorScheme.error,
      ));
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = widget.cart;
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Оформление заказа')),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 24),
        children: [
          const SectionTitle('Ваш заказ'),
          for (final item in cart.items)
            ListTile(
              dense: true,
              title: Text('${item.title} × ${item.quantity}'),
              subtitle: Text(item.optionsLabel),
              trailing: Text(rub(item.total)),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                const Divider(),
                PriceRow(label: 'Сумма', value: rub(cart.subtotal)),
                if (cart.discount > 0)
                  PriceRow(label: 'Скидка (${cart.promo?.code})', value: rub(-cart.discount)),
                PriceRow(label: 'К оплате', value: rub(cart.total), bold: true),
              ],
            ),
          ),
          const SectionTitle('Когда заберёте?'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 8,
              children: [
                for (final minutes in _pickupOptions)
                  ChoiceChip(
                    avatar: const Icon(Icons.timer_outlined, size: 18),
                    label: Text('через $minutes мин'),
                    selected: _pickupInMinutes == minutes,
                    onSelected: (_) => setState(() => _pickupInMinutes = minutes),
                  ),
              ],
            ),
          ),
          const SectionTitle('Комментарий бариста'),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: TextField(
              controller: _commentController,
              maxLines: 3,
              maxLength: 200,
              decoration: const InputDecoration(
                hintText: 'Например: без сахара, погорячее',
                border: OutlineInputBorder(),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Icon(Icons.storefront, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text('Самовывоз: ул. Кофейная, 1. Оплата при получении.'),
                ),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: FilledButton(
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            onPressed: _sending ? null : _confirm,
            child: _sending
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  )
                : Text('Подтвердить · ${rub(cart.total)}'),
          ),
        ),
      ),
    );
  }
}
