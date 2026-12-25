import 'package:flutter/foundation.dart';

import '../../../core/errors/app_failure.dart';
import '../domain/app_license.dart';

/// Reads the offline license notices bundled with the Flutter app and its
/// package dependencies.
class FlutterLicenseRepository implements AppLicenseRepository {
  const FlutterLicenseRepository();

  @override
  Future<List<AppLicenseEntry>> loadLicenses() async {
    try {
      final List<AppLicenseEntry> entries = <AppLicenseEntry>[];
      await for (final LicenseEntry entry in LicenseRegistry.licenses) {
        final List<AppLicenseParagraph> paragraphs = <AppLicenseParagraph>[
          for (final LicenseParagraph paragraph in entry.paragraphs)
            AppLicenseParagraph(text: paragraph.text),
        ];
        final AppLicenseEntry appEntry = AppLicenseEntry(
          packages: List<String>.unmodifiable(entry.packages),
          paragraphs: List<AppLicenseParagraph>.unmodifiable(paragraphs),
        );
        if (appEntry.text.isEmpty) {
          continue;
        }
        entries.add(appEntry);
      }
      entries.sort(
        (AppLicenseEntry a, AppLicenseEntry b) => a.packageLabel
            .toLowerCase()
            .compareTo(b.packageLabel.toLowerCase()),
      );
      return List<AppLicenseEntry>.unmodifiable(entries);
    } on AppFailure {
      rethrow;
    } on Object {
      throw const StorageFailure(kind: StorageFailureKind.read);
    }
  }
}
