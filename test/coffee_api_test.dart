import 'package:coffee_shop/data/network/coffee_api.dart';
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

    final menu = await api.fetchMenu(categoryId: 'coffee');

    expect(menu.single.title, 'Капучино'); // кириллица декодирована верно
    expect(menu.single.tag, 'Хит');
    final url = stub.requests.single.url;
    expect(url.queryParameters['category'], 'coffee');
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

  test('нет сети → NetworkException', () {
    final api = CoffeeApi(client: OfflineHttpClient(), baseUrl: baseUrl);
    expect(api.fetchCategories(), throwsA(isA<NetworkException>()));
  });
}
