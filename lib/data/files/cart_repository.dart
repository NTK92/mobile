import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

import '../../models/cart.dart';

/// Хранилище корзины — АБСТРАКЦИЯ (реализация: файл; в тестах — память).
abstract class CartRepository {
  Future<Cart> load();
  Future<void> save(Cart cart);
}

/// Корзина хранится в JSON-ФАЙЛЕ `cart.json` в папке документов приложения.
///
/// Почему корзина в файле, а заказы в SQLite:
///  * корзина — это ОДИН небольшой документ, который читается и пишется целиком;
///    для такого файл проще всего;
///  * история заказов — МНОГО однотипных записей, которые нужно сортировать,
///    обновлять по одной и удалять — это задача для СУБД.
///
/// Пример содержимого файла:
/// {
///   "items": [{"productId": 2, "title": "Капучино", "sizeCode": "M", ...}],
///   "promo": {"code": "COFFEE10", "percent": 10, ...}
/// }
class FileCartRepository implements CartRepository {
  /// [directoryProvider] — функция, возвращающая папку для файла.
  /// По умолчанию — папка документов приложения (path_provider), а в тестах
  /// можно подставить временную папку. Это тоже внедрение зависимости.
  FileCartRepository({Future<Directory> Function()? directoryProvider})
      : _directoryProvider =
            directoryProvider ?? getApplicationDocumentsDirectory;

  static const fileName = 'cart.json';

  final Future<Directory> Function() _directoryProvider;

  Future<File> get _file async {
    final dir = await _directoryProvider();
    return File('${dir.path}${Platform.pathSeparator}$fileName');
  }

  @override
  Future<Cart> load() async {
    final file = await _file;
    // Первый запуск: файла ещё нет — значит, корзина пуста.
    if (!await file.exists()) return const Cart();

    try {
      final text = await file.readAsString();
      return Cart.fromJson(jsonDecode(text) as Map<String, dynamic>);
    } on FormatException {
      // Файл повреждён (например, приложение закрылось посреди записи) —
      // не падаем, а начинаем с пустой корзины.
      return const Cart();
    }
  }

  @override
  Future<void> save(Cart cart) async {
    final file = await _file;
    // withIndent — «красивый» JSON с отступами, его удобно открыть и посмотреть.
    const encoder = JsonEncoder.withIndent('  ');
    await file.writeAsString(encoder.convert(cart.toJson()), flush: true);
  }
}
