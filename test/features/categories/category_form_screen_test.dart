import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/core/l10n/l10n.dart';
import 'package:saldovo/features/categories/domain/category.dart';
import 'package:saldovo/features/categories/domain/category_icons.dart';
import 'package:saldovo/features/categories/domain/category_palette.dart';
import 'package:saldovo/features/categories/domain/default_categories.dart';
import 'package:saldovo/features/categories/presentation/category_form_screen.dart';

import '../../helpers/pump_app.dart';

Future<AppLocalizations> _l10n() =>
    AppLocalizations.delegate.load(const Locale('de'));

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

Future<void> _enterText(WidgetTester tester, Finder finder, String text) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.enterText(finder, text);
  await tester.pump();
}

void main() {
  test(
    'curated icon set contains the default category and all standard icons',
    () {
      expect(CategoryIcons.defaultIcon, 'category');
      expect(CategoryIcons.ids, contains(CategoryIcons.defaultIcon));
      for (final DefaultCategoryTemplate template in defaultCategoryTemplates) {
        expect(
          CategoryIcons.ids,
          contains(template.icon),
          reason: template.name,
        );
      }
    },
  );

  test('fixed palette has unique colours and first colour as default', () {
    expect(CategoryPalette.colors, isNotEmpty);
    expect(CategoryPalette.colors.first, CategoryPalette.defaultColor);
    expect(
      CategoryPalette.colors.toSet(),
      hasLength(CategoryPalette.colors.length),
    );
    expect(CategoryPalette.colorAt(0), CategoryPalette.defaultColor);
    expect(
      CategoryPalette.colorAt(CategoryPalette.colors.length),
      CategoryPalette.defaultColor,
    );
    for (final String color in CategoryPalette.colors) {
      expect(RegExp(r'^#[0-9A-F]{6}$').hasMatch(color), isTrue, reason: color);
      expect(CategoryPalette.contains(color), isTrue);
      expect(CategoryPalette.contains(color.toLowerCase()), isTrue);
    }
    expect(CategoryPalette.contains('#123456'), isFalse);
  });

  testWidgets('form has name, curated icons and palette with default selection, checkmark '
      'and no type or free-color field', (WidgetTester tester) async {
    ({String name, String icon, String color})? submitted;
    await pumpTestApp(
      tester,
      CategoryFormScreen(
        onSubmit:
            ({
              required String name,
              required String icon,
              required String color,
            }) async {
              submitted = (name: name, icon: icon, color: color);
            },
      ),
    );
    final AppLocalizations l10n = await _l10n();
    final SemanticsHandle handle = tester.ensureSemantics();

    expect(find.text(l10n.categoryFormTitle), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    expect(find.byType(SegmentedButton<Object?>), findsNothing);
    expect(find.text(l10n.categoryNameLabel), findsOneWidget);
    expect(find.text(l10n.categoryIconLabel.toUpperCase()), findsOneWidget);
    expect(find.text(l10n.categoryColorLabel.toUpperCase()), findsOneWidget);

    // Default icon category selected.
    expect(
      tester.getSemantics(
        find.byKey(const ValueKey<String>('category-icon-category')),
      ),
      isSemantics(
        label: l10n.categoryIconCategory,
        isButton: true,
        isSelected: true,
      ),
    );
    for (final String icon in CategoryIcons.ids) {
      expect(
        find.byKey(ValueKey<String>('category-icon-$icon')),
        findsOneWidget,
        reason: icon,
      );
    }

    // Palette shows every colour name, first selected with one checkmark.
    for (final String name in <String>[
      l10n.categoryColorGreen,
      l10n.categoryColorOrange,
      l10n.categoryColorBlue,
      l10n.categoryColorPurple,
      l10n.categoryColorRed,
      l10n.categoryColorSage,
      l10n.categoryColorOchre,
      l10n.categoryColorGray,
    ]) {
      expect(find.text(name), findsOneWidget, reason: name);
    }
    expect(find.byIcon(Icons.check), findsOneWidget);
    expect(
      tester.getSemantics(
        find.byKey(
          ValueKey<String>(
            'category-color-${CategoryPalette.defaultColor.substring(1)}',
          ),
        ),
      ),
      isSemantics(
        label: l10n.categoryColorGreen,
        isButton: true,
        isSelected: true,
      ),
    );

    // Touch targets for icons and colours are at least 48 dp.
    for (final String icon in CategoryIcons.ids) {
      final Size size = tester.getSize(
        find.byKey(ValueKey<String>('category-icon-$icon')),
      );
      expect(size.width, greaterThanOrEqualTo(48), reason: icon);
      expect(size.height, greaterThanOrEqualTo(48), reason: icon);
    }
    for (int index = 0; index < CategoryPalette.colors.length; index++) {
      final Size size = tester.getSize(
        find.byKey(ValueKey<String>('category-color-$index')),
      );
      expect(size.height, greaterThanOrEqualTo(48));
    }

    // Selecting other colour/icon updates state and submits chosen values.
    await _tap(tester, find.text(l10n.categoryColorOrange));
    expect(find.byIcon(Icons.check), findsOneWidget);
    expect(
      tester.getSemantics(
        find.byKey(const ValueKey<String>('category-color-B4763B')),
      ),
      isSemantics(
        label: l10n.categoryColorOrange,
        isButton: true,
        isSelected: true,
      ),
    );
    expect(
      tester.getSemantics(
        find.byKey(const ValueKey<String>('category-color-1E5B45')),
      ),
      isSemantics(
        label: l10n.categoryColorGreen,
        isButton: true,
        isSelected: false,
      ),
    );

    await _tap(
      tester,
      find.byKey(const ValueKey<String>('category-icon-shopping_cart')),
    );
    expect(
      tester.getSemantics(
        find.byKey(const ValueKey<String>('category-icon-shopping_cart')),
      ),
      isSemantics(
        label: l10n.categoryIconShoppingCart,
        isButton: true,
        isSelected: true,
      ),
    );

    await _enterText(
      tester,
      find.byKey(const ValueKey<String>('category-name-field')),
      '  Lebensmittel ',
    );
    await _tap(tester, find.text(l10n.actionSave));
    expect(submitted, isNotNull);
    expect(submitted!.name, '  Lebensmittel ');
    expect(submitted!.icon, 'shopping_cart');
    expect(submitted!.color, '#B4763B');
    handle.dispose();
  });

  testWidgets(
    'validates blank and duplicate names inline with focus and keeps input',
    (WidgetTester tester) async {
      ValidationFailure nextFailure = const ValidationFailure(field: 'name');
      await pumpTestApp(
        tester,
        CategoryFormScreen(
          onSubmit:
              ({
                required String name,
                required String icon,
                required String color,
              }) async {
                throw nextFailure;
              },
        ),
      );
      final AppLocalizations l10n = await _l10n();

      await _tap(tester, find.text(l10n.actionSave));
      expect(find.text(l10n.categoryNameRequired), findsOneWidget);
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey<String>('category-name-field')),
            )
            .focusNode
            ?.hasFocus,
        isTrue,
      );

      await _enterText(
        tester,
        find.byKey(const ValueKey<String>('category-name-field')),
        '  Wohnen  ',
      );
      nextFailure = const ValidationFailure(field: 'nameDuplicate');
      await _tap(tester, find.text(l10n.actionSave));
      expect(find.text(l10n.categoryNameDuplicate), findsOneWidget);
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey<String>('category-name-field')),
            )
            .controller
            ?.text,
        '  Wohnen  ',
      );
      expect(
        tester
            .widget<TextField>(
              find.byKey(const ValueKey<String>('category-name-field')),
            )
            .focusNode
            ?.hasFocus,
        isTrue,
      );
    },
  );

  testWidgets('save failure keeps inputs, shows persistent banner and retry', (
    WidgetTester tester,
  ) async {
    bool failing = true;
    String? savedName;
    await pumpTestApp(
      tester,
      CategoryFormScreen(
        onSubmit:
            ({
              required String name,
              required String icon,
              required String color,
            }) async {
              if (failing) {
                throw const StorageFailure();
              }
              savedName = name;
            },
      ),
    );
    final AppLocalizations l10n = await _l10n();
    await _enterText(
      tester,
      find.byKey(const ValueKey<String>('category-name-field')),
      'Reisen',
    );
    await _tap(tester, find.text(l10n.categoryColorPurple));
    await _tap(tester, find.text(l10n.actionSave));
    expect(find.text(l10n.errorStorage), findsOneWidget);
    expect(
      tester
          .widget<TextField>(
            find.byKey(const ValueKey<String>('category-name-field')),
          )
          .controller
          ?.text,
      'Reisen',
    );
    expect(savedName, isNull);

    failing = false;
    await _tap(tester, find.text(l10n.actionRetry));
    expect(savedName, 'Reisen');
    expect(find.text(l10n.errorStorage), findsNothing);
  });

  testWidgets('edit form prefills name, icon and colour', (
    WidgetTester tester,
  ) async {
    await pumpTestApp(
      tester,
      CategoryFormScreen(
        initialCategory: const Category(
          id: 'c',
          name: 'Bildung',
          icon: 'school',
          color: '#7A5C99',
        ),
        onSubmit: ({
          required String name,
          required String icon,
          required String color,
        }) async {},
      ),
    );
    final AppLocalizations l10n = await _l10n();
    expect(find.text(l10n.categoryEditTitle), findsOneWidget);
    expect(
      tester
          .widget<TextField>(
            find.byKey(const ValueKey<String>('category-name-field')),
          )
          .controller
          ?.text,
      'Bildung',
    );
    final SemanticsHandle handle = tester.ensureSemantics();
    expect(
      tester.getSemantics(
        find.byKey(const ValueKey<String>('category-icon-school')),
      ),
      isSemantics(
        label: l10n.categoryIconSchool,
        isButton: true,
        isSelected: true,
      ),
    );
    expect(
      tester.getSemantics(
        find.byKey(const ValueKey<String>('category-color-7A5C99')),
      ),
      isSemantics(
        label: l10n.categoryColorPurple,
        isButton: true,
        isSelected: true,
      ),
    );
    handle.dispose();
  });
}
