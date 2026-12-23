import 'package:coffee_shop/data/network/coffee_api.dart';
import 'package:coffee_shop/data/network/fake_coffee_server.dart';
import 'package:coffee_shop/facade/coffee_shop_facade.dart';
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
    cartRepo = InMemoryCartRepository();
    historyRepo = InMemoryOrderHistoryRepository();
    facade = CoffeeShopFacade(
      api: CoffeeApi(
        client: FakeCoffeeServer(offlineMode: offline),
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
  });

  group('заказы (сеть + SQLite + файл)', () {
    test('оформление: заказ в истории, корзина очищена', () async {
      await facade.addToCart(product: cappuccino, size: sizeM, addons: [vanilla], quantity: 2);
      final revisionBefore = facade.ordersRevision.value;

      final order = await facade.placeOrder(pickupInMinutes: 15, comment: 'Погорячее');

      expect(order.total, 540); // сумму посчитал сервер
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
  });
}
