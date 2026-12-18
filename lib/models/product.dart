// Модели меню: товар, его размеры и добавки.
//
// Основы Dart и Null Safety, которые здесь видны:
//  * `final`-поля и `const`-конструкторы — объект неизменяемый;
//  * `required` — обязательный именованный параметр (забыть нельзя: ошибка компиляции);
//  * `String?`, `int?` — поле МОЖЕТ быть null (например, у товара нет старой цены);
//  * `??` — значение по умолчанию, если слева null; `?.` — вызов, только если не null;
//  * `factory fromJson` / `toJson` — преобразование JSON <-> объект.

/// Размер порции: «S — 250 мл — 180 ₽».
class ProductSize {
  const ProductSize({required this.code, required this.label, required this.price});

  /// Код размера для сервера: S / M / L / one.
  final String code;

  /// Подпись для пользователя: «250 мл», «1 шт.».
  final String label;

  /// Цена в рублях (целое число — копейки в кофейне не нужны).
  final int price;

  factory ProductSize.fromJson(Map<String, dynamic> json) => ProductSize(
        code: json['code'] as String,
        label: json['label'] as String,
        price: json['price'] as int,
      );

  Map<String, dynamic> toJson() => {'code': code, 'label': label, 'price': price};
}

/// Добавка к напитку: сироп, доп. шот эспрессо, растительное молоко.
class Addon {
  const Addon({required this.id, required this.title, required this.price});

  final String id;
  final String title;
  final int price;

  factory Addon.fromJson(Map<String, dynamic> json) => Addon(
        id: json['id'] as String,
        title: json['title'] as String,
        price: json['price'] as int,
      );

  Map<String, dynamic> toJson() => {'id': id, 'title': title, 'price': price};
}

/// Товар меню.
///
/// Сервер в списке (GET /menu) отдаёт КРАТКУЮ версию — без размеров, добавок
/// и состава, а в деталях (GET /menu/{id}) — ПОЛНУЮ. Поэтому [sizes] и [addons]
/// по умолчанию пустые списки (а не null) — UI не нужно проверять их на null.
class Product {
  const Product({
    required this.id,
    required this.title,
    required this.categoryId,
    required this.image,
    required this.price,
    this.oldPrice,
    this.description,
    this.composition,
    this.tag,
    this.sizes = const [],
    this.addons = const [],
  });

  final int id;
  final String title;
  final String categoryId;

  /// Имя картинки: локальный ассет ("product_1.png") или URL ("https://...").
  final String image;

  /// Минимальная цена («от 180 ₽»).
  final int price;

  // ---- необязательные поля (nullable) ----

  /// Старая цена, если на товар скидка. Чаще всего null.
  final int? oldPrice;
  final String? description;

  /// Состав приходит только в деталях товара.
  final String? composition;

  /// Метка «Новинка» / «Хит». Может отсутствовать.
  final String? tag;

  final List<ProductSize> sizes;
  final List<Addon> addons;

  /// Загружены ли полные данные (детали товара).
  bool get hasDetails => sizes.isNotEmpty;

  /// Есть ли скидка. Обратите внимание: `oldPrice` — публичное поле,
  /// компилятор не может «продвинуть» (promote) его тип до `int` после проверки
  /// на null, поэтому копируем в локальную переменную.
  bool get hasDiscount {
    final old = oldPrice;
    return old != null && old > price;
  }

  factory Product.fromJson(Map<String, dynamic> json) {
    // В краткой версии списков нет: `as List<dynamic>?` даст null, `?? const []` — пустой список.
    final rawSizes = json['sizes'] as List<dynamic>? ?? const [];
    final rawAddons = json['addons'] as List<dynamic>? ?? const [];

    return Product(
      id: json['id'] as int,
      title: json['title'] as String,
      categoryId: json['category'] as String,
      image: json['image'] as String,
      price: json['price'] as int,
      oldPrice: json['oldPrice'] as int?,
      description: json['description'] as String?,
      composition: json['composition'] as String?,
      tag: json['tag'] as String?,
      sizes: rawSizes
          .map((e) => ProductSize.fromJson(e as Map<String, dynamic>))
          .toList(),
      addons: rawAddons
          .map((e) => Addon.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
