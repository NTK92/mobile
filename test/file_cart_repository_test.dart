import 'dart:io';

import 'package:coffee_shop/data/files/cart_repository.dart';
import 'package:coffee_shop/models/cart.dart';
import 'package:coffee_shop/models/promo.dart';
import 'package:flutter_test/flutter_test.dart';

/// Тест НАСТОЯЩЕЙ работы с файлом: вместо папки документов телефона
/// подставляем временную папку компьютера (через directoryProvider).
void main() {
  late Directory tempDir;
  late FileCartRepository repo;

  setUp(() {
    tempDir = Directory.systemTemp.createTempSync('cart_test_');
    repo = FileCartRepository(directoryProvider: () async => tempDir);
  });

  tearDown(() => tempDir.deleteSync(recursive: true));

  File cartFile() => File('${tempDir.path}${Platform.pathSeparator}${FileCartRepository.fileName}');

  test('файла нет → пустая корзина', () async {
    expect((await repo.load()).isEmpty, isTrue);
  });

  test('сохранение и чтение', () async {
    const cart = Cart(
      items: [
        CartItem(
          productId: 11,
          title: 'Чизкейк',
          image: 'product_11.png',
          sizeCode: 'one',
          sizeLabel: '1 кусочек',
          unitPrice: 290,
          quantity: 2,
        ),
      ],
      promo: PromoCode(code: 'COFFEE10', description: '−10%', percent: 10),
    );

    await repo.save(cart);
    final loaded = await repo.load();

    expect(cartFile().existsSync(), isTrue);
    expect(cartFile().readAsStringSync(), contains('"title": "Чизкейк"'));
    expect(loaded.items.single.quantity, 2);
    expect(loaded.promo?.code, 'COFFEE10');
    expect(loaded.total, 522);
  });

  test('повреждённый файл не роняет приложение', () async {
    cartFile().writeAsStringSync('{ это не JSON');
    expect((await repo.load()).isEmpty, isTrue);
  });
}
