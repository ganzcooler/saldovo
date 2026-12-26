import 'dart:convert';

/// Selectable CSV text encodings. Windows-1252 is the real WHATWG decoder
/// (0x80 = €), not strict Latin-1.
enum CsvEncoding { utf8, windows1252, utf16Le, utf16Be }

extension CsvEncodingLabel on CsvEncoding {
  String get label => switch (this) {
    CsvEncoding.utf8 => 'UTF-8',
    CsvEncoding.windows1252 => 'Windows-1252',
    CsvEncoding.utf16Le => 'UTF-16 LE',
    CsvEncoding.utf16Be => 'UTF-16 BE',
  };
}

/// Result of decoding CSV bytes, including whether the user must explicitly
/// pick an encoding before continuing.
class CsvDecodingResult {
  const CsvDecodingResult({
    required this.encoding,
    required this.text,
    required this.hadBom,
    required this.requiresExplicitChoice,
    this.issueCode,
  });

  final CsvEncoding encoding;
  final String text;
  final bool hadBom;
  final bool requiresExplicitChoice;
  final String? issueCode;
}

const Map<int, int> _windows1252Special = <int, int>{
  0x80: 0x20AC, // €
  0x82: 0x201A,
  0x83: 0x0192,
  0x84: 0x201E,
  0x85: 0x2026,
  0x86: 0x2020,
  0x87: 0x2021,
  0x88: 0x02C6,
  0x89: 0x2030,
  0x8A: 0x0160,
  0x8B: 0x2039,
  0x8C: 0x0152,
  0x8E: 0x017D,
  0x91: 0x2018,
  0x92: 0x2019,
  0x93: 0x201C,
  0x94: 0x201D,
  0x95: 0x2022,
  0x96: 0x2013,
  0x97: 0x2014,
  0x98: 0x02DC,
  0x99: 0x2122,
  0x9A: 0x0161,
  0x9B: 0x203A,
  0x9C: 0x0153,
  0x9E: 0x017E,
  0x9F: 0x0178,
};

String decodeWindows1252(List<int> bytes) {
  final StringBuffer buffer = StringBuffer();
  for (final int byte in bytes) {
    buffer.writeCharCode(_windows1252Special[byte] ?? byte);
  }
  return buffer.toString();
}

List<int> _utf16CodeUnits(List<int> bytes, {required bool littleEndian}) {
  final List<int> units = <int>[];
  int index = 0;
  while (index + 1 < bytes.length) {
    final int first = bytes[index];
    final int second = bytes[index + 1];
    units.add(littleEndian ? first | (second << 8) : (first << 8) | second);
    index += 2;
  }
  if (index < bytes.length) {
    units.add(0xFFFD);
  }
  return units;
}

String _decodeUtf16(List<int> bytes, {required bool littleEndian}) {
  String text = String.fromCharCodes(
    _utf16CodeUnits(bytes, littleEndian: littleEndian),
  );
  // A matching BOM may remain after decoding the payload; strip it.
  if (text.startsWith('\uFEFF')) {
    text = text.substring(1);
  }
  return text;
}

bool _looksLikeUtf16WithoutBom(List<int> bytes) {
  if (bytes.length < 4 || bytes.length.isOdd) {
    return false;
  }
  final int sample = bytes.length > 64 ? 64 : bytes.length;
  int zeroEven = 0;
  int zeroOdd = 0;
  for (int i = 0; i < sample; i++) {
    if (bytes[i] == 0) {
      if (i.isEven) {
        zeroEven++;
      } else {
        zeroOdd++;
      }
    }
  }
  final int pairs = sample ~/ 2;
  return zeroEven > pairs * 0.3 || zeroOdd > pairs * 0.3;
}

