import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../models/cart.dart';
import '../../models/category.dart';
import '../../models/order.dart';
import '../../models/product.dart';
import '../../models/promo.dart';

/// Ошибка, которую вернул сервер (код ответа не 2xx).
class ApiException implements Exception {
  ApiException(this.statusCode, this.message);

  final int statusCode;
  final String message;

  @override
  String toString() => message;
}

/// Сервер недоступен: нет интернета, таймаут и т.п.
class NetworkException implements Exception {
  NetworkException(this.message);

  final String message;

  @override
  String toString() => 'Нет соединения с сервером ($message)';
}

/// Ответ сервера на создание заказа.
/// Это record (Dart 3) — лёгкая «структура» с именованными полями без отдельного класса.
typedef CreatedOrder = ({
  String id,
  String number,
  OrderStatus status,
  DateTime createdAt,
  int subtotal,
  int discount,
  int total,
});

/// Клиент REST API кофейни: HTTP-запросы + разбор JSON.
///
/// ВАЖНО: класс зависит от АБСТРАКЦИИ `http.Client`, а не от конкретной реализации.
/// Поэтому сюда можно передать:
///  * обычный `http.Client()` — запросы уйдут в интернет;
///  * `FakeCoffeeServer` — запросы обработает «сервер» внутри приложения;
///  * `StubHttpClient` из тестов — вернёт заранее заготовленный ответ.
/// Сам CoffeeApi об этом ничего не знает — так мы «работаем с сетью без сети».
class CoffeeApi {
  CoffeeApi({required http.Client client, required String baseUrl})
      : _client = client,
        _baseUrl = baseUrl;

  final http.Client _client;
  final String _baseUrl;

  static const _timeout = Duration(seconds: 10);
  static const _headers = {
    'Accept': 'application/json',
    'Content-Type': 'application/json; charset=utf-8',
  };

  /// GET /categories → категории меню.
  Future<List<MenuCategory>> fetchCategories() async {
    final json = await _get('/categories') as List<dynamic>;
    return json
        .map((e) => MenuCategory.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// GET /menu?category=..&q=.. → краткие карточки товаров.
  /// Оба параметра необязательные (nullable): не передали — не фильтруем.
  Future<List<Product>> fetchMenu({String? categoryId, String? query}) async {
    final params = <String, String>{
      // «collection if»: пара попадёт в Map, только если условие истинно
      if (categoryId != null) 'category': categoryId,
      if (query != null && query.trim().isNotEmpty) 'q': query.trim(),
    };
    final json = await _get('/menu', params) as List<dynamic>;
    return json.map((e) => Product.fromJson(e as Map<String, dynamic>)).toList();
  }

  /// GET /menu/{id} → полный товар (размеры, добавки, состав).
  Future<Product> fetchProduct(int id) async {
    final json = await _get('/menu/$id') as Map<String, dynamic>;
    return Product.fromJson(json);
  }

  /// GET /promos → баннеры акций.
  Future<List<PromoBanner>> fetchPromos() async {
    final json = await _get('/promos') as List<dynamic>;
    return json
        .map((e) => PromoBanner.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  /// POST /promo-codes/validate {"code": "..."} → описание промокода или 404.
  Future<PromoCode> validatePromoCode(String code) async {
    final json = await _post('/promo-codes/validate', {'code': code});
    return PromoCode.fromJson(json as Map<String, dynamic>);
  }

  /// POST /orders — отправка заказа. Тело запроса — JSON:
  /// {"items":[{"productId":1,"size":"M","addons":["vanilla"],"quantity":2}],
  ///  "promoCode":"COFFEE10","comment":"...","pickupInMinutes":15}
  ///
  /// Цены мы НЕ отправляем: сервер считает сумму сам по своему меню
  /// (клиенту доверять нельзя — цену в запросе можно подделать).
  Future<CreatedOrder> createOrder({
    required List<CartItem> items,
    required int pickupInMinutes,
    String? promoCode,
    String? comment,
  }) async {
    final body = {
      'items': [
        for (final item in items) // «collection for»
          {
            'productId': item.productId,
            'size': item.sizeCode,
            'addons': item.addons.map((a) => a.id).toList(),
            'quantity': item.quantity,
          },
      ],
      'pickupInMinutes': pickupInMinutes,
      'promoCode': promoCode,
      'comment': comment,
    };
    final json = await _post('/orders', body) as Map<String, dynamic>;
    return (
      id: json['id'] as String,
      number: json['number'] as String,
      status: OrderStatus.fromString(json['status'] as String?),
      createdAt: DateTime.parse(json['createdAt'] as String),
      subtotal: json['subtotal'] as int,
      discount: json['discount'] as int,
      total: json['total'] as int,
    );
  }

  /// GET /orders/{id} → текущий статус заказа.
  Future<OrderStatus> fetchOrderStatus(String orderId) async {
    final json = await _get('/orders/$orderId') as Map<String, dynamic>;
    return OrderStatus.fromString(json['status'] as String?);
  }

  // ---------------------------------------------------------------------------
  // Вспомогательные методы
  // ---------------------------------------------------------------------------

  Uri _uri(String path, [Map<String, String>? query]) {
    final uri = Uri.parse('$_baseUrl$path');
    // Пустые параметры не добавляем, чтобы не получить «/menu?» в адресе.
    return (query == null || query.isEmpty)
        ? uri
        : uri.replace(queryParameters: query);
  }

  Future<dynamic> _get(String path, [Map<String, String>? query]) async {
    final response =
        await _send(() => _client.get(_uri(path, query), headers: _headers));
    return _decode(response);
  }

  Future<dynamic> _post(String path, Map<String, dynamic> body) async {
    final response = await _send(() => _client.post(
          _uri(path),
          headers: _headers,
          body: jsonEncode(body), // Map → JSON-строка
        ));
    return _decode(response);
  }

  /// Выполняет запрос и превращает «сетевые» ошибки в понятный NetworkException.
  Future<http.Response> _send(Future<http.Response> Function() request) async {
    try {
      return await request().timeout(_timeout);
    } on TimeoutException {
      throw NetworkException('сервер не ответил за ${_timeout.inSeconds} с');
    } on http.ClientException catch (e) {
      throw NetworkException(e.message);
    }
  }

  /// Проверяет код ответа и разбирает JSON-тело.
  dynamic _decode(http.Response response) {
    // Явно декодируем байты как UTF-8 — иначе кириллица «поломается»,
    // если сервер не указал charset в заголовке Content-Type.
    final text = utf8.decode(response.bodyBytes);
    final json = text.isEmpty ? null : jsonDecode(text); // JSON-строка → Map/List

    if (response.statusCode < 200 || response.statusCode >= 300) {
      // При ошибке сервер присылает {"error": "..."}; если нет — общий текст.
      final message = json is Map<String, dynamic>
          ? json['error'] as String? ?? 'Неизвестная ошибка'
          : 'Неизвестная ошибка';
      throw ApiException(response.statusCode, message);
    }
    return json;
  }
}
