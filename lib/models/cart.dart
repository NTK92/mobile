import 'product.dart';

/// Позиция корзины: конкретный товар в конкретном размере с выбранными добавками.
///
/// Эта же модель используется как «строка заказа» в истории заказов (SQLite).
class CartItem {
  const CartItem({
    required this.productId,
    required this.title,
    required this.image,
    required this.sizeCode,
    required this.sizeLabel,
    required this.unitPrice,
    required this.quantity,
    this.addons = const [],
  });

  final int productId;
  final String title;
  final String image;
  final String sizeCode;
  final String sizeLabel;
  final List<Addon> addons;

  /// Цена ОДНОЙ штуки с учётом размера и добавок.
  final int unitPrice;
  final int quantity;

  /// Уникальный ключ позиции. «Капучино M с ванилью» и «Капучино L» — разные
  /// позиции, а два одинаковых капучино — одна позиция с quantity = 2.
  String get id {
    final addonIds = addons.map((a) => a.id).toList()..sort(); // `..` — каскад
    return '$productId|$sizeCode|${addonIds.join(',')}';
  }

  int get total => unitPrice * quantity;

  /// «350 мл, Сироп ваниль, Овсяное молоко».
  String get optionsLabel => [sizeLabel, ...addons.map((a) => a.title)].join(', ');

  CartItem copyWith({int? quantity}) => CartItem(
        productId: productId,
        title: title,
        image: image,
        sizeCode: sizeCode,
        sizeLabel: sizeLabel,
        unitPrice: unitPrice,
        quantity: quantity ?? this.quantity,
        addons: addons,
      );

  factory CartItem.fromJson(Map<String, dynamic> json) => CartItem(
        productId: json['productId'] as int,
        title: json['title'] as String,
        image: json['image'] as String,
        sizeCode: json['sizeCode'] as String,
        sizeLabel: json['sizeLabel'] as String,
        unitPrice: json['unitPrice'] as int,
        quantity: json['quantity'] as int,
        addons: (json['addons'] as List<dynamic>? ?? const [])
            .map((e) => Addon.fromJson(e as Map<String, dynamic>))
            .toList(),
      );

  Map<String, dynamic> toJson() => {
        'productId': productId,
        'title': title,
        'image': image,
        'sizeCode': sizeCode,
        'sizeLabel': sizeLabel,
        'unitPrice': unitPrice,
        'quantity': quantity,
        'addons': addons.map((a) => a.toJson()).toList(),
      };
}

/// Корзина целиком: список позиций.
/// Хранится в JSON-файле cart.json.
class Cart {
  const Cart({this.items = const []});

  final List<CartItem> items;

  bool get isEmpty => items.isEmpty;

  /// Сколько всего штук в корзине (для значка на вкладке).
  int get itemCount => items.fold(0, (sum, item) => sum + item.quantity);

  /// Сумма всех позиций.
  int get total => items.fold(0, (sum, item) => sum + item.total);

  factory Cart.fromJson(Map<String, dynamic> json) => Cart(
        items: (json['items'] as List<dynamic>? ?? const [])
            .map((e) => CartItem.fromJson(e as Map<String, dynamic>))
            .toList(),
      );

  Map<String, dynamic> toJson() => {
        'items': items.map((i) => i.toJson()).toList(),
      };
}
