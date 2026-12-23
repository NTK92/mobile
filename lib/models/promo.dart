/// Рекламный баннер акции (GET /promos).
///
/// По нажатию открывается товар [productId].
class PromoBanner {
  const PromoBanner({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.image,
    required this.productId,
  });

  final int id;
  final String title;
  final String subtitle;
  final String image;

  /// Товар, который откроется по нажатию.
  final int productId;

  factory PromoBanner.fromJson(Map<String, dynamic> json) => PromoBanner(
        id: json['id'] as int,
        title: json['title'] as String,
        subtitle: json['subtitle'] as String,
        image: json['image'] as String,
        productId: json['productId'] as int,
      );
}
