import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:saldovo/core/errors/app_failure.dart';
import 'package:saldovo/features/settings/data/flutter_license_repository.dart';
import 'package:saldovo/features/settings/domain/app_license.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(LicenseRegistry.reset);

  test(
    'loads bundled registry entries with packages and license text',
    () async {
      LicenseRegistry.reset();
      LicenseRegistry.addLicense(() {
        return Stream<LicenseEntry>.fromIterable(<LicenseEntry>[
          const LicenseEntryWithLineBreaks(<String>[
            'zeta_pkg',
          ], 'Zeta license'),
          const LicenseEntryWithLineBreaks(<String>[
            'alpha_pkg',
          ], 'Alpha license'),
        ]);
      });

      final List<AppLicenseEntry> entries =
          await const FlutterLicenseRepository().loadLicenses();

      expect(entries, hasLength(3));
      expect(entries.first.packages, <String>['alpha_pkg']);
      expect(entries.first.text, 'Alpha license');
      expect(entries.last.packages, <String>['zeta_pkg']);
      final AppLicenseEntry appEntry = entries.firstWhere(
        (AppLicenseEntry entry) => entry.packages.contains('Saldovo'),
      );
      expect(appEntry.text, contains('GNU GENERAL PUBLIC LICENSE'));
      expect(appEntry.text, contains('Version 3'));
    },
  );

  test('maps registry stream failures to StorageFailure(kind: read)', () async {
    LicenseRegistry.reset();
    LicenseRegistry.addLicense(() {
      return Stream<LicenseEntry>.error(StateError('registry broken'));
    });

    await expectLater(
      const FlutterLicenseRepository().loadLicenses(),
      throwsA(
        isA<StorageFailure>().having(
          (StorageFailure failure) => failure.kind,
          'kind',
          StorageFailureKind.read,
        ),
      ),
    );
  });
}
