// Небольшие функции форматирования (верхнеуровневые функции — тоже основа Dart:
// не обязательно всё помещать в классы).

/// 1250 → «1 250 ₽».
String rub(int value) {
  final digits = value.abs().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    // Пробел-разделитель тысяч (неразрывный, чтобы «₽» не переносился).
    if (i > 0 && (digits.length - i) % 3 == 0) buffer.write(' ');
    buffer.write(digits[i]);
  }
  return '${value < 0 ? '−' : ''}$buffer ₽';
}

/// DateTime → «08.12.2026 15:04» (без пакета intl).
String formatDateTime(DateTime dt) {
  String two(int n) => n.toString().padLeft(2, '0'); // вложенная функция
  return '${two(dt.day)}.${two(dt.month)}.${dt.year} ${two(dt.hour)}:${two(dt.minute)}';
}
