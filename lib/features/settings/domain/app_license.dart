import 'package:freezed_annotation/freezed_annotation.dart';

part 'app_license.freezed.dart';

@freezed
abstract class AppLicenseParagraph with _$AppLicenseParagraph {
  const factory AppLicenseParagraph({required String text}) =
      _AppLicenseParagraph;
}

@freezed
abstract class AppLicenseEntry with _$AppLicenseEntry {
  const factory AppLicenseEntry({
    required List<String> packages,
    required List<AppLicenseParagraph> paragraphs,
  }) = _AppLicenseEntry;

  const AppLicenseEntry._();

  String get packageLabel {
    if (packages.isEmpty) {
      return '—';
    }
    return packages.join(', ');
  }

  String get text {
    return paragraphs
        .map((AppLicenseParagraph paragraph) => paragraph.text.trim())
        .where((String paragraph) => paragraph.isNotEmpty)
        .join('\n\n');
  }

  String get summary {
    final String normalized = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (normalized.length <= 96) {
      return normalized.isEmpty ? '—' : normalized;
    }
    return '${normalized.substring(0, 95).trimRight()}…';
  }
}

abstract interface class AppLicenseRepository {
  Future<List<AppLicenseEntry>> loadLicenses();
}
