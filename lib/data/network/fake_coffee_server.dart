import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'fake_data.dart';

/// FAKE (подделка) HTTP-сервера кофейни.
///
/// Fake — это РАБОЧАЯ, но упрощённая реализация зависимости.
/// В отличие от Stub (который просто отдаёт заранее заготовленный ответ),
/// у Fake есть настоящая логика и состояние:
///  * разбирает URL и метод запроса (маршрутизация);
///  * фильтрует меню по категории и поисковой строке;
///  * проверяет промокоды и состав заказа, сам считает сумму и скидку;
///  * ЗАПОМИНАЕТ созданные заказы (в памяти) и со временем меняет их статус;
///  * отвечает кодами 200/201/400/404, как настоящий backend.
///
/// Класс наследуется от `http.BaseClient`, поэтому для остального кода он
/// выглядит как обычный HTTP-клиент. CoffeeApi отправляет в него настоящие
/// http-запросы (метод, URL, заголовки, JSON-тело) и получает настоящие
/// http-ответы. Интернет при этом не нужен.
class FakeCoffeeServer extends http.BaseClient {
  FakeCoffeeServer({
    this.latency = Duration.zero,
    ValueListenable<bool>? offlineMode,
    DateTime Function()? clock,
  })  : _offlineMode = offlineMode,
        // Часы можно подменить в тестах, чтобы «перемотать время» и проверить смену статуса.
        _now = clock ?? DateTime.now {
    // «Загружаем базу» сервера из JSON-строки.
    final seed = jsonDecode(fakeServerSeedJson) as Map<String, dynamic>;
    _categories = _listOfMaps(seed['categories']);
    _addons = _listOfMaps(seed['addons']);
    _products = _listOfMaps(seed['products']);
    _promos = _listOfMaps(seed['promos']);
    _promoCodes = _listOfMaps(seed['promoCodes']);
  }

  /// Задержка ответа — имитация медленной сети.
  final Duration latency;

  /// Если в нём true — сервер ведёт себя как «нет интернета».
  final ValueListenable<bool>? _offlineMode;
  final DateTime Function() _now;

  // `late` — поле будет инициализировано позже (в теле конструктора),
  // но гарантированно до первого чтения. Null Safety это разрешает.
  late final List<Map<String, dynamic>> _categories;
  late final List<Map<String, dynamic>> _addons;
  late final List<Map<String, dynamic>> _products;
  late final List<Map<String, dynamic>> _promos;
  late final List<Map<String, dynamic>> _promoCodes;

  /// Созданные заказы: id → данные заказа. Это и есть «состояние» Fake.
  final Map<String, Map<String, dynamic>> _orders = {};

  /// Счётчик номеров заказов («A-123»). Начинаем со случайного числа.
  int _nextNumber = 100 + Random().nextInt(800);

  /// Сколько запросов обработал сервер (удобно проверять в тестах).
  int requestCount = 0;

  /// Единственный метод, который обязан реализовать наследник BaseClient.
  /// Все client.get()/client.post() в итоге приходят сюда.
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    requestCount++;
    await Future<void>.delayed(latency);

    // Режим «нет сети»: бросаем то же исключение, что бросил бы настоящий клиент.
    if (_offlineMode?.value ?? false) {
      throw http.ClientException('Network is unreachable', request.url);
    }

    final response = _route(request);
    final bytes = utf8.encode(jsonEncode(response.body)); // объект → JSON → байты
    return http.StreamedResponse(
      Stream.value(bytes),
      response.status,
      request: request,
      contentLength: bytes.length,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  }

  /// Маршрутизация. Возвращает record (status, body): код ответа и объект для JSON.
  ({int status, Object body}) _route(http.BaseRequest request) {
    final segments = request.url.pathSegments; // '/menu/5' → ['menu', '5']
    final method = request.method;

    // switch-выражение с сопоставлением с образцом (pattern matching, Dart 3):
    // разбираем пару (метод, сегменты пути) и сразу достаём id из URL.
    return switch ((method, segments)) {
      ('GET', ['categories']) => (status: 200, body: _categories),
      ('GET', ['menu']) => _menu(request.url.queryParameters),
      ('GET', ['menu', final id]) => _product(id),
      ('GET', ['promos']) => (status: 200, body: _promos),
      ('POST', ['promo-codes', 'validate']) => _validatePromo(_jsonBody(request)),
      ('POST', ['orders']) => _createOrder(_jsonBody(request)),
      ('GET', ['orders', final id]) => _orderStatus(id),
      _ => _error(404, 'Маршрут $method ${request.url.path} не найден'),
    };
  }

  // ---------------------------------------------------------------------------
  // Обработчики маршрутов
  // ---------------------------------------------------------------------------

  /// GET /menu?category=coffee&q=латте
  ({int status, Object body}) _menu(Map<String, String> query) {
    final category = query['category'];
    final search = query['q']?.toLowerCase(); // `?.` — если q нет, search == null

    final result = _products
        .where((p) => category == null || p['category'] == category)
        .where((p) =>
            search == null ||
            (p['title'] as String).toLowerCase().contains(search) ||
            (p['description'] as String).toLowerCase().contains(search))
        .map(_summary)
        .toList();
    return (status: 200, body: result);
  }

  /// GET /menu/{id}
  ({int status, Object body}) _product(String rawId) {
    final product = _findProduct(int.tryParse(rawId));
    if (product == null) return _error(404, 'Товар $rawId не найден');
    return (status: 200, body: _full(product));
  }

