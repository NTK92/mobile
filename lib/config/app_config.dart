import 'package:flutter/foundation.dart';

/// Настройки приложения в одном месте.
class AppConfig {
  // Приватный конструктор: экземпляры не нужны, класс — просто набор настроек.
  AppConfig._();

  /// Адрес «сервера». Домен `.example` зарезервирован и в интернете не существует —
  /// все запросы перехватывает Fake-сервер (см. fake_coffee_server.dart).
  static const String baseUrl = 'https://api.coffee.example';

  /// true  — работаем с Fake-сервером внутри приложения (интернет не нужен);
  /// false — запросы ушли бы на настоящий сервер через обычный http.Client.
  static const bool useFakeServer = true;

  /// Искусственная задержка ответа Fake-сервера, чтобы был виден индикатор загрузки.
  static const Duration fakeLatency = Duration(milliseconds: 700);

  /// Минимальное время показа экрана загрузки при запуске.
  static const Duration splashMinDuration = Duration(milliseconds: 1200);

  /// Переключатель «Нет сети» для демонстрации ошибок сети.
  /// ValueNotifier — простой наблюдаемый объект: UI подписывается на него
  /// через ValueListenableBuilder, а Fake-сервер читает текущее значение.
  static final ValueNotifier<bool> offlineMode = ValueNotifier<bool>(false);
}
