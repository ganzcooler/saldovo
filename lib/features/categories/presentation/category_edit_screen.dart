import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_screen_scaffold.dart';
import '../../../core/widgets/delayed_skeleton.dart';
import '../../../core/widgets/empty_state.dart';
import '../../../core/widgets/screen_error_state.dart';
import '../data/category_repository_provider.dart';
import '../domain/category.dart';
import 'category_form_screen.dart';
import 'category_queries.dart';

/// Edits name, icon and colour of a category, including archived ones.
class CategoryEditScreen extends ConsumerWidget {
  const CategoryEditScreen({super.key, required this.categoryId});

  final String categoryId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final AppLocalizations l10n = context.l10n;
    final AsyncValue<List<Category>> categories = ref.watch(
      allCategoriesProvider,
    );
    return categories.when(
      loading: () => AppScreenScaffold(
        title: l10n.categoryEditTitle,
        showBackButton: true,
        child: const DelayedSkeleton(
          child: Padding(
            padding: EdgeInsets.only(top: SaldovoSpacing.md),
            child: Column(children: <Widget>[SkeletonRow(), SkeletonRow()]),
          ),
        ),
      ),
      error: (Object error, StackTrace stackTrace) => AppScreenScaffold(
        title: l10n.categoryEditTitle,
        showBackButton: true,
        child: ScreenErrorState(
          title: l10n.categoriesLoadError,
          description: l10n.errorUnexpected,
          onRetry: () => ref.invalidate(allCategoriesProvider),
        ),
      ),
      data: (List<Category> all) {
        Category? category;
        for (final Category candidate in all) {
          if (candidate.id == categoryId) {
            category = candidate;
            break;
          }
        }
        if (category == null) {
          return AppScreenScaffold(
            title: l10n.categoryEditTitle,
            showBackButton: true,
            child: EmptyState.full(
              icon: Icons.search_off,
              title: l10n.notFoundTitle,
              description: l10n.categoryNotFoundDescription,
            ),
          );
        }
        final Category current = category;
        return CategoryFormScreen(
          key: ValueKey<String>('category-edit-${current.id}'),
          initialCategory: current,
          onSubmit:
              ({
                required String name,
                required String icon,
                required String color,
              }) async {
                final Category updated = await ref
                    .read(categoryRepositoryProvider)
                    .updateDetails(
                      id: current.id,
                      name: name,
                      icon: icon,
                      color: color,
                    );
                ref.invalidate(allCategoriesProvider);
                ref.invalidate(activeCategoriesProvider);
                if (context.mounted) {
                  context.pop(updated);
                }
              },
        );
      },
    );
  }
}
