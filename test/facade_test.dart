import 'package:coffee_shop/data/network/coffee_api.dart';
import 'package:coffee_shop/data/network/fake_coffee_server.dart';
import 'package:coffee_shop/facade/coffee_shop_facade.dart';
import 'package:coffee_shop/models/order.dart';
import 'package:coffee_shop/models/product.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

import 'doubles/in_memory_repositories.dart';

/// Тесты ФАСАДА. Все зависимости заменены двойниками:
///  * сеть        → FakeCoffeeServer (Fake);
///  * файл        → InMemoryCartRepository (Fake);
///  * SQLite      → InMemoryOrderHistoryRepository (Fake).
/// Так мы проверяем сценарии целиком: быстро, без сети, диска и телефона.
void main() {
  late ValueNotifier<bool> offline;
  late DateTime now;
  late InMemoryCartRepository cartRepo;
  late InMemoryOrderHistoryRepository historyRepo;
  late CoffeeShopFacade facade;

  // Готовые данные товара (как будто пришли из GET /menu/2)
  const sizeM = ProductSize(code: 'M', label: '350 мл', price: 230);
  const sizeL = ProductSize(code: 'L', label: '450 мл', price: 270);
  const vanilla = Addon(id: 'vanilla', title: 'Сироп ваниль', price: 40);
  const cappuccino = Product(
    id: 2,
    title: 'Капучино',
    categoryId: 'coffee',
    image: 'product_2.png',
    price: 190,
    sizes: [sizeM, sizeL],
    addons: [vanilla],
  );

  setUp(() async {
    offline = ValueNotifier<bool>(false);
    now = DateTime(2026, 12, 8, 9, 0);
    cartRepo = InMemoryCartRepository();
    historyRepo = InMemoryOrderHistoryRepository();
    facade = CoffeeShopFacade(
      api: CoffeeApi(
        client: FakeCoffeeServer(offlineMode: offline, clock: () => now),
        baseUrl: 'https://api.coffee.example',
      ),
      cartRepository: cartRepo,
      orderHistory: historyRepo,
    );
    await facade.init();
  });

  group('корзина (файл)', () {
    test('одинаковые позиции объединяются, разные — нет', () async {
      await facade.addToCart(product: cappuccino, size: sizeM);
      await facade.addToCart(product: cappuccino, size: sizeM, quantity: 2);
      await facade.addToCart(product: cappuccino, size: sizeL, addons: [vanilla]);

      final cart = facade.cart.value;
      expect(cart.items, hasLength(2));
      expect(cart.items.first.quantity, 3);
      expect(cart.items.last.unitPrice, 270 + 40);
      // Корзина записана в хранилище (в приложении — в файл cart.json)
      expect(cartRepo.saved.itemCount, 4);
    });

    test('уменьшение количества до нуля удаляет позицию', () async {
      await facade.addToCart(product: cappuccino, size: sizeM);
      final id = facade.cart.value.items.single.id;

      await facade.changeQuantity(id, -1);

      expect(facade.cart.value.isEmpty, isTrue);
    });

    test('промокод проверяется на сервере и сохраняется в корзине', () async {
      await facade.addToCart(product: cappuccino, size: sizeM, quantity: 2);

      await facade.applyPromoCode('COFFEE10');

      expect(cartRepo.saved.promo?.code, 'COFFEE10');
      expect(facade.cart.value.discount, 46); // 10% от 460
    });

    test('корзина восстанавливается из хранилища при запуске', () async {
      await facade.addToCart(product: cappuccino, size: sizeM);

      // «Перезапуск приложения»: новый фасад с тем же хранилищем
      final restarted = CoffeeShopFacade(
        api: CoffeeApi(client: FakeCoffeeServer(), baseUrl: 'https://x'),
        cartRepository: cartRepo,
        orderHistory: historyRepo,
      );
      await restarted.init();

      expect(restarted.cart.value.itemCount, 1);
    });
  });

  group('заказы (сеть + SQLite + файл)', () {
    test('оформление: заказ в истории, корзина очищена', () async {
      await facade.addToCart(product: cappuccino, size: sizeM, addons: [vanilla], quantity: 2);
      await facade.applyPromoCode('COFFEE10');
      final revisionBefore = facade.ordersRevision.value;

      final order = await facade.placeOrder(pickupInMinutes: 15, comment: 'Погорячее');

      expect(order.total, 486); // сумму посчитал сервер
      expect(order.promoCode, 'COFFEE10');
      expect(historyRepo.orders.single.id, order.id); // сохранён «в SQLite»
      expect(facade.cart.value.isEmpty, isTrue); // корзина очищена
      expect(cartRepo.saved.isEmpty, isTrue); // и в «файле» тоже
      expect(facade.ordersRevision.value, greaterThan(revisionBefore));
    });

    test('нет сети: заказ не оформлен, корзина не потеряна', () async {
      await facade.addToCart(product: cappuccino, size: sizeM);
      offline.value = true;

      await expectLater(
        facade.placeOrder(pickupInMinutes: 5),
        throwsA(isA<NetworkException>()),
      );

      expect(facade.cart.value.itemCount, 1);
      expect(historyRepo.orders, isEmpty);
    });

    test('история доступна без сети', () async {
      await facade.addToCart(product: cappuccino, size: sizeM);
      await facade.placeOrder(pickupInMinutes: 5);
      offline.value = true;

      expect(await facade.getOrderHistory(), hasLength(1));
    });

    test('обновление статуса записывается в историю', () async {
      await facade.addToCart(product: cappuccino, size: sizeM);
      final order = await facade.placeOrder(pickupInMinutes: 5);

      now = now.add(const Duration(minutes: 1));
      final updated = await facade.refreshOrderStatus(order);

      expect(updated.status, OrderStatus.ready);
      expect(historyRepo.orders.single.status, OrderStatus.ready);
    });

    test('сервер не знает заказ (404) → заказ считается выданным', () async {
      await facade.addToCart(product: cappuccino, size: sizeM);
      final order = await facade.placeOrder(pickupInMinutes: 5);

      // Новый Fake-сервер «не помнит» заказ — как после перезапуска приложения
      final other = CoffeeShopFacade(
        api: CoffeeApi(client: FakeCoffeeServer(), baseUrl: 'https://x'),
        cartRepository: cartRepo,
        orderHistory: historyRepo,
      );
      final updated = await other.refreshOrderStatus(order);

      expect(updated.status, OrderStatus.completed);
    });

    test('повтор заказа кладёт позиции обратно в корзину', () async {
      await facade.addToCart(product: cappuccino, size: sizeL, quantity: 3);
      final order = await facade.placeOrder(pickupInMinutes: 5);

      await facade.repeatOrder(order);

      expect(facade.cart.value.itemCount, 3);
      expect(facade.cart.value.items.single.sizeCode, 'L');
    });
  });
}
