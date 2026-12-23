import 'cart.dart';

/// Статус заказа. Enum с полем [title] для показа пользователю.
enum OrderStatus {
  accepted('Принят'),
  preparing('Готовится'),
  ready('Готов к выдаче'),
  completed('Выдан');

  const OrderStatus(this.title);

  final String title;

  /// Разбор строки с сервера/из БД. Неизвестное значение → accepted
  /// (не падаем, если сервер пришлёт новый статус, о котором приложение не знает).
  static OrderStatus fromString(String? value) => switch (value) {
        'preparing' => OrderStatus.preparing,
        'ready' => OrderStatus.ready,
        'completed' => OrderStatus.completed,
        _ => OrderStatus.accepted,
      };
}

/// Оформленный заказ. Хранится в SQLite (таблицы orders + order_items).
class Order {
  const Order({
    required this.id,
    required this.number,
    required this.createdAt,
    required this.status,
    required this.total,
    required this.pickupInMinutes,
    required this.items,
    this.comment,
  });

  /// Идентификатор заказа на сервере ("ord_1733...").
  final String id;

  /// Короткий номер для выдачи ("A-142").
  final String number;
  final DateTime createdAt;
  final OrderStatus status;
  final int total;

  /// Через сколько минут гость заберёт заказ.
  final int pickupInMinutes;
  final List<CartItem> items;

  /// Комментарий бариста (необязательный).
  final String? comment;

  /// Сколько штук всего в заказе.
  int get itemCount => items.fold(0, (sum, i) => sum + i.quantity);

  /// Заказ ещё «в работе» — есть смысл спрашивать у сервера статус.
  bool get isActive => status != OrderStatus.completed;

  Order copyWith({OrderStatus? status}) => Order(
        id: id,
        number: number,
        createdAt: createdAt,
        status: status ?? this.status,
        total: total,
        pickupInMinutes: pickupInMinutes,
        items: items,
        comment: comment,
      );
}
