import 'package:freezed_annotation/freezed_annotation.dart';

part 'default_categories.freezed.dart';

/// A default category template from the 16 default categories seeded once when
/// onboarding is completed.
///
/// Names and Material Symbols are fixed by the spec; categories are flat and
/// untyped. New UUIDv7 identities and palette colours are assigned at seed
/// time.
@freezed
abstract class DefaultCategoryTemplate with _$DefaultCategoryTemplate {
  const factory DefaultCategoryTemplate({
    required String name,
    required String icon,
  }) = _DefaultCategoryTemplate;
}

const List<DefaultCategoryTemplate> defaultCategoryTemplates =
    <DefaultCategoryTemplate>[
      DefaultCategoryTemplate(name: 'Lebensmittel', icon: 'shopping_cart'),
      DefaultCategoryTemplate(name: 'Wohnen', icon: 'home'),
      DefaultCategoryTemplate(name: 'Mobilität', icon: 'directions_car'),
      DefaultCategoryTemplate(name: 'Haushalt', icon: 'cleaning_services'),
      DefaultCategoryTemplate(name: 'Gesundheit', icon: 'medical_services'),
      DefaultCategoryTemplate(name: 'Kleidung', icon: 'checkroom'),
      DefaultCategoryTemplate(name: 'Freizeit & Hobby', icon: 'sports_esports'),
      DefaultCategoryTemplate(name: 'Restaurants & Cafés', icon: 'restaurant'),
      DefaultCategoryTemplate(name: 'Reisen', icon: 'flight'),
      DefaultCategoryTemplate(name: 'Bildung', icon: 'school'),
      DefaultCategoryTemplate(name: 'Versicherungen', icon: 'shield'),
      DefaultCategoryTemplate(name: 'Abos & Verträge', icon: 'subscriptions'),
      DefaultCategoryTemplate(name: 'Geschenke', icon: 'card_giftcard'),
      DefaultCategoryTemplate(name: 'Gehalt', icon: 'payments'),
      DefaultCategoryTemplate(name: 'Erstattungen', icon: 'currency_exchange'),
      DefaultCategoryTemplate(name: 'Sonstiges', icon: 'category'),
    ];
