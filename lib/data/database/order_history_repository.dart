import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import '../../models/cart.dart';
import '../../models/order.dart';
import '../../models/product.dart';

/// Хранилище истории заказов — АБСТРАКЦИЯ.
///
/// Фасад знает только этот интерфейс. В приложении используется реализация
/// на SQLite, а в тестах — InMemory-Fake (список в памяти), потому что
/// настоящая SQLite в обычных unit-тестах недоступна.
abstract class OrderHistoryRepository {
  Future<List<Order>> getAll();
  Future<void> save(Order order);
  Future<void> updateStatus(String orderId, OrderStatus status);
  Future<void> delete(String orderId);
}

/// Реализация хранилища на SQLite (пакет sqflite).
class SqliteOrderHistoryRepository implements OrderHistoryRepository {
  SqliteOrderHistoryRepository(this._db);

  final Database _db;

  /// Все заказы, новые сверху, вместе с их позициями.
  @override
  Future<List<Order>> getAll() async {
    // SELECT * FROM orders ORDER BY created_at DESC
    final orderRows = await _db.query('orders', orderBy: 'created_at DESC');
    // Одним запросом забираем все позиции, а не по запросу на каждый заказ.
    final itemRows = await _db.query('order_items', orderBy: 'id');

    // Группируем позиции по order_id: { 'ord_1': [CartItem, ...], ... }
    final itemsByOrder = <String, List<CartItem>>{};
    for (final row in itemRows) {
      final orderId = row['order_id'] as String;
      // putIfAbsent: если ключа нет — создаём пустой список
      itemsByOrder.putIfAbsent(orderId, () => []).add(_itemFromRow(row));
    }

    return orderRows.map((row) {
      final id = row['id'] as String;
      return Order(
        id: id,
        number: row['number'] as String,
        createdAt: DateTime.fromMillisecondsSinceEpoch(row['created_at'] as int),
        status: OrderStatus.fromString(row['status'] as String?),
        subtotal: row['subtotal'] as int,
        discount: row['discount'] as int,
        total: row['total'] as int,
        pickupInMinutes: row['pickup_minutes'] as int,
        promoCode: row['promo_code'] as String?, // столбец может быть NULL
        comment: row['comment'] as String?,
        items: itemsByOrder[id] ?? const [],
      );
    }).toList();
  }

  /// Сохраняет заказ и его позиции В ОДНОЙ ТРАНЗАКЦИИ:
  /// либо записалось всё, либо (при ошибке) ничего.
  @override
  Future<void> save(Order order) async {
    await _db.transaction((txn) async {
      await txn.insert(
        'orders',
        {
          'id': order.id,
          'number': order.number,
          'created_at': order.createdAt.millisecondsSinceEpoch,
          'status': order.status.name,
          'subtotal': order.subtotal,
          'discount': order.discount,
          'total': order.total,
          'pickup_minutes': order.pickupInMinutes,
          'promo_code': order.promoCode,
          'comment': order.comment,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      for (final item in order.items) {
        await txn.insert('order_items', {
          'order_id': order.id,
          'product_id': item.productId,
          'title': item.title,
          'image': item.image,
          'size_code': item.sizeCode,
          'size_label': item.sizeLabel,
          'addons_json': jsonEncode(item.addons.map((a) => a.toJson()).toList()),
          'unit_price': item.unitPrice,
          'quantity': item.quantity,
        });
      }
    });
  }

  /// UPDATE orders SET status = ? WHERE id = ?
  /// Параметры передаются через `?` (whereArgs), а не склейкой строк —
  /// это защита от SQL-инъекций.
  @override
  Future<void> updateStatus(String orderId, OrderStatus status) => _db.update(
        'orders',
        {'status': status.name},
        where: 'id = ?',
        whereArgs: [orderId],
      );

  /// DELETE FROM orders WHERE id = ?  (позиции удалятся каскадно)
  @override
  Future<void> delete(String orderId) =>
      _db.delete('orders', where: 'id = ?', whereArgs: [orderId]);

  CartItem _itemFromRow(Map<String, Object?> row) {
    final addons = (jsonDecode(row['addons_json'] as String) as List<dynamic>)
        .map((e) => Addon.fromJson(e as Map<String, dynamic>))
        .toList();
    return CartItem(
      productId: row['product_id'] as int,
      title: row['title'] as String,
      image: row['image'] as String,
      sizeCode: row['size_code'] as String,
      sizeLabel: row['size_label'] as String,
      unitPrice: row['unit_price'] as int,
      quantity: row['quantity'] as int,
      addons: addons,
    );
  }
}
