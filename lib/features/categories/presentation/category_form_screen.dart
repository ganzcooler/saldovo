import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/errors/error_messages.dart';
import '../../../core/l10n/l10n.dart';
import '../../../core/theme/app_tokens.dart';
import '../../../core/widgets/app_screen_scaffold.dart';
import '../../../core/widgets/error_banner.dart';
import '../../../core/widgets/section_heading.dart';
import '../domain/category.dart';
import '../domain/category_icons.dart';
import '../domain/category_palette.dart';
import 'category_form_components.dart';

typedef CategoryFormSubmit = Future<void> Function({
  required String name,
  required String icon,
  required String color,
});

enum _FieldError { nameRequired, nameDuplicate }

/// Category create/edit form: name, curated icon and fixed palette colour.
class CategoryFormScreen extends StatefulWidget {
  const CategoryFormScreen({
    super.key,
    this.initialCategory,
    required this.onSubmit,
  });

  final Category? initialCategory;
  final CategoryFormSubmit onSubmit;

  @override
  State<CategoryFormScreen> createState() => _CategoryFormScreenState();
}

class _CategoryFormScreenState extends State<CategoryFormScreen> {
  late final TextEditingController _nameController;
  final FocusNode _nameFocus = FocusNode();
  late String _icon;
  late String _color;
  _FieldError? _nameError;
  bool _saving = false;
  Object? _saveError;

  @override
  void initState() {
    super.initState();
    final Category? initial = widget.initialCategory;
    _nameController = TextEditingController(text: initial?.name ?? '');
    _icon = CategoryIcons.contains(initial?.icon)
        ? initial!.icon!
        : CategoryIcons.defaultIcon;
    _color = CategoryPalette.contains(initial?.color)
        ? initial!.color!.toUpperCase()
        : CategoryPalette.defaultColor;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _nameFocus.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = context.l10n;
    final bool editing = widget.initialCategory != null;
    return AppScreenScaffold(
      title: editing ? l10n.categoryEditTitle : l10n.categoryFormTitle,
      showBackButton: true,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          SaldovoSpacing.md,
          SaldovoSpacing.xs,
          SaldovoSpacing.md,
          SaldovoSpacing.xxl,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (_saveError != null) ...<Widget>[
              ErrorBanner(
                message: appErrorMessage(_saveError!, l10n),
                onRetry: () => unawaited(_save()),
              ),
              const SizedBox(height: SaldovoSpacing.md),
            ],
            TextField(
              key: const ValueKey<String>('category-name-field'),
              controller: _nameController,
              focusNode: _nameFocus,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                labelText: l10n.categoryNameLabel,
                error: _nameErrorWidget(l10n),
              ),
              onChanged: (_) {
                if (_nameError != null) {
                  setState(() => _nameError = null);
                }
              },
              onSubmitted: (_) => unawaited(_save()),
            ),
            const SizedBox(height: SaldovoSpacing.lg),
            SectionHeading(l10n.categoryIconLabel),
            const SizedBox(height: SaldovoSpacing.xs),
            CategoryIconChooser(
              selected: _icon,
              onSelected: (String icon) => setState(() => _icon = icon),
            ),
            const SizedBox(height: SaldovoSpacing.lg),
            SectionHeading(l10n.categoryColorLabel),
            const SizedBox(height: SaldovoSpacing.xs),
            CategoryColorChooser(
              selected: _color,
              onSelected: (String color) => setState(() => _color = color),
            ),
            const SizedBox(height: SaldovoSpacing.xl),
            FilledButton(
              key: const ValueKey<String>('category-save-button'),
              onPressed: _saving ? null : () => unawaited(_save()),
              child: _saving
                  ? Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                        const SizedBox(width: SaldovoSpacing.xs),
                        Text(l10n.actionSave),
                      ],
                    )
                  : Text(l10n.actionSave),
            ),
          ],
        ),
      ),
    );
  }

  Widget? _nameErrorWidget(AppLocalizations l10n) {
    final _FieldError? error = _nameError;
    if (error == null) {
      return null;
    }
    final String message = switch (error) {
      _FieldError.nameRequired => l10n.categoryNameRequired,
      _FieldError.nameDuplicate => l10n.categoryNameDuplicate,
    };
    return CategoryInlineError(message: message);
  }

  Future<void> _save() async {
    if (_saving) {
      return;
    }
    if (_nameController.text.trim().isEmpty) {
      setState(() => _nameError = _FieldError.nameRequired);
      _nameFocus.requestFocus();
      return;
    }
    setState(() {
      _saving = true;
      _saveError = null;
      _nameError = null;
    });
    try {
      await widget.onSubmit(
        name: _nameController.text,
        icon: _icon,
        color: _color,
      );
      if (mounted) {
        setState(() => _saving = false);
      }
    } on ValidationFailure catch (failure) {
      if (!mounted) {
        return;
      }
      final _FieldError? mapped = switch (failure.field) {
        'name' => _FieldError.nameRequired,
        'nameDuplicate' => _FieldError.nameDuplicate,
        _ => null,
      };
      if (mapped == null) {
        setState(() {
          _saving = false;
          _saveError = failure;
        });
        return;
      }
      setState(() {
        _saving = false;
        _nameError = mapped;
      });
      _nameFocus.requestFocus();
    } on Exception catch (error) {
      if (!mounted) {
        return;
      }
      setState(() {
        _saving = false;
        _saveError = error;
      });
    }
  }
}
