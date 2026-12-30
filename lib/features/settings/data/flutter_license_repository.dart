import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;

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
      entries.add(await _loadAppLicense());
      entries.sort(
        (AppLicenseEntry a, AppLicenseEntry b) => a.packageLabel
            .toLowerCase()
            .compareTo(b.packageLabel.toLowerCase()),
      );
      return List<AppLicenseEntry>.unmodifiable(entries);
    } on AppFailure {
      rethrow;
    } on Exception {
      throw const StorageFailure(kind: StorageFailureKind.read);
    }
  }

  Future<AppLicenseEntry> _loadAppLicense() async {
    final String text = await rootBundle.loadString(
      'assets/licenses/GPL-3.0.txt',
    );
    final List<AppLicenseParagraph> paragraphs = text
        .trim()
        .split(RegExp(r'\n\s*\n'))
        .map(
          (String paragraph) =>
              AppLicenseParagraph(text: paragraph.replaceAll('\r\n', '\n')),
        )
        .toList(growable: false);
    return AppLicenseEntry(
      packages: const <String>['Saldovo'],
      paragraphs: List<AppLicenseParagraph>.unmodifiable(paragraphs),
    );
  }
}
