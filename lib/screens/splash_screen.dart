import 'package:flutter/material.dart';

import '../widgets/brand.dart';

/// Экран загрузки (StatelessWidget). Показывается при запуске, пока
/// main.dart открывает базу SQLite и читает корзину из файла.
///
/// Если запуск не удался, вместо индикатора показываем ошибку и кнопку
/// «Повторить». Что делать по кнопке, решает тот, кто создал экран (колбэк [onRetry]).
class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key, this.error, this.onRetry});

  /// null — идёт загрузка; не null — запуск упал с этой ошибкой.
  final Object? error;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final failure = error; // локальная копия для продвижения типа после проверки на null

    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(gradient: brandGradient),
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const BrandLogo(),
                  const SizedBox(height: 40),
                  if (failure == null)
                    const CircularProgressIndicator(color: Colors.white)
                  else ...[
                    const Icon(Icons.error_outline, color: Colors.white, size: 40),
                    const SizedBox(height: 8),
                    const Text(
                      'Не удалось запустить приложение',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.white, fontSize: 16),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$failure',
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Color(0xCCFFFFFF), fontSize: 12),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.tonal(onPressed: onRetry, child: const Text('Повторить')),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
