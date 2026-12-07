import 'dart:math' as math;
import 'package:flutter/services.dart';
import 'currency_utils.dart';

/// Live [TextInputFormatter] that inserts `,` thousands separators as the user
/// types monetary amounts manually, respecting each currency's decimal rules.
///
/// - Zero-decimal currencies (`IQD`, `JPY`): `1000000` -> `1,000,000` (decimals ignored).
/// - Two-decimal currencies (`USD`, `EUR`, `GBP`, etc.): `12500.5` -> `12,500.5` (up to 2 decimals).
class CurrencyInputFormatter extends TextInputFormatter {
  final String currency;
  final int maxIntegerDigits;

  const CurrencyInputFormatter({
    required this.currency,
    this.maxIntegerDigits = 14,
  });

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final allowDecimals = !CurrencyUtils.isZeroDecimal(currency);
    final rawText = newValue.text;

    if (rawText.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }

    // Handle backspacing a comma cleanly by deleting the digit right before it.
    var effectiveText = rawText;
    var effectiveCursor = newValue.selection.extentOffset.clamp(0, rawText.length);
    if (oldValue.text.length == rawText.length + 1 &&
        oldValue.selection.isCollapsed &&
        newValue.selection.isCollapsed &&
        oldValue.selection.extentOffset > 0 &&
        oldValue.selection.extentOffset <= oldValue.text.length &&
        oldValue.text[oldValue.selection.extentOffset - 1] == ',') {
      final delIdx = effectiveCursor - 1;
      if (delIdx >= 0 && delIdx < effectiveText.length) {
        effectiveText =
            effectiveText.substring(0, delIdx) + effectiveText.substring(delIdx + 1);
        effectiveCursor = delIdx;
      }
    }

    // Count significant characters (digits and allowed first dot) before cursor.
    int sigBeforeCursor = 0;
    bool seenDotBeforeCursor = false;
    for (int i = 0; i < effectiveCursor && i < effectiveText.length; i++) {
      final ch = effectiveText[i];
      if (_isAsciiDigit(ch)) {
        sigBeforeCursor++;
      } else if (allowDecimals && ch == '.' && !seenDotBeforeCursor) {
        seenDotBeforeCursor = true;
        sigBeforeCursor++;
      }
    }

    // Strip disallowed characters and keep at most one decimal point.
    final sigBuffer = StringBuffer();
    bool hasDot = false;
    for (int i = 0; i < effectiveText.length; i++) {
      final ch = effectiveText[i];
      if (_isAsciiDigit(ch)) {
        sigBuffer.write(ch);
      } else if (allowDecimals && ch == '.' && !hasDot) {
        hasDot = true;
        sigBuffer.write('.');
      }
    }

    var significant = sigBuffer.toString();
    if (significant.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }

    // Split integer and optional fractional parts.
    String intPart;
    String? fracPart;
    final dotIndex = significant.indexOf('.');
    if (dotIndex != -1) {
      intPart = significant.substring(0, dotIndex);
      fracPart = significant.substring(dotIndex + 1);
      if (fracPart.length > 2) {
        fracPart = fracPart.substring(0, 2);
      }
    } else {
      intPart = significant;
    }

    // Normalize leading zeros in the integer part (e.g. "0050" -> "50", ".5" -> "0.5").
    int droppedLeadingZeros = 0;
    if (intPart.isEmpty && dotIndex != -1) {
      intPart = '0';
      // Added synthetic '0' before '.' shifts cursor after '0' if before dot.
      if (sigBeforeCursor == 0 && effectiveCursor > 0) {
        sigBeforeCursor = 1;
      } else if (sigBeforeCursor > 0) {
        sigBeforeCursor += 1;
      }
    } else if (intPart.length > 1 && intPart.startsWith('0')) {
      final trimmed = intPart.replaceFirst(RegExp(r'^0+'), '');
      final normalized = trimmed.isEmpty ? '0' : trimmed;
      droppedLeadingZeros = intPart.length - normalized.length;
      intPart = normalized;
    }

    if (intPart.length > maxIntegerDigits) {
      intPart = intPart.substring(0, maxIntegerDigits);
    }

    final formattedInt = intPart.replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (Match m) => '${m[1]},',
    );

    final formatted = fracPart != null ? '$formattedInt.$fracPart' : formattedInt;

    final adjustedSigTarget =
        math.max(0, math.min(sigBeforeCursor - droppedLeadingZeros, _countSig(formatted)));

    int newOffset = 0;
    int seenSig = 0;
    while (newOffset < formatted.length && seenSig < adjustedSigTarget) {
      if (formatted[newOffset] != ',') {
        seenSig++;
      }
      newOffset++;
    }

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: newOffset),
    );
  }

  static bool _isAsciiDigit(String ch) {
    final code = ch.codeUnitAt(0);
    return code >= 48 && code <= 57;
  }

  static int _countSig(String text) {
    int count = 0;
    for (int i = 0; i < text.length; i++) {
      if (text[i] != ',') count++;
    }
    return count;
  }
}
