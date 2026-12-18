import 'package:coffee_shop/screens/splash_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// Экран загрузки: два состояния — «грузимся» и «ошибка запуска».
void main() {
  testWidgets('во время загрузки виден логотип, название и индикатор', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: SplashScreen()));

    expect(find.text('Кофейня «КофеКофе»'), findsOneWidget);
    expect(find.byType(Image), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('Повторить'), findsNothing);
  });

  testWidgets('при ошибке запуска — текст ошибки и рабочая кнопка «Повторить»', (tester) async {
    var retries = 0;
    await tester.pumpWidget(MaterialApp(
      home: SplashScreen(
        error: Exception('база недоступна'),
        onRetry: () => retries++,
      ),
    ));

    expect(find.byType(CircularProgressIndicator), findsNothing);
    expect(find.textContaining('база недоступна'), findsOneWidget);

    await tester.tap(find.text('Повторить'));
    expect(retries, 1);
  });
}
