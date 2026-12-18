import 'dart:convert';

import 'package:coffee_shop/data/network/coffee_api.dart';
import 'package:coffee_shop/models/cart.dart';
import 'package:coffee_shop/models/order.dart';
import 'package:coffee_shop/models/product.dart';
import 'package:flutter_test/flutter_test.dart';

import 'doubles/stub_http_client.dart';

/// Тесты HTTP/JSON-клиента со STUB-ами.
/// Проверяем, что CoffeeApi правильно формирует запросы и разбирает ответы,
/// не поднимая никакого сервера и без интернета.
void main() {
  const baseUrl = 'https://api.test';

  test('fetchMenu передаёт параметры в URL и разбирает JSON', () async {
    final stub = StubHttpClient({
      'GET /menu': (
        200,
        '[{"id": 2, "title": "Капучино", "category": "coffee", '
            '"image": "product_2.png", "price": 190, "tag": "Хит"}]'
      ),
    });
    final api = CoffeeApi(client: stub, baseUrl: baseUrl);

    final menu = await api.fetchMenu(categoryId: 'coffee', query: '  капу ');

    expect(menu.single.title, 'Капучино'); // кириллица декодирована верно
    expect(menu.single.tag, 'Хит');
    final url = stub.requests.single.url;
    expect(url.queryParameters['category'], 'coffee');
    expect(url.queryParameters['q'], 'капу'); // пробелы обрезаны
  });

  test('без фильтров параметры в URL не добавляются', () async {
    final stub = StubHttpClient({'GET /menu': (200, '[]')});
    await CoffeeApi(client: stub, baseUrl: baseUrl).fetchMenu();
    expect(stub.requests.single.url.hasQuery, isFalse);
  });

  test('ошибка сервера 404 превращается в ApiException с текстом', () async {
    final stub = StubHttpClient({
      'GET /menu/999': (404, '{"error": "Товар 999 не найден"}'),
    });
    final api = CoffeeApi(client: stub, baseUrl: baseUrl);

    expect(
      () => api.fetchProduct(999),
      throwsA(isA<ApiException>()
          .having((e) => e.statusCode, 'statusCode', 404)
          .having((e) => e.message, 'message', 'Товар 999 не найден')),
    );
  });

  test('createOrder отправляет корректное JSON-тело', () async {
    final stub = StubHttpClient({
      'POST /orders': (
        201,
        '{"id": "ord_1", "number": "A-101", "status": "accepted", '
            '"createdAt": "2026-12-08T10:00:00.000", '
            '"subtotal": 540, "discount": 54, "total": 486}'
      ),
    });
    final api = CoffeeApi(client: stub, baseUrl: baseUrl);

    final created = await api.createOrder(
      items: const [
        CartItem(
          productId: 2,
          title: 'Капучино',
          image: 'product_2.png',
          sizeCode: 'M',
          sizeLabel: '350 мл',
          unitPrice: 270,
          quantity: 2,
          addons: [Addon(id: 'vanilla', title: 'Ваниль', price: 40)],
        ),
      ],
      pickupInMinutes: 15,
      promoCode: 'COFFEE10',
    );

    // Ответ разобран
    expect(created.number, 'A-101');
    expect(created.status, OrderStatus.accepted);
    expect(created.total, 486);

    // Запрос сформирован правильно
    final request = stub.requests.single;
    expect(request.method, 'POST');
    final body = jsonDecode(request.body) as Map<String, dynamic>;
    expect(body['promoCode'], 'COFFEE10');
    expect(body['items'][0], {
      'productId': 2,
      'size': 'M',
      'addons': ['vanilla'],
      'quantity': 2,
    });
    // Цены клиент не отправляет — их считает сервер
    expect((body['items'][0] as Map).containsKey('unitPrice'), isFalse);
  });

  test('нет сети → NetworkException', () {
    final api = CoffeeApi(client: OfflineHttpClient(), baseUrl: baseUrl);
    expect(api.fetchCategories(), throwsA(isA<NetworkException>()));
  });
}
