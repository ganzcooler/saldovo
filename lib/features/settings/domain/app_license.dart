class AppLicenseParagraph {
  const AppLicenseParagraph({required this.text, required this.indent});

  final String text;
  final int indent;
}

class AppLicenseEntry {
  const AppLicenseEntry({required this.packages, required this.paragraphs});

  final List<String> packages;
  final List<AppLicenseParagraph> paragraphs;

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
