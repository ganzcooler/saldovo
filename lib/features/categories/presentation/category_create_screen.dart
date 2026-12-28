import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../data/category_repository_provider.dart';
import '../domain/category.dart';
import 'category_form_screen.dart';
import 'category_queries.dart';

/// Route wrapper for creating a custom category.
class CategoryCreateScreen extends ConsumerWidget {
  const CategoryCreateScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return CategoryFormScreen(
      onSubmit:
          ({
            required String name,
            required String icon,
            required String color,
          }) async {
            final Category created = await ref
                .read(categoryRepositoryProvider)
                .create(name: name, icon: icon, color: color);
            ref.invalidate(allCategoriesProvider);
            ref.invalidate(activeCategoriesProvider);
            if (!context.mounted) {
              return;
            }
            context.pop(created);
          },
    );
  }
}
