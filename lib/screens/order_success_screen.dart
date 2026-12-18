import 'package:flutter/material.dart';

import '../models/order.dart';
import '../utils/format.dart';

/// Экран «Заказ принят» (StatelessWidget — только показывает переданный заказ).
class OrderSuccessScreen extends StatelessWidget {
  const OrderSuccessScreen({super.key, required this.order, this.onShowOrders});

  final Order order;

  /// Необязательный колбэк: переключиться на вкладку «Заказы».
  final VoidCallback? onShowOrders;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 120,
                  height: 120,
                  decoration: const BoxDecoration(
                    color: Color(0xFF43A047),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.check, color: Colors.white, size: 72),
                ),
                const SizedBox(height: 24),
                Text('Заказ принят!', style: theme.textTheme.headlineMedium),
                const SizedBox(height: 8),
                Text(
                  order.number,
                  style: theme.textTheme.displaySmall?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Назовите этот номер бариста.\n'
                  'Заказ будет готов примерно через ${order.pickupInMinutes} мин.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                Text('К оплате: ${rub(order.total)}', style: theme.textTheme.titleMedium),
                const SizedBox(height: 32),
                FilledButton.icon(
                  onPressed: () {
                    Navigator.pop(context); // назад
                    onShowOrders?.call(); // `?.call()` — вызвать, только если колбэк передан
                  },
                  icon: const Icon(Icons.receipt_long),
                  label: const Text('Следить за заказом'),
                ),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('Вернуться'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