  /// POST /promo-codes/validate {"code": "COFFEE10"}
  ({int status, Object body}) _validatePromo(Map<String, dynamic> body) {
    final code = (body['code'] as String?)?.trim().toUpperCase() ?? '';
    if (code.isEmpty) return _error(400, 'Введите промокод');
    final promo = _findPromo(code);
    if (promo == null) return _error(404, 'Промокод «$code» не найден');
    return (status: 200, body: promo);
  }

  /// POST /orders — проверяем заказ, считаем сумму, сохраняем у себя.
  ({int status, Object body}) _createOrder(Map<String, dynamic> body) {
    final items = body['items'] as List<dynamic>? ?? const [];
    if (items.isEmpty) return _error(400, 'Заказ пуст');

    var subtotal = 0;
    for (final raw in items) {
      final item = raw as Map<String, dynamic>;
      final product = _findProduct(item['productId'] as int?);
      if (product == null) return _error(400, 'Товар ${item['productId']} не найден');

      final size = _listOfMaps(product['sizes'])
          .where((s) => s['code'] == item['size'])
          .firstOrNull; // null, если такого размера нет
      if (size == null) return _error(400, 'У «${product['title']}» нет размера ${item['size']}');

      final allowed = (product['addonIds'] as List<dynamic>? ?? const []).cast<String>();
      var unitPrice = size['price'] as int;
      for (final addonId in (item['addons'] as List<dynamic>? ?? const []).cast<String>()) {
        if (!allowed.contains(addonId)) {
          return _error(400, 'Добавка $addonId недоступна для «${product['title']}»');
        }
        unitPrice += _addons.firstWhere((a) => a['id'] == addonId)['price'] as int;
      }

      final quantity = item['quantity'] as int? ?? 0;
      if (quantity < 1 || quantity > 50) return _error(400, 'Неверное количество');
      subtotal += unitPrice * quantity;
    }

    // Промокод необязателен. Если указан — он должен существовать.
    final code = (body['promoCode'] as String?)?.toUpperCase();
    var discount = 0;
    if (code != null && code.isNotEmpty) {
      final promo = _findPromo(code);
      if (promo == null) return _error(400, 'Промокод «$code» недействителен');
      if (subtotal >= (promo['minTotal'] as int)) {
        final percent = promo['percent'] as int?;
        final amount = promo['amount'] as int?;
        discount = percent != null
            ? (subtotal * percent / 100).round()
            : min(amount ?? 0, subtotal);
      }
    }

    final createdAt = _now();
    final order = <String, dynamic>{
      'id': 'ord_${createdAt.microsecondsSinceEpoch}',
      'number': 'A-${_nextNumber++}',
      'status': 'accepted',
      'createdAt': createdAt.toIso8601String(),
      'subtotal': subtotal,
      'discount': discount,
      'total': subtotal - discount,
    };
    _orders[order['id'] as String] = order;
    return (status: 201, body: order); // 201 Created
  }

  /// GET /orders/{id} — статус меняется со временем (ускорено для демонстрации):
  /// 0–10 с — «принят», 10–30 с — «готовится», дальше — «готов к выдаче».
  ({int status, Object body}) _orderStatus(String id) {
    final order = _orders[id];
    if (order == null) return _error(404, 'Заказ $id не найден');

    final elapsed = _now().difference(DateTime.parse(order['createdAt'] as String));
    order['status'] = elapsed.inSeconds < 10
        ? 'accepted'
        : elapsed.inSeconds < 30
            ? 'preparing'
            : 'ready';
    return (status: 200, body: {'id': id, 'status': order['status']});
  }

  // ---------------------------------------------------------------------------
  // Вспомогательные методы
  // ---------------------------------------------------------------------------

  ({int status, Object body}) _error(int status, String message) =>
      (status: status, body: {'error': message});

  /// Тело POST-запроса как Map. У http.Request тело доступно через `.body`.
  Map<String, dynamic> _jsonBody(http.BaseRequest request) {
    final text = request is http.Request ? request.body : '';
    if (text.isEmpty) return {};
    return jsonDecode(text) as Map<String, dynamic>;
  }

  Map<String, dynamic>? _findProduct(int? id) =>
      id == null ? null : _products.where((p) => p['id'] == id).firstOrNull;

  Map<String, dynamic>? _findPromo(String code) =>
      _promoCodes.where((p) => p['code'] == code).firstOrNull;

  /// Краткая карточка для списка: без размеров, добавок и состава,
  /// но с вычисленной минимальной ценой «от ...».
  Map<String, dynamic> _summary(Map<String, dynamic> p) {
    final prices = _listOfMaps(p['sizes']).map((s) => s['price'] as int);
    return {
      'id': p['id'],
      'title': p['title'],
      'category': p['category'],
      'image': p['image'],
      'description': p['description'],
      'tag': p['tag'],
      'oldPrice': p['oldPrice'],
      'price': prices.reduce(min),
    };
  }

  /// Полная карточка: краткая + состав + размеры + добавки (id → объекты).
  Map<String, dynamic> _full(Map<String, dynamic> p) {
    final addonIds = (p['addonIds'] as List<dynamic>? ?? const []).cast<String>();
    return {
      ..._summary(p), // spread-оператор: копируем все пары из краткой версии
      'composition': p['composition'],
      'sizes': p['sizes'],
      'addons': _addons.where((a) => addonIds.contains(a['id'])).toList(),
    };
  }

  static List<Map<String, dynamic>> _listOfMaps(Object? raw) =>
      (raw as List<dynamic>).cast<Map<String, dynamic>>();
}
