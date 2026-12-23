import 'package:coffee_shop/models/cart.dart';
import 'package:coffee_shop/models/order.dart';
import 'package:coffee_shop/models/product.dart';
import 'package:coffee_shop/utils/format.dart';
import 'package:flutter_test/flutter_test.dart';

/// Тесты моделей: разбор JSON и Null Safety (отсутствующие поля).
void main() {
  group('Product.fromJson', () {
    test('краткая версия: необязательные поля = null, списки пустые', () {
      final p = Product.fromJson({
        'id': 1,
        'title': 'Эспрессо',
        'category': 'coffee',
        'image': 'product_1.png',
        'price': 120,
        // oldPrice, tag, sizes, addons — отсутствуют
      });

      expect(p.oldPrice, isNull);
      expect(p.sizes, isEmpty);
      expect(p.hasDetails, isFalse);
      expect(p.hasDiscount, isFalse);
    });

    test('полная версия с размерами и добавками', () {
      final p = Product.fromJson({
        'id': 2,
        'title': 'Капучино',
        'category': 'coffee',
        'image': 'product_2.png',
        'price': 190,
        'oldPrice': 250,
        'sizes': [
          {'code': 'S', 'label': '250 мл', 'price': 190},
        ],
        'addons': [
          {'id': 'vanilla', 'title': 'Ваниль', 'price': 40},
        ],
      });

      expect(p.sizes.single.code, 'S');
      expect(p.addons.single.price, 40);
      expect(p.hasDiscount, isTrue);
    });
  });

  group('Cart', () {
    const vanilla = Addon(id: 'vanilla', title: 'Ваниль', price: 40);
    const caramel = Addon(id: 'caramel', title: 'Карамель', price: 40);

    CartItem item({int quantity = 1, List<Addon> addons = const []}) => CartItem(
          productId: 2,
          title: 'Капучино',
          image: 'product_2.png',
          sizeCode: 'M',
          sizeLabel: '350 мл',
          unitPrice: 230,
          quantity: quantity,
          addons: addons,
        );

    test('количество и сумма', () {
      final cart = Cart(items: [item(quantity: 2)]);
      expect(cart.itemCount, 2);
      expect(cart.total, 460);
    });

    test('ключ позиции не зависит от порядка добавок', () {
      expect(item(addons: [vanilla, caramel]).id, item(addons: [caramel, vanilla]).id);
      expect(item(addons: [vanilla]).id, isNot(item().id));
    });

    test('JSON туда и обратно (так корзина пишется в файл)', () {
      final cart = Cart(items: [item(addons: [vanilla])]);
      final restored = Cart.fromJson(cart.toJson());

      expect(restored.items.single.addons.single.id, 'vanilla');
    });

    test('старый cart.json с промокодом читается без ошибок', () {
      final cart = Cart.fromJson({
        'items': [item().toJson()],
        'promo': {'code': 'COFFEE10'}, // поле из прошлой версии просто не читаем
      });
      expect(cart.total, 230);
    });
  });

  test('OrderStatus.fromString: неизвестное значение не роняет приложение', () {
    expect(OrderStatus.fromString('ready'), OrderStatus.ready);
    expect(OrderStatus.fromString('что-то новое'), OrderStatus.accepted);
    expect(OrderStatus.fromString(null), OrderStatus.accepted);
  });

  test('форматирование цены', () {
    expect(rub(1250), '1 250 ₽');
    expect(rub(90), '90 ₽');
  });
}
