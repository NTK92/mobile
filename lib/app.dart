import 'package:flutter/material.dart';

import 'facade/coffee_shop_facade.dart';
import 'screens/home_screen.dart';

/// Корневой виджет приложения (StatelessWidget): тема и стартовый экран.
class CoffeeShopApp extends StatelessWidget {
  const CoffeeShopApp({super.key, required this.facade});

  final CoffeeShopFacade facade;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Кофейня «КофеКофе»',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        // Вся палитра строится от одного «кофейного» цвета.
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF6D4C41)),
      ),
      home: HomeScreen(facade: facade),
    );
  }
}
