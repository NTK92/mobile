import 'package:coffee_shop/app.dart';
import 'package:coffee_shop/data/network/coffee_api.dart';
import 'package:coffee_shop/data/network/fake_coffee_server.dart';
import 'package:coffee_shop/facade/coffee_shop_facade.dart';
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
