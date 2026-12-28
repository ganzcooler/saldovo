/// Fixed category colour palette from the design system.
///
/// Categories never accept a free-form colour; the first entry is also the
/// default selection in the category form.
abstract final class CategoryPalette {
  static const String defaultColor = '#1E5B45';

  static const List<String> colors = <String>[
    defaultColor,
    '#B4763B',
    '#3D6B8C',
    '#7A5C99',
    '#A23C2C',
    '#4D7B5C',
    '#8C6D3F',
    '#5F6862',
  ];

  static String colorAt(int index) => colors[index % colors.length];

  static bool contains(String? color) {
    return color != null && colors.contains(color.toUpperCase());
  }
}
