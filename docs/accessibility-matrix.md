# Accessibility matrix (Ticket 21 / spec §8.11)

Every automated checkbox below has a test in the pinned `flutter test` run
(`tool/ci.sh fast`). Physical-device manual checks are tracked separately at
the end and remain pending until a physical Android device is connected.

| Requirement | Automated evidence |
|---|---|
| EmptyState variants (full, compact, hint, CTA rule) and decorative icon exclusion | `test/core/widgets/empty_state_test.dart` |
| Delayed skeleton (>150 ms, no flash, silent) | `test/core/widgets/feedback_widgets_test.dart`, `test/features/start/start_screen_test.dart`, `test/features/reports/monthly_report_screen_test.dart`, `test/features/transactions/transactions_list_test.dart` |
| Error hierarchy: inline field errors, persistent banner, screen error, app-wide fallback, live announcements | `test/core/errors/error_messages_test.dart`, `test/core/widgets/feedback_widgets_test.dart`, `test/a11y/state_focus_roles_test.dart`, `test/features/transactions/capture_flow_test.dart`, `test/core/bootstrap/bootstrap_controller_test.dart`, `test/features/errors/error_injection_test.dart` |
| Roles/labels for icon actions, rows, dock, switches and checkboxes | `test/core/widgets/app_tappable_test.dart`, `test/core/widgets/app_screen_scaffold_test.dart`, `test/app/shell_navigation_test.dart`, `test/a11y/state_focus_roles_test.dart`, per-feature semantics tests |
| Focus entry in sheets/dialogs, Escape/Back and focus return to trigger | `test/core/widgets/app_modal_test.dart`, `test/features/reports/monthly_report_screen_test.dart`, `test/features/backup/backup_restore_screen_test.dart` |
| First invalid field receives focus | `test/features/transactions/capture_flow_test.dart`, `test/features/accounts/account_form_screen_test.dart`, `test/features/categories/category_form_screen_test.dart`, `test/features/recurring/recurring_form_test.dart` |
| LiveRegion announcements (errors, status, save/delete, loading) | `test/core/widgets/feedback_widgets_test.dart`, `test/a11y/state_focus_roles_test.dart`, `test/features/budgets/budgets_screen_test.dart`, `test/features/app_lock/app_lock_flow_test.dart`, `test/features/settings/open_source_licenses_screen_test.dart` |
| Undo accessibility rule: persistent, focusable/announced when accessibility service active; normal 5 s otherwise | `test/features/transactions/capture_flow_test.dart`, `test/features/transactions/transactions_list_test.dart`, `test/a11y/undo_tables_hit_targets_test.dart` |
| Contrast Light/Dark token pairs (4.5:1 text, 3:1 large/UI), `accent-text`, `muted`, `faint` not used for text | `test/core/theme/theme_tokens_test.dart` |
| Text scales 100/112/124 % and system 200 % (capped) without clipping amounts/labels/buttons/errors (including monthly-report largest-expense rows) | `test/a11y/text_scaling_reflow_test.dart`, `test/core/theme/theme_tokens_test.dart`, `test/app/shell_navigation_test.dart`, feature reflow tests (`*_test.dart` with 200 % portrait/landscape) |
| Landscape remains scrollable/usable (no orientation lock) | `test/a11y/text_scaling_reflow_test.dart`, `test/app/shell_navigation_test.dart`, `test/features/*` landscape tests, `test/platform/android_config_test.dart` |
| Static skeletons under reduced motion | `test/core/widgets/feedback_widgets_test.dart`, `test/core/theme/app_motion_test.dart`, `test/features/reports/monthly_report_screen_test.dart`, `test/core/widgets/app_modal_test.dart` |
| Touch targets ≥ 48×48 dp | `test/a11y/undo_tables_hit_targets_test.dart`, `test/core/widgets/app_tappable_test.dart`, `test/core/theme/theme_tokens_test.dart`, `test/features/transactions/capture_flow_test.dart`, `test/features/accounts/account_form_screen_test.dart`, `test/features/categories/category_form_screen_test.dart`, `test/features/settings/more_screen_test.dart` |
| No gesture-only operation (swipe delete has detail delete; DnD has move menu) | `test/features/transactions/transactions_list_test.dart`, `test/features/accounts/accounts_screen_test.dart` |
| Semantic tables/charts (cells with column labels, summary semantics, progress values, no one-node whole table) | `test/a11y/undo_tables_hit_targets_test.dart`, `test/features/import/import_wizard_test.dart`, `test/features/import/import_batch_detail_test.dart`, `test/features/settings/open_source_licenses_screen_test.dart`, `test/features/reports/monthly_report_screen_test.dart` |
| Money/labels spoken with sign/type/currency in German | `test/features/reports/monthly_report_screen_test.dart`, `test/features/transactions/transactions_list_test.dart`, `test/features/start/start_screen_test.dart` |

## Manual checks requiring a physical Android device

These cannot be verified on the host and are pending:

- TalkBack walkthrough of all remaining screens and tables (CSV preview,
  problem list, license list, settings).
- Switch Access / external keyboard / D-Pad traversal.
- System Reduced Motion on a real device.
- Real system font scale 200 % combined with the app presets.
- Real 48 dp hit comfort and landscape rotation on a physical screen.
- Biometric/PIN prompt, lockout fallback and `FLAG_SECURE`/Recents preview
  (see `docs/release-checklist.md`).