CsvDecodingResult _decodeWithEncoding(
  List<int> payload,
  CsvEncoding encoding, {
  required bool hadBom,
}) {
  switch (encoding) {
    case CsvEncoding.utf8:
      try {
        final String text = utf8.decode(payload, allowMalformed: false);
        final bool replacement = text.contains('\uFFFD');
        return CsvDecodingResult(
          encoding: encoding,
          text: text,
          hadBom: hadBom,
          requiresExplicitChoice: replacement,
          issueCode: replacement ? 'encodingReplacementCharacters' : null,
        );
      } on FormatException {
        final String text = utf8.decode(payload, allowMalformed: true);
        return CsvDecodingResult(
          encoding: encoding,
          text: text,
          hadBom: hadBom,
          requiresExplicitChoice: true,
          issueCode: 'encodingInvalidUtf8',
        );
      }
    case CsvEncoding.windows1252:
      return CsvDecodingResult(
        encoding: encoding,
        text: decodeWindows1252(payload),
        hadBom: hadBom,
        requiresExplicitChoice: false,
      );
    case CsvEncoding.utf16Le:
    case CsvEncoding.utf16Be:
      final String text = _decodeUtf16(
        payload,
        littleEndian: encoding == CsvEncoding.utf16Le,
      );
      final bool replacement = text.contains('\uFFFD');
      return CsvDecodingResult(
        encoding: encoding,
        text: text,
        hadBom: hadBom,
        requiresExplicitChoice: replacement,
        issueCode: replacement ? 'encodingReplacementCharacters' : null,
      );
  }
}

/// Detects and decodes CSV bytes.
///
/// Order: BOMs, strict UTF-8, Windows-1252 fallback. UTF-16 without BOM,
/// malformed overrides and replacement characters require an explicit choice;
/// mojibake is never auto-repaired.
CsvDecodingResult decodeCsvBytes(
  List<int> bytes, {
  CsvEncoding? encodingOverride,
}) {
  if (encodingOverride != null) {
    int offset = 0;
    bool hadBom = false;
    switch (encodingOverride) {
      case CsvEncoding.utf8:
        if (bytes.length >= 3 &&
            bytes[0] == 0xEF &&
            bytes[1] == 0xBB &&
            bytes[2] == 0xBF) {
          offset = 3;
          hadBom = true;
        }
      case CsvEncoding.utf16Le:
        if (bytes.length >= 2 && bytes[0] == 0xFF && bytes[1] == 0xFE) {
          offset = 2;
          hadBom = true;
        }
      case CsvEncoding.utf16Be:
        if (bytes.length >= 2 && bytes[0] == 0xFE && bytes[1] == 0xFF) {
          offset = 2;
          hadBom = true;
        }
      case CsvEncoding.windows1252:
        break;
    }
    return _decodeWithEncoding(
      bytes.sublist(offset),
      encodingOverride,
      hadBom: hadBom,
    );
  }

  if (bytes.length >= 3 &&
      bytes[0] == 0xEF &&
      bytes[1] == 0xBB &&
      bytes[2] == 0xBF) {
    return _decodeWithEncoding(
      bytes.sublist(3),
      CsvEncoding.utf8,
      hadBom: true,
    );
  }
  if (bytes.length >= 2 && bytes[0] == 0xFE && bytes[1] == 0xFF) {
    return _decodeWithEncoding(
      bytes.sublist(2),
      CsvEncoding.utf16Be,
      hadBom: true,
    );
  }
  if (bytes.length >= 2 && bytes[0] == 0xFF && bytes[1] == 0xFE) {
    return _decodeWithEncoding(
      bytes.sublist(2),
      CsvEncoding.utf16Le,
      hadBom: true,
    );
  }

  if (_looksLikeUtf16WithoutBom(bytes)) {
    return const CsvDecodingResult(
      encoding: CsvEncoding.utf8,
      text: '',
      hadBom: false,
      requiresExplicitChoice: true,
      issueCode: 'encodingUtf16WithoutBom',
    );
  }

  try {
    final String text = utf8.decode(bytes, allowMalformed: false);
    if (text.contains('\uFFFD')) {
      return CsvDecodingResult(
        encoding: CsvEncoding.utf8,
        text: text,
        hadBom: false,
        requiresExplicitChoice: true,
        issueCode: 'encodingReplacementCharacters',
      );
    }
    return CsvDecodingResult(
      encoding: CsvEncoding.utf8,
      text: text,
      hadBom: false,
      requiresExplicitChoice: false,
    );
  } on FormatException {
    return _decodeWithEncoding(bytes, CsvEncoding.windows1252, hadBom: false);
  }
}
