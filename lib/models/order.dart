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
    required this.subtotal,
    required this.discount,
    required this.total,
    required this.pickupInMinutes,
    required this.items,
    this.promoCode,
    this.comment,
  });

  /// Идентификатор заказа на сервере ("ord_1733...").
  final String id;

  /// Короткий номер для выдачи ("A-142").
  final String number;
  final DateTime createdAt;
  final OrderStatus status;
  final int subtotal;
  final int discount;
  final int total;

  /// Через сколько минут гость заберёт заказ.
  final int pickupInMinutes;
  final List<CartItem> items;

  // Необязательные поля
  final String? promoCode;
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
        subtotal: subtotal,
        discount: discount,
        total: total,
        pickupInMinutes: pickupInMinutes,
        items: items,
        promoCode: promoCode,
        comment: comment,
      );
}
