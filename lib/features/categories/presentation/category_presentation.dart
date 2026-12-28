import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/theme/app_typography.dart';
import '../../../core/widgets/app_icon.dart';
import '../domain/category_palette.dart';

class CategoryIconOption {
  const CategoryIconOption({required this.id, required this.icon});

  final String id;
  final IconData icon;

  String label(AppLocalizations l10n) => categoryIconLabel(id, l10n);
}

const List<CategoryIconOption> categoryIconOptions = <CategoryIconOption>[
  CategoryIconOption(id: 'shopping_cart', icon: Icons.shopping_cart_outlined),
  CategoryIconOption(id: 'home', icon: Icons.home_outlined),
  CategoryIconOption(id: 'directions_car', icon: Icons.directions_car_outlined),
  CategoryIconOption(
    id: 'cleaning_services',
    icon: Icons.cleaning_services_outlined,
  ),
  CategoryIconOption(
    id: 'medical_services',
    icon: Icons.medical_services_outlined,
  ),
  CategoryIconOption(id: 'checkroom', icon: Icons.checkroom_outlined),
  CategoryIconOption(id: 'sports_esports', icon: Icons.sports_esports_outlined),
  CategoryIconOption(id: 'restaurant', icon: Icons.restaurant_outlined),
  CategoryIconOption(id: 'flight', icon: Icons.flight_outlined),
  CategoryIconOption(id: 'school', icon: Icons.school_outlined),
  CategoryIconOption(id: 'shield', icon: Icons.shield_outlined),
  CategoryIconOption(id: 'subscriptions', icon: Icons.subscriptions_outlined),
  CategoryIconOption(id: 'card_giftcard', icon: Icons.card_giftcard_outlined),
  CategoryIconOption(id: 'payments', icon: Icons.payments_outlined),
  CategoryIconOption(
    id: 'currency_exchange',
    icon: Icons.currency_exchange_outlined,
  ),
  CategoryIconOption(id: 'category', icon: Icons.category_outlined),
];

IconData categoryIconData(String? id) {
  for (final CategoryIconOption option in categoryIconOptions) {
    if (option.id == id) {
      return option.icon;
    }
  }
  return Icons.category_outlined;
}

String categoryIconLabel(String? id, AppLocalizations l10n) {
  return switch (id) {
    'shopping_cart' => l10n.categoryIconShoppingCart,
    'home' => l10n.categoryIconHome,
    'directions_car' => l10n.categoryIconDirectionsCar,
    'cleaning_services' => l10n.categoryIconCleaningServices,
    'medical_services' => l10n.categoryIconMedicalServices,
    'checkroom' => l10n.categoryIconCheckroom,
    'sports_esports' => l10n.categoryIconSportsEsports,
    'restaurant' => l10n.categoryIconRestaurant,
    'flight' => l10n.categoryIconFlight,
    'school' => l10n.categoryIconSchool,
    'shield' => l10n.categoryIconShield,
    'subscriptions' => l10n.categoryIconSubscriptions,
    'card_giftcard' => l10n.categoryIconCardGiftcard,
    'payments' => l10n.categoryIconPayments,
    'currency_exchange' => l10n.categoryIconCurrencyExchange,
    _ => l10n.categoryIconCategory,
  };
}

Color? _parseCategoryColor(String? hex) {
  if (hex == null) {
    return null;
  }
  final String value = hex.replaceFirst('#', '');
  final int? parsed = value.length == 6 ? int.tryParse(value, radix: 16) : null;
  return parsed == null ? null : Color(0xFF000000 | parsed);
}

Color categoryColorValue(String? hex) {
  return _parseCategoryColor(hex) ??
      _parseCategoryColor(CategoryPalette.defaultColor)!;
}

String categoryColorName(String hex, AppLocalizations l10n) {
  return switch (hex.toUpperCase()) {
    '#1E5B45' => l10n.categoryColorGreen,
    '#B4763B' => l10n.categoryColorOrange,
    '#3D6B8C' => l10n.categoryColorBlue,
    '#7A5C99' => l10n.categoryColorPurple,
    '#A23C2C' => l10n.categoryColorRed,
    '#4D7B5C' => l10n.categoryColorSage,
    '#8C6D3F' => l10n.categoryColorOchre,
    _ => l10n.categoryColorGray,
  };
}

/// Round category avatar using the category's icon and colour.
class CategoryAvatar extends StatelessWidget {
  const CategoryAvatar({super.key, required this.icon, required this.color});

  final String? icon;
  final String? color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: SaldovoSizes.settingsIconContainer,
      height: SaldovoSizes.settingsIconContainer,
      decoration: BoxDecoration(
        color: categoryColorValue(color),
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: AppIcon(
        categoryIconData(icon),
        size: SaldovoSizes.iconSmall,
        color: Colors.white,
      ),
    );
  }
}

/// Category name with an optional archived badge.
class CategoryNameWithBadge extends StatelessWidget {
  const CategoryNameWithBadge({
    super.key,
    required this.name,
    required this.archived,
  });

  final String name;
  final bool archived;

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    return Wrap(
      spacing: SaldovoSpacing.xs,
      runSpacing: SaldovoSpacing.xxs,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: <Widget>[
        Text(
          name,
          style: SaldovoTypography.rowTitle.copyWith(color: colors.ink),
        ),
        if (archived) const CategoryArchivedBadge(),
      ],
    );
  }
}

/// Small pill marking archived categories.
class CategoryArchivedBadge extends StatelessWidget {
  const CategoryArchivedBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final SaldovoColors colors = context.saldovoColors;
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: SaldovoSpacing.xs,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: colors.surface2,
        borderRadius: BorderRadius.circular(SaldovoRadii.pill),
        border: Border.all(color: colors.line),
      ),
      child: Text(
        context.l10n.categoriesArchivedBadge,
        style: SaldovoTypography.label.copyWith(color: colors.muted),
      ),
    );
  }
}
