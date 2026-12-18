import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import 'app.dart';
import 'config/app_config.dart';
import 'data/database/app_database.dart';
import 'data/database/order_history_repository.dart';
import 'data/files/cart_repository.dart';
import 'data/network/coffee_api.dart';
import 'data/network/fake_coffee_server.dart';
import 'facade/coffee_shop_facade.dart';
import 'screens/splash_screen.dart';

/// Точка входа в приложение.
///
/// Сразу показываем экран загрузки (AppLoader), а тяжёлую работу —
/// открытие SQLite и чтение корзины из файла — делаем, пока он на экране.
void main() {
  // Нужно вызвать до любой работы с плагинами (sqflite, path_provider).
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const AppLoader());
}

/// Здесь «собираются» все зависимости (Composition Root): создаём HTTP-клиент,
/// API, хранилища и передаём их в фасад. Больше нигде в приложении объекты
/// сети и хранения не создаются — экраны получают уже готовый фасад.
Future<CoffeeShopFacade> createFacade() async {
  // Выбор HTTP-клиента: Fake-сервер (без сети) или настоящий.
  // Тип переменной — абстрактный http.Client, поэтому остальной код не видит разницы.
  final http.Client httpClient = AppConfig.useFakeServer
      ? FakeCoffeeServer(
          latency: AppConfig.fakeLatency,
          offlineMode: AppConfig.offlineMode,
        )
      : http.Client();

  final database = await AppDatabase.open();

  final facade = CoffeeShopFacade(
    api: CoffeeApi(client: httpClient, baseUrl: AppConfig.baseUrl),
    cartRepository: FileCartRepository(),
    orderHistory: SqliteOrderHistoryRepository(database),
  );
  await facade.init(); // читаем корзину из файла
  return facade;
}

/// Корневой виджет на время запуска: пока фасад создаётся — SplashScreen,
/// когда готов — само приложение CoffeeShopApp.
class AppLoader extends StatefulWidget {
  const AppLoader({super.key});

  @override
  State<AppLoader> createState() => _AppLoaderState();
}

class _AppLoaderState extends State<AppLoader> {
  late Future<CoffeeShopFacade> _startup = _start();

  Future<CoffeeShopFacade> _start() async {
    // Минимальная пауза нужна, чтобы экран загрузки не «мигнул» на долю секунды.
    // Таймер запускаем сразу, поэтому он идёт параллельно с созданием фасада:
    // общая длительность = max(пауза, время запуска), а не их сумма.
    final minDelay = Future<void>.delayed(AppConfig.splashMinDuration);
    final facade = await createFacade();
    await minDelay;
    return facade;
  }

  void _retry() => setState(() {
        _startup = _start();
      });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<CoffeeShopFacade>(
      future: _startup,
      builder: (context, snapshot) {
        final facade = snapshot.data;
        if (facade != null) return CoffeeShopApp(facade: facade);

        // Пока грузимся (или если запуск упал) — экран загрузки.
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          home: SplashScreen(
            error: snapshot.error,
            onRetry: snapshot.hasError ? _retry : null,
          ),
        );
      },
    );
  }
}
