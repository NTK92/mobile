import 'package:flutter/material.dart';

import '../widgets/brand.dart';

/// Экран «О приложении» (StatelessWidget): логотип, название и версия.
///
/// Разметка построена на Stack — слои накладываются друг на друга:
///   Stack
///   ├─ Container с градиентом (фон на весь экран)
///   ├─ Align(center) → логотип (Image.asset), название и версия
///   └─ Align(topLeft) → кнопка «назад» поверх фона
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // 1. Фон на весь экран
          Container(
            width: double.infinity,
            height: double.infinity,
            decoration: const BoxDecoration(gradient: brandGradient),
          ),
          // 2. Логотип и название по центру
          const Align(
            alignment: Alignment.center,
            child: BrandLogo(subtitle: 'версия 1.0.0'),
          ),
          // 3. Кнопка «назад» в левом верхнем углу (SafeArea — не под статус-баром)
          const SafeArea(
            child: Align(
              alignment: Alignment.topLeft,
              child: BackButton(color: Colors.white), // вызывает Navigator.pop
            ),
          ),
        ],
      ),
    );
  }
}
