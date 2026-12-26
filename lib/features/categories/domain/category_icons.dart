/// Curated Material Symbol set for categories.
///
/// Names mirror the fixed Material Symbols IDs stored in `categories.icon`.
/// The 16 entries cover the standard categories; `category` is also the
/// default in the category form.
abstract final class CategoryIcons {
  static const String defaultIcon = 'category';

  static const List<String> ids = <String>[
    'shopping_cart',
    'home',
    'directions_car',
    'cleaning_services',
    'medical_services',
    'checkroom',
    'sports_esports',
    'restaurant',
    'flight',
    'school',
    'shield',
    'subscriptions',
    'card_giftcard',
    'payments',
    'currency_exchange',
    'category',
  ];

  static bool contains(String? id) => id != null && ids.contains(id);
}
