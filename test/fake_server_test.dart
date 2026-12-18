import 'package:coffee_shop/data/network/coffee_api.dart';
import 'package:coffee_shop/data/network/fake_coffee_server.dart';
import 'package:coffee_shop/models/cart.dart';
import 'package:coffee_shop/models/order.dart';
import 'package:coffee_shop/models/product.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

/// Тесты FAKE-сервера: проверяем его «серверную» логику через настоящий CoffeeApi.
void main() {
  late FakeCoffeeServer server;
  late CoffeeApi api;
  late DateTime now; // «управляемые часы» для проверки смены статуса

  setUp(() {
    now = DateTime(2026, 12, 8, 12, 0, 0);
    server = FakeCoffeeServer(clock: () => now);
    api = CoffeeApi(client: server, baseUrl: 'https://api.coffee.example');
  });

  CartItem cappuccinoM({List<Addon> addons = const [], int quantity = 1}) => CartItem(
        productId: 2,
        title: 'Капучино',
        image: 'product_2.png',
        sizeCode: 'M',
        sizeLabel: '350 мл',
        unitPrice: 0, // цену сервер посчитает сам — клиентская не важна
        quantity: quantity,
        addons: addons,
      );

  group('меню', () {
    test('категории и полное меню', () async {
      expect(await api.fetchCategories(), hasLength(5));
      expect(await api.fetchMenu(), hasLength(17));
    });

    test('фильтр по категории', () async {
      final desserts = await api.fetchMenu(categoryId: 'dessert');
      expect(desserts, isNotEmpty);
      expect(desserts.every((p) => p.categoryId == 'dessert'), isTrue);
    });

    test('поиск без учёта регистра', () async {
      final titles = (await api.fetchMenu(query: 'ЛАТТЕ')).map((p) => p.title);
      expect(titles, containsAll(['Латте', 'Айс-латте', 'Матча-латте']));
    });

    test('список — краткие карточки, детали — с размерами и добавками', () async {
      final summary = (await api.fetchMenu()).firstWhere((p) => p.id == 2);
      expect(summary.hasDetails, isFalse);
      expect(summary.price, 190); // минимальная цена из размеров

      final full = await api.fetchProduct(2);
      expect(full.sizes.map((s) => s.code), ['S', 'M', 'L']);
      expect(full.addons.map((a) => a.id), contains('vanilla'));
    });

    test('несуществующий товар → 404', () {
      expect(api.fetchProduct(12345), throwsA(isA<ApiException>()));
    });
  });

  group('промокоды', () {
    test('известный код', () async {
      final promo = await api.validatePromoCode('coffee10'); // регистр не важен
      expect(promo.code, 'COFFEE10');
      expect(promo.percent, 10);
    });

    test('неизвестный код → 404', () {
      expect(
        api.validatePromoCode('FREE'),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'code', 404)),
      );
    });
  });

  group('заказы', () {
    test('сервер сам считает сумму и скидку', () async {
      const vanilla = Addon(id: 'vanilla', title: 'Ваниль', price: 40);
      // Капучино M = 230 ₽ + ваниль 40 ₽ = 270 ₽ × 2 = 540 ₽, скидка 10% = 54 ₽
      final created = await api.createOrder(
        items: [cappuccinoM(addons: [vanilla], quantity: 2)],
        pickupInMinutes: 15,
        promoCode: 'COFFEE10',
      );
      expect(created.subtotal, 540);
      expect(created.discount, 54);
      expect(created.total, 486);
      expect(created.status, OrderStatus.accepted);
    });

    test('WELCOME не срабатывает на сумму меньше 500 ₽', () async {
      final created = await api.createOrder(
        items: [cappuccinoM()],
        pickupInMinutes: 5,
        promoCode: 'WELCOME',
      );
      expect(created.discount, 0);
    });

    test('недоступная добавка → 400', () {
      const honey = Addon(id: 'honey', title: 'Мёд', price: 30); // у капучино её нет
      expect(
        api.createOrder(items: [cappuccinoM(addons: [honey])], pickupInMinutes: 5),
        throwsA(isA<ApiException>().having((e) => e.statusCode, 'code', 400)),
      );
    });

    test('пустой заказ → 400', () {
      expect(api.createOrder(items: [], pickupInMinutes: 5), throwsA(isA<ApiException>()));
    });

    test('статус заказа меняется со временем (Fake хранит состояние)', () async {
      final created = await api.createOrder(items: [cappuccinoM()], pickupInMinutes: 5);

      expect(await api.fetchOrderStatus(created.id), OrderStatus.accepted);

      now = now.add(const Duration(seconds: 15)); // «перематываем» часы
      expect(await api.fetchOrderStatus(created.id), OrderStatus.preparing);

      now = now.add(const Duration(seconds: 30));
      expect(await api.fetchOrderStatus(created.id), OrderStatus.ready);
    });
  });

  test('режим «нет сети» → NetworkException', () async {
    final offline = ValueNotifier<bool>(true);
    final api = CoffeeApi(
      client: FakeCoffeeServer(offlineMode: offline),
      baseUrl: 'https://api.coffee.example',
    );

    await expectLater(api.fetchMenu(), throwsA(isA<NetworkException>()));

    offline.value = false; // «включили интернет»
    expect(await api.fetchMenu(), isNotEmpty);
  });
}
