// Небольшие переиспользуемые Stateless-виджеты.
//
// StatelessWidget — виджет БЕЗ собственного изменяемого состояния:
// всё, что он показывает, приходит через конструктор. Если данные поменялись,
// родитель просто создаёт виджет заново с новыми параметрами.

import 'package:flutter/material.dart';

import '../models/order.dart';

/// Иконка категории по имени, которое прислал сервер.
IconData categoryIcon(String name) => switch (name) {
      'coffee' => Icons.coffee,
      'tea' => Icons.emoji_food_beverage,
      'cold' => Icons.local_drink,
      'dessert' => Icons.cake,
      'breakfast' => Icons.breakfast_dining,
      _ => Icons.restaurant_menu,
    };

/// Заголовок секции экрана.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Text(
        text,
        style: Theme.of(context)
            .textTheme
            .titleMedium
            ?.copyWith(fontWeight: FontWeight.bold), // `?.` — textTheme может вернуть null
      ),
    );
  }
}

/// Пустое состояние / ошибка: большая иконка, текст и (необязательно) кнопка.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    // Локальные переменные — чтобы Dart «продвинул» тип до non-null после проверки.
    final message = this.message;
    final actionLabel = this.actionLabel;

    return Center(
      // SingleChildScrollView — чтобы на маленьком экране текст не «вылез» за край.
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 72, color: theme.colorScheme.outline),
            const SizedBox(height: 16),
            Text(title, style: theme.textTheme.titleLarge, textAlign: TextAlign.center),
            if (message != null) ...[
              const SizedBox(height: 8),
              Text(message, style: theme.textTheme.bodyMedium, textAlign: TextAlign.center),
            ],
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 20),
              FilledButton.tonal(onPressed: onAction, child: Text(actionLabel)),
            ],
          ],
        ),
      ),
    );
  }
}

/// Счётчик количества: [ − ]  2  [ + ].
class QuantityStepper extends StatelessWidget {
  const QuantityStepper({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 1,
    this.max = 20,
  });

  final int value;
  final int min;
  final int max;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          // onPressed: null делает кнопку неактивной
          onPressed: value > min ? () => onChanged(value - 1) : null,
          icon: const Icon(Icons.remove_circle_outline),
        ),
        SizedBox(
          width: 28,
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        IconButton(
          onPressed: value < max ? () => onChanged(value + 1) : null,
          icon: const Icon(Icons.add_circle_outline),
        ),
      ],
    );
  }
}

/// Цветная метка статуса заказа.
class StatusChip extends StatelessWidget {
  const StatusChip(this.status, {super.key});

  final OrderStatus status;

  @override
  Widget build(BuildContext context) {
    final (Color background, IconData icon) = switch (status) {
      OrderStatus.accepted => (const Color(0xFF1E88E5), Icons.schedule),
      OrderStatus.preparing => (const Color(0xFFFB8C00), Icons.local_cafe),
      OrderStatus.ready => (const Color(0xFF43A047), Icons.check_circle),
      OrderStatus.completed => (const Color(0xFF757575), Icons.done_all),
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: Colors.white),
          const SizedBox(width: 4),
          Text(
            status.title,
            style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
          ),
        ],
      ),
    );
  }
}

/// Строка «название ........ сумма» для итогов.
class PriceRow extends StatelessWidget {
  const PriceRow({super.key, required this.label, required this.value, this.bold = false});

  final String label;
  final String value;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    final style = bold
        ? Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)
        : Theme.of(context).textTheme.bodyMedium;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          // Expanded растягивает подпись и «прижимает» сумму к правому краю.
          Expanded(child: Text(label, style: style)),
          Text(value, style: style),
        ],
      ),
    );
  }
}
