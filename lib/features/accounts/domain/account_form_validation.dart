/// Parses a German-style amount input into integer cents.
///
/// Accepts comma or dot as decimal separator, optional thousands separators,
/// spaces/NBSP and a trailing euro sign. Returns null for unparseable input or
/// more than two fractional digits. Never uses floating point arithmetic.
int? parseAccountAmountToCents(String input) {
  String text = input.trim().replaceAll(RegExp(r'[\s\u00A0\u202F€]'), '');
  if (text.isEmpty) {
    return null;
  }
  if (text.startsWith('+')) {
    text = text.substring(1);
  }
  if (!RegExp(r'^[0-9.,]+$').hasMatch(text)) {
    return null;
  }

  final int lastComma = text.lastIndexOf(',');
  final int lastDot = text.lastIndexOf('.');
  int? decimalIndex;
  if (lastComma >= 0 && lastDot >= 0) {
    decimalIndex = lastComma > lastDot ? lastComma : lastDot;
  } else if (lastComma >= 0) {
    if (text.indexOf(',') != lastComma) {
      return null;
    }
    final String after = text.substring(lastComma + 1);
    if (after.length <= 2) {
      decimalIndex = lastComma;
    } else {
      return null;
    }
  } else if (lastDot >= 0) {
    final int firstDot = text.indexOf('.');
    if (firstDot != lastDot) {
      // Multiple dots can only be thousands grouping.
      final List<String> groups = text.split('.');
      if (groups.first.isEmpty || groups.first.length > 3) {
        return null;
      }
      for (final String group in groups.skip(1)) {
        if (group.length != 3) {
          return null;
        }
      }
      decimalIndex = null;
    } else {
      final String after = text.substring(lastDot + 1);
      decimalIndex = after.length <= 2 ? lastDot : null;
      if (decimalIndex == null) {
        if (after.length != 3 ||
            lastDot == 0 ||
            lastDot > 3 ||
            !RegExp(r'^\d+$').hasMatch(after)) {
          return null;
        }
      }
    }
  }

  String integerPart;
  String fractionPart;
  if (decimalIndex != null) {
    integerPart = text.substring(0, decimalIndex);
    fractionPart = text.substring(decimalIndex + 1);
    final String separator = text[decimalIndex];
    final String other = separator == ',' ? '.' : ',';
    integerPart = integerPart.replaceAll(other, '');
    if (fractionPart.contains(separator) || fractionPart.contains(other)) {
      return null;
    }
    if (fractionPart.isEmpty || fractionPart.length > 2) {
      return null;
    }
  } else {
    integerPart = text.replaceAll(RegExp(r'[.,]'), '');
    fractionPart = '';
  }
  if (integerPart.isEmpty) {
    integerPart = '0';
  }
  final String normalizedInteger = integerPart.replaceAll(
    RegExp(r'[^0-9]'),
    '',
  );
  if (normalizedInteger.isEmpty ||
      !RegExp(r'^[0-9]+$').hasMatch(integerPart) ||
      !RegExp(r'^[0-9]*$').hasMatch(fractionPart)) {
    return null;
  }
  final int? euros = int.tryParse(normalizedInteger);
  if (euros == null) {
    return null;
  }
  final String centsText = fractionPart.padRight(2, '0');
  final int? cents = int.tryParse(centsText);
  if (cents == null) {
    return null;
  }
  if (euros > (0x7fffffffffffffff - cents) ~/ 100) {
    return null;
  }
  return euros * 100 + cents;
}

/// Formats absolute cents into an editable amount string using a decimal
/// comma, e.g. `1234,56`.
String formatAccountAmountInput(int cents) {
  final int absolute = cents.abs();
  final int euros = absolute ~/ 100;
  final int centPart = absolute % 100;
  return '$euros,${centPart.toString().padLeft(2, '0')}';
}
