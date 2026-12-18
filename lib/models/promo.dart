/// Рекламный баннер акции (GET /promos).
///
/// Баннер может вести либо к промокоду, либо к товару — поэтому оба поля
/// nullable, и UI решает, что делать, проверяя их на null.
class PromoBanner {
  const PromoBanner({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.image,
    this.promoCode,
    this.productId,
  });

  final int id;
  final String title;
  final String subtitle;
  final String image;

  /// Промокод, который применится по нажатию (или null).
  final String? promoCode;

  /// Товар, который откроется по нажатию (или null).
  final int? productId;

  factory PromoBanner.fromJson(Map<String, dynamic> json) => PromoBanner(
        id: json['id'] as int,
        title: json['title'] as String,
        subtitle: json['subtitle'] as String,
        image: json['image'] as String,
        promoCode: json['promoCode'] as String?,
        productId: json['productId'] as int?,
      );
}

/// Промокод, подтверждённый сервером (POST /promo-codes/validate).
///
/// Скидка бывает двух видов: процентом ([percent]) ИЛИ суммой ([amount]).
/// Одно из полей всегда null — классический пример nullable-полей.
class PromoCode {
  const PromoCode({
    required this.code,
    required this.description,
    this.percent,
    this.amount,
    this.minTotal = 0,
  });

  final String code;
  final String description;
  final int? percent;
  final int? amount;

  /// Минимальная сумма заказа, с которой работает скидка.
  final int minTotal;

  /// Размер скидки для заданной суммы заказа.
  int discountFor(int subtotal) {
    if (subtotal < minTotal) return 0;
    // Поля класса нельзя «продвинуть» до non-null, поэтому копируем в локальные.
    final p = percent;
    final a = amount;
    if (p != null) return (subtotal * p / 100).round();
    if (a != null) return a > subtotal ? subtotal : a; // скидка не больше суммы
    return 0;
  }

  factory PromoCode.fromJson(Map<String, dynamic> json) => PromoCode(
        code: json['code'] as String,
        description: json['description'] as String,
        percent: json['percent'] as int?,
        amount: json['amount'] as int?,
        minTotal: json['minTotal'] as int? ?? 0,
      );

  Map<String, dynamic> toJson() => {
        'code': code,
        'description': description,
        'percent': percent,
        'amount': amount,
        'minTotal': minTotal,
      };
}
