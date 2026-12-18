import 'dart:convert';

import 'package:http/http.dart' as http;

/// STUB (заглушка) HTTP-клиента.
///
/// Stub — самый простой тестовый двойник: НЕ содержит логики,
/// а просто возвращает заранее заготовленные ответы.
/// «На запрос GET /menu верни код 200 и вот такой JSON».
///
/// Дополнительно сохраняем все запросы в [requests], чтобы тест мог проверить,
/// ЧТО именно отправил код (URL, параметры, JSON-тело). Двойник, который
/// записывает вызовы, ещё называют Spy («шпион»).
class StubHttpClient extends http.BaseClient {
  StubHttpClient(this._responses);

  /// Ключ — «МЕТОД /путь», значение — (код ответа, тело ответа).
  final Map<String, (int, String)> _responses;

  final List<http.Request> requests = [];

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    if (request is http.Request) requests.add(request);

    final key = '${request.method} ${request.url.path}';
    final stub = _responses[key];
    if (stub == null) {
      throw StateError('Для запроса $key не заготовлен ответ');
    }

    final (status, body) = stub; // деструктуризация record
    final bytes = utf8.encode(body);
    return http.StreamedResponse(
      Stream.value(bytes),
      status,
      request: request,
      headers: {'content-type': 'application/json; charset=utf-8'},
    );
  }
}

/// Stub «нет интернета»: на любой запрос бросает исключение,
/// как это сделал бы настоящий клиент без сети.
class OfflineHttpClient extends http.BaseClient {
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    throw http.ClientException('Failed host lookup', request.url);
  }
}
