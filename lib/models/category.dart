/// Категория меню (Кофе, Чай, Десерты...). Приходит с сервера по GET /categories.
///
/// Класс назван MenuCategory, а не Category: во Flutter уже есть аннотация
/// `Category`, и одинаковые имена конфликтовали бы при импорте.
class MenuCategory {
  const MenuCategory({required this.id, required this.title, required this.icon});

  final String id;
  final String title;

  /// Имя иконки. Сервер не может прислать IconData, поэтому шлёт строку,
  /// а UI сам выбирает иконку по этому имени.
  final String icon;

  factory MenuCategory.fromJson(Map<String, dynamic> json) => MenuCategory(
        id: json['id'] as String,
        title: json['title'] as String,
        icon: json['icon'] as String? ?? 'default',
      );
}
