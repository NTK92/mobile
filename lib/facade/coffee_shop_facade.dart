import 'package:flutter/foundation.dart';

import '../data/database/order_history_repository.dart';
import '../data/files/cart_repository.dart';
import '../data/network/coffee_api.dart';
import '../models/cart.dart';
import '../models/category.dart';
import '../models/order.dart';
import '../models/product.dart';
import '../models/promo.dart';

/// ФАСАД приложения — единая простая «точка входа» для всех экранов.
///
/// Паттерн «Фасад» (Facade): предоставляет простой интерфейс к сложной
/// подсистеме. За фасадом скрыты три разных механизма:
///
///   ┌────────────── UI (экраны) ──────────────┐
///   │  знают ТОЛЬКО о CoffeeShopFacade        │
///   └──────────────────┬──────────────────────┘
///                      │
///             CoffeeShopFacade
///          ┌───────────┼────────────────┐
///          ▼           ▼                ▼
///      CoffeeApi   CartRepository   OrderHistoryRepository
///     (HTTP/JSON)   (JSON-файл)        (SQLite)
///
/// Экран не знает, что меню приходит по HTTP, корзина лежит в файле,
/// а заказы — в базе данных. Он просто вызывает `facade.placeOrder(...)`.
///
/// Плюсы:
///  * экраны простые и не зависят от деталей хранения/сети;
///  * сложные сценарии из нескольких шагов собраны в одном месте
///    (например, placeOrder: файл → сеть → SQLite → файл);
///  * можно заменить реализацию (Fake-сервер на настоящий, файл на БД),
///    не трогая ни один экран;
///  * легко тестировать: в конструктор передаются заглушки (Stub/Fake).
///
/// Это перекликается с главой «Границы» книги «Чистый код» (Р. Мартин):
/// сторонний код (http, sqflite, dart:io) «обёрнут» и не расползается по приложению.
class CoffeeShopFacade {
  CoffeeShopFacade({
    required CoffeeApi api,
    required CartRepository cartRepository,
    required OrderHistoryRepository orderHistory,
  })  : _api = api,
        _cartRepository = cartRepository,
        _orderHistory = orderHistory;

  final CoffeeApi _api;
  final CartRepository _cartRepository;
  final OrderHistoryRepository _orderHistory;

  /// Текущая корзина. ValueNotifier уведомляет подписчиков (экран корзины,
  /// значок на вкладке) при каждом изменении — им не нужно ничего перезагружать.
  final ValueNotifier<Cart> cart = ValueNotifier<Cart>(const Cart());

  /// «Версия» истории заказов: увеличивается при каждом изменении в SQLite.
  /// Экран заказов подписан на неё и перечитывает список.
  final ValueNotifier<int> ordersRevision = ValueNotifier<int>(0);

  /// Начальная загрузка: читаем корзину из файла.
  Future<void> init() async {
    cart.value = await _cartRepository.load();
  }

  // ===========================================================================
  // МЕНЮ — сеть (HTTP/JSON)
  // ===========================================================================

  Future<List<MenuCategory>> getCategories() => _api.fetchCategories();

  Future<List<Product>> getMenu({String? categoryId, String? query}) =>
      _api.fetchMenu(categoryId: categoryId, query: query);

  Future<Product> getProduct(int id) => _api.fetchProduct(id);

  Future<List<PromoBanner>> getPromos() => _api.fetchPromos();

  // ===========================================================================
  // КОРЗИНА — JSON-файл
  // ===========================================================================

  /// Добавляет товар. Если точно такая же позиция (товар + размер + добавки)
  /// уже есть — увеличивает количество, а не создаёт дубликат.
  Future<void> addToCart({
    required Product product,
    required ProductSize size,
    List<Addon> addons = const [],
    int quantity = 1,
  }) async {
    final newItem = CartItem(
      productId: product.id,
      title: product.title,
      image: product.image,
      sizeCode: size.code,
      sizeLabel: size.label,
      unitPrice: size.price + addons.fold(0, (sum, a) => sum + a.price),
      quantity: quantity,
      addons: addons,
    );

    final items = [...cart.value.items]; // копия списка (spread)
    final index = items.indexWhere((i) => i.id == newItem.id);
    if (index >= 0) {
      items[index] = items[index].copyWith(quantity: items[index].quantity + quantity);
    } else {
      items.add(newItem);
    }
    await _updateCart(cart.value.withItems(items));
  }

