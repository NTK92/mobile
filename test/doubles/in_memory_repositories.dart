import 'package:coffee_shop/data/database/order_history_repository.dart';
import 'package:coffee_shop/data/files/cart_repository.dart';
import 'package:coffee_shop/models/cart.dart';
import 'package:coffee_shop/models/order.dart';

/// FAKE-хранилище корзины: вместо файла — поле в памяти.
/// Работает «по-настоящему» (что сохранили, то и прочитаем), но без диска.
class InMemoryCartRepository implements CartRepository {
  InMemoryCartRepository([this.saved = const Cart()]);

  Cart saved;
  int saveCount = 0;

  @override
  Future<Cart> load() async => saved;

  @override
  Future<void> save(Cart cart) async {
    saved = cart;
    saveCount++;
  }
}

/// FAKE-хранилище истории заказов: вместо SQLite — список в памяти.
/// (Настоящий sqflite в обычных unit-тестах не запускается — нужен телефон/эмулятор.)
class InMemoryOrderHistoryRepository implements OrderHistoryRepository {
  final List<Order> orders = [];

  @override
  Future<List<Order>> getAll() async =>
      [...orders]..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  @override
  Future<void> save(Order order) async {
    orders
      ..removeWhere((o) => o.id == order.id)
      ..add(order);
  }

  @override
  Future<void> updateStatus(String orderId, OrderStatus status) async {
    final i = orders.indexWhere((o) => o.id == orderId);
    if (i >= 0) orders[i] = orders[i].copyWith(status: status);
  }

  @override
  Future<void> delete(String orderId) async =>
      orders.removeWhere((o) => o.id == orderId);
}
