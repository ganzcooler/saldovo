import 'dart:async';
import 'dart:ui' show Locale, Size;

import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/core/errors/error_messages.dart';
import 'package:saldovo/core/l10n/l10n.dart';
import 'package:saldovo/core/widgets/delayed_skeleton.dart';
import 'package:saldovo/features/settings/data/license_providers.dart';
import 'package:saldovo/features/settings/domain/app_license.dart';
import 'package:saldovo/features/settings/presentation/open_source_licenses_screen.dart';

import '../../helpers/pump_app.dart';

class _FakeLicenseRepository implements AppLicenseRepository {
  _FakeLicenseRepository({this.entries = const <AppLicenseEntry>[]});

  List<AppLicenseEntry> entries;
  Object? error;
  int calls = 0;
  Completer<void>? gate;

  @override
  Future<List<AppLicenseEntry>> loadLicenses() async {
    calls++;
    final Completer<void>? pending = gate;
    if (pending != null) {
      await pending.future;
    }
    if (error != null) {
      throw error!;
    }
    return entries;
  }
}

AppLicenseEntry _license(
  String package,
  String text, {
  List<String>? packages,
}) {
  return AppLicenseEntry(
    packages: packages ?? <String>[package],
    paragraphs: <AppLicenseParagraph>[AppLicenseParagraph(text: text)],
  );
}

Future<AppLocalizations> _l10n() =>
    AppLocalizations.delegate.load(const Locale('de'));

void main() {
  testWidgets('shows loading skeleton then accessible license rows', (
    WidgetTester tester,
  ) async {
    final SemanticsHandle semantics = tester.ensureSemantics();
    final Completer<void> gate = Completer<void>();
    final _FakeLicenseRepository repo = _FakeLicenseRepository(
      entries: <AppLicenseEntry>[
        _license('alpha_pkg', 'Alpha license'),
        _license('zeta_pkg', 'Zeta license'),
      ],
    )..gate = gate;
    await pumpTestApp(
      tester,
      const OpenSourceLicensesScreen(),
      overrides: <Override>[
        appLicenseRepositoryProvider.overrideWithValue(repo),
      ],
    );
    final AppLocalizations l10n = await _l10n();
    expect(find.bySemanticsLabel(l10n.openSourceLoading), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.byType(SkeletonBox), findsWidgets);

    gate.complete();
    await tester.pumpAndSettle();
    expect(find.text('alpha_pkg'), findsOneWidget);
    expect(find.text('zeta_pkg'), findsOneWidget);
    expect(find.text(l10n.openSourceColumnPackage), findsOneWidget);
    expect(find.text(l10n.openSourceColumnLicense), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        l10n.openSourceRowSemantics('alpha_pkg', 'Alpha license'),
      ),
      findsOneWidget,
    );
    expect(
      tester.getSemantics(
        find.bySemanticsLabel(
          l10n.openSourceRowSemantics('alpha_pkg', 'Alpha license'),
        ),
      ),
      isSemantics(
        label: l10n.openSourceRowSemantics('alpha_pkg', 'Alpha license'),
        isButton: true,
      ),
    );
    semantics.dispose();
  });

  testWidgets('empty registry shows exact Keine Lizenzeinträge state', (
    WidgetTester tester,
  ) async {
    final _FakeLicenseRepository repo = _FakeLicenseRepository();
    await pumpTestApp(
      tester,
      const OpenSourceLicensesScreen(),
      overrides: <Override>[
        appLicenseRepositoryProvider.overrideWithValue(repo),
      ],
    );
    await tester.pumpAndSettle();
    expect(find.text('Keine Lizenzeinträge'), findsOneWidget);
  });

  testWidgets('load error shows retry that reloads licenses without auto '
      'retry', (WidgetTester tester) async {
    final _FakeLicenseRepository repo = _FakeLicenseRepository(
      entries: <AppLicenseEntry>[_license('alpha_pkg', 'Alpha license')],
    )..error = const StorageFailure(kind: StorageFailureKind.read);
    await pumpTestApp(
      tester,
      const OpenSourceLicensesScreen(),
      overrides: <Override>[
        appLicenseRepositoryProvider.overrideWithValue(repo),
      ],
    );
    await tester.pumpAndSettle();
    final AppLocalizations l10n = await _l10n();
    expect(find.text(l10n.openSourceLoadError), findsOneWidget);
    expect(
      find.text(
        appErrorMessage(
          const StorageFailure(kind: StorageFailureKind.read),
          l10n,
        ),
      ),
      findsOneWidget,
    );
    expect(repo.calls, 1);

    await tester.pump(const Duration(seconds: 1));
    expect(repo.calls, 1);

    repo.error = null;
    await tester.tap(find.text(l10n.actionRetry));
    await tester.pumpAndSettle();
    expect(repo.calls, 2);
    expect(find.text('alpha_pkg'), findsOneWidget);
  });

  testWidgets('long license text expands, wraps and scrolls at 200 %', (
    WidgetTester tester,
  ) async {
    const String longText =
        'Permission is hereby granted, free of charge, to any person obtaining '
        'a copy of this software and associated documentation files, to deal '
        'in the Software without restriction, including without limitation the '
        'rights to use, copy, modify, merge, publish, distribute, sublicense, '
        'and/or sell copies of the Software, subject to the following '
        'conditions.';
    final _FakeLicenseRepository repo = _FakeLicenseRepository(
      entries: <AppLicenseEntry>[_license('long_package', longText)],
    );
    await pumpTestApp(
      tester,
      const OpenSourceLicensesScreen(),
      overrides: <Override>[
        appLicenseRepositoryProvider.overrideWithValue(repo),
      ],
      textScale: 2,
      surfaceSize: const Size(320, 568),
    );
    await tester.pumpAndSettle();
    expect(find.text(longText), findsNothing);
    await tester.tap(find.text('long_package'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text(longText));
    await tester.pumpAndSettle();
    expect(find.text(longText), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