  /// Меняет количество на [delta] (+1 / −1). Дошло до нуля — позиция удаляется.
  Future<void> changeQuantity(String itemId, int delta) async {
    final items = <CartItem>[];
    for (final item in cart.value.items) {
      if (item.id != itemId) {
        items.add(item);
        continue;
      }
      final quantity = item.quantity + delta;
      if (quantity > 0) items.add(item.copyWith(quantity: quantity));
    }
    await _updateCart(cart.value.withItems(items));
  }

  Future<void> removeFromCart(String itemId) => _updateCart(
        cart.value.withItems(cart.value.items.where((i) => i.id != itemId).toList()),
      );

  Future<void> clearCart() => _updateCart(const Cart());

  /// Проверяет промокод на СЕРВЕРЕ и сохраняет его в ФАЙЛ корзины.
  /// Пример сценария, где фасад объединяет две подсистемы.
  Future<PromoCode> applyPromoCode(String code) async {
    final promo = await _api.validatePromoCode(code);
    await _updateCart(cart.value.withPromo(promo));
    return promo;
  }

  Future<void> removePromoCode() => _updateCart(cart.value.withPromo(null));

  /// Обновляет корзину: СНАЧАЛА в памяти (синхронно — UI сразу видит изменения),
  /// ПОТОМ записывает в файл.
  ///
  /// Важно: до первого `await` асинхронная функция выполняется синхронно.
  /// Поэтому, например, Dismissible (свайп-удаление) видит, что позиция пропала,
  /// ещё в том же кадре — иначе Flutter выдал бы ошибку.
  Future<void> _updateCart(Cart newCart) async {
    cart.value = newCart;
    await _cartRepository.save(newCart);
  }

  // ===========================================================================
  // ЗАКАЗЫ — сеть + SQLite (+ файл корзины)
  // ===========================================================================

  /// Оформление заказа — главный «многошаговый» сценарий фасада:
  ///  1. берём корзину (она загружена из файла);
  ///  2. отправляем заказ на сервер (POST /orders, JSON);
  ///  3. сохраняем заказ в историю (SQLite);
  ///  4. очищаем корзину (файл).
  /// Если сеть недоступна — исключение вылетит на шаге 2, и корзина НЕ потеряется.
  Future<Order> placeOrder({required int pickupInMinutes, String? comment}) async {
    final current = cart.value;
    if (current.isEmpty) {
      throw StateError('Корзина пуста');
    }

    final created = await _api.createOrder(
      items: current.items,
      pickupInMinutes: pickupInMinutes,
      promoCode: current.promo?.code,
      comment: comment,
    );

    // Суммы берём из ответа сервера: последнее слово по цене — за ним.
    final order = Order(
      id: created.id,
      number: created.number,
      createdAt: created.createdAt,
      status: created.status,
      subtotal: created.subtotal,
      discount: created.discount,
      total: created.total,
      pickupInMinutes: pickupInMinutes,
      promoCode: current.promo?.code,
      comment: comment,
      items: current.items,
    );

    await _orderHistory.save(order);
    ordersRevision.value++;
    await clearCart();
    return order;
  }

  /// История заказов из SQLite. Работает и без сети.
  Future<List<Order>> getOrderHistory() => _orderHistory.getAll();

  /// Спрашивает у сервера актуальный статус и сохраняет его в SQLite.
  Future<Order> refreshOrderStatus(Order order) async {
    OrderStatus status;
    try {
      status = await _api.fetchOrderStatus(order.id);
    } on ApiException catch (e) {
      // 404: сервер уже не знает этот заказ (Fake-сервер хранит заказы в памяти
      // и «забывает» их после перезапуска приложения) — считаем заказ выданным.
      if (e.statusCode != 404) rethrow;
      status = OrderStatus.completed;
    }

    if (status != order.status) {
      await _orderHistory.updateStatus(order.id, status);
      ordersRevision.value++;
    }
    return order.copyWith(status: status);
  }

  /// «Повторить заказ»: позиции из истории (SQLite) кладутся в корзину (файл).
  Future<void> repeatOrder(Order order) async {
    final items = [...cart.value.items];
    for (final item in order.items) {
      final index = items.indexWhere((i) => i.id == item.id);
      if (index >= 0) {
        items[index] = items[index].copyWith(quantity: items[index].quantity + item.quantity);
      } else {
        items.add(item);
      }
    }
    await _updateCart(cart.value.withItems(items));
  }

  Future<void> deleteOrder(String orderId) async {
    await _orderHistory.delete(orderId);
    ordersRevision.value++;
  }
}
