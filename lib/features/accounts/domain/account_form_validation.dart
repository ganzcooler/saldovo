import '../../../core/domain/amount_input.dart' as amount_input;

/// Parses a German-style amount input into integer cents.
///
/// Accepts comma or dot as decimal separator, optional thousands separators,
/// spaces/NBSP and a trailing euro sign. Returns null for unparseable input or
/// more than two fractional digits. Never uses floating point arithmetic.
int? parseAccountAmountToCents(String input) =>
    amount_input.parseAmountToCents(input);

/// Formats absolute cents into an editable amount string using a decimal
/// comma, e.g. `1234,56`.
String formatAccountAmountInput(int cents) =>
    amount_input.formatAmountInput(cents);
