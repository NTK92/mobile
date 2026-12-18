import 'package:flutter/material.dart';

/// Фирменный фон кофейни: градиент от светло- к тёмно-коричневому.
/// Используется на экране загрузки и на экране «О приложении».
const brandGradient = LinearGradient(
  begin: Alignment.topLeft,
  end: Alignment.bottomRight,
  colors: [Color(0xFF8D6E63), Color(0xFF3E2723)],
);

/// Логотип и название кофейни (StatelessWidget).
/// [subtitle] необязателен: например, «версия 1.0.0» на экране «О приложении».
class BrandLogo extends StatelessWidget {
  const BrandLogo({super.key, this.subtitle});

  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    // Копия поля в локальную переменную: после проверки на null
    // Dart сам «продвинет» тип String? до String (type promotion).
    final text = subtitle;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Image.asset('assets/images/logo.png', width: 120, height: 120),
        const SizedBox(height: 16),
        const Text(
          'Кофейня «КофеКофе»',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold),
        ),
        if (text != null) ...[
          const SizedBox(height: 4),
          Text(text, style: const TextStyle(color: Color(0xCCFFFFFF))),
        ],
      ],
    );
  }
}
