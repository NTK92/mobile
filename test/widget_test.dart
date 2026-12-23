import 'package:coffee_shop/app.dart';
import 'package:coffee_shop/data/network/coffee_api.dart';
import 'package:coffee_shop/data/network/fake_coffee_server.dart';
import 'package:coffee_shop/facade/coffee_shop_facade.dart';
import 'package:coffee_shop/utils/format.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'doubles/in_memory_repositories.dart';

/// Виджет-тесты: запускаем всё приложение целиком, но с двойниками
/// вместо сети, файла и SQLite, и «нажимаем» на экран как пользователь.
void main() {
  late ValueNotifier<bool> offline;
  late CoffeeShopFacade facade;

  setUp(() async {
    offline = ValueNotifier<bool>(false);
    facade = CoffeeShopFacade(
      api: CoffeeApi(
        client: FakeCoffeeServer(offlineMode: offline),
        baseUrl: 'https://api.coffee.example',
      ),
      cartRepository: InMemoryCartRepository(),
      orderHistory: InMemoryOrderHistoryRepository(),
    );
    await facade.init();
  });

  testWidgets('меню → товар → «В корзину» → назад в меню', (tester) async {
    await tester.pumpWidget(CoffeeShopApp(facade: facade));
    await tester.pumpAndSettle(); // ждём ответов Fake-сервера

    // Меню загрузилось
    expect(find.text('Капучино'), findsOneWidget);

    // Навигация «вперёд»: открываем товар
    await tester.ensureVisible(find.text('Капучино')); // прокрутить, если не виден
    await tester.pumpAndSettle();
    await tester.tap(find.text('Капучино'));
    await tester.pumpAndSettle();
    expect(find.text('Размер'), findsOneWidget);

    // Добавляем в корзину → экран закрывается и возвращает результат
    await tester.tap(find.byIcon(Icons.add_shopping_cart));
    await tester.pumpAndSettle();

    expect(find.text('«Капучино» добавлен в корзину'), findsOneWidget);
    expect(facade.cart.value.itemCount, 1);
  });

  testWidgets('корзина → оформление → «Заказ принят» → история', (tester) async {
    // Кладём товар через фасад: экран корзины подписан на него и обновится сам
    final product = await tester.runAsync(() => facade.getProduct(2));
    await facade.addToCart(product: product!, size: product.sizes.first, quantity: 2);

    await tester.pumpWidget(CoffeeShopApp(facade: facade));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Корзина'));
    await tester.pumpAndSettle();
    expect(find.text('Итого'), findsOneWidget);

    await tester.tap(find.text('Оформить заказ'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Подтвердить · ${rub(380)}'));
    await tester.pumpAndSettle();

    // Оформление вернуло заказ «назад», корзина открыла экран успеха
    expect(find.text('К оплате: ${rub(380)}'), findsOneWidget);
    expect(facade.cart.value.isEmpty, isTrue);
    expect(await facade.getOrderHistory(), hasLength(1));
  });

  testWidgets('нажатие на баннер открывает товар акции', (tester) async {
    await tester.pumpWidget(CoffeeShopApp(facade: facade));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Раф по акции'));
    await tester.pumpAndSettle();

    expect(find.text('Размер'), findsOneWidget); // открылся экран товара
  });

  testWidgets('выбор категории перезагружает меню', (tester) async {
    await tester.pumpWidget(CoffeeShopApp(facade: facade));
    await tester.pumpAndSettle();
    expect(find.text('Капучино'), findsOneWidget);

    // Чип «Десерты» может быть за правым краем горизонтального списка
    await tester.ensureVisible(find.text('Десерты'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Десерты'));
    await tester.pumpAndSettle();

    // Остались только десерты. Раньше здесь падал setState: колбэк возвращал Future.
    expect(find.text('Чизкейк Нью-Йорк'), findsOneWidget);
    expect(find.text('Капучино'), findsNothing);
  });

  testWidgets('без сети показывается ошибка и кнопка «Повторить»', (tester) async {
    offline.value = true;
    await tester.pumpWidget(CoffeeShopApp(facade: facade));
    await tester.pumpAndSettle();

    expect(find.text('Не удалось загрузить меню'), findsOneWidget);

    offline.value = false; // «включили интернет»
    await tester.tap(find.text('Повторить'));
    await tester.pumpAndSettle();

    expect(find.text('Капучино'), findsOneWidget);
  });
}
