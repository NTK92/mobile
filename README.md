# Кофейня «КофеКофе» ☕

Учебное Flutter-приложение: меню кофейни, корзина, оформление заказа и история заказов.

* **Сеть (HTTP/JSON)**: меню, акции, промокоды и заказы. Сервер подменён Fake-реализацией, интернет не нужен.
* **JSON-файл**: текущая корзина и промокод (`cart.json`).
* **SQLite**: история заказов (таблицы `orders` и `order_items`).
* **Фасад**: все экраны работают только с `CoffeeShopFacade`.

Макеты экранов из Figma лежат в папке [`design/`](design/) (общий обзор: `design/00_all_screens.png`).

## Запуск

Нужен установленный Flutter SDK (3.22 или новее) и Android-эмулятор или телефон.

```powershell
flutter create . --project-name coffee_shop --platforms android,ios
```

```powershell
flutter pub get
```

```powershell
flutter run
```

Первая команда нужна один раз: она создаёт папки `android/` и `ios/`. Существующие файлы она не перезаписывает.

## Тесты

```powershell
flutter test
```
