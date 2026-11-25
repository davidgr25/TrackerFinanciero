import 'package:flutter/services.dart';

class CurrencyAmountInputFormatter extends TextInputFormatter {
  const CurrencyAmountInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (!newValue.composing.isCollapsed) return newValue;

    final oldCursor = newValue.selection.extentOffset.clamp(
      0,
      newValue.text.length,
    );
    final logicalCursor = _logicalLength(newValue.text.substring(0, oldCursor));
    final raw = newValue.text
        .replaceAll(',', '')
        .replaceAll(RegExp(r'[^0-9.]'), '');
    if (raw.isEmpty) {
      return const TextEditingValue(
        text: '',
        selection: TextSelection.collapsed(offset: 0),
      );
    }

    final decimalIndex = raw.indexOf('.');
    final hasDecimal = decimalIndex >= 0;
    var integerPart = hasDecimal ? raw.substring(0, decimalIndex) : raw;
    final fractionalDigits = hasDecimal
        ? raw.substring(decimalIndex + 1).replaceAll('.', '')
        : '';
    final fractionalPart = fractionalDigits.length > 2
        ? fractionalDigits.substring(0, 2)
        : fractionalDigits;

    integerPart = integerPart.replaceFirst(RegExp(r'^0+(?=\d)'), '');
    if (integerPart.isEmpty) integerPart = '0';
    final groupedInteger = integerPart.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (_) => ',',
    );
    final formatted = hasDecimal
        ? '$groupedInteger.$fractionalPart'
        : groupedInteger;
    final cursor = _cursorOffset(formatted, logicalCursor);

    return TextEditingValue(
      text: formatted,
      selection: TextSelection.collapsed(offset: cursor),
    );
  }

  static int _logicalLength(String text) =>
      text.replaceAll(RegExp(r'[^0-9.]'), '').length;

  static int _cursorOffset(String formatted, int logicalCursor) {
    if (logicalCursor <= 0) return 0;
    var logicalPosition = 0;
    for (var index = 0; index < formatted.length; index++) {
      if (formatted[index] == ',') continue;
      logicalPosition++;
      if (logicalPosition >= logicalCursor) return index + 1;
    }
    return formatted.length;
  }
}

double? parseCurrencyAmount(String text) {
  final normalized = text.trim().replaceAll(',', '');
  if (normalized.isEmpty) return null;
  final amount = double.tryParse(normalized);
  return amount != null && amount.isFinite ? amount : null;
}

String? validateTransactionAmounts({
  required String amountText,
  required String grossAmountText,
  required bool isIncome,
  required bool isNetAmount,
}) {
  final amount = parseCurrencyAmount(amountText);
  if (amount == null || amount <= 0) {
    return 'Ingresa un monto válido mayor a 0';
  }

  if (isIncome && !isNetAmount) {
    final grossAmount = parseCurrencyAmount(grossAmountText);
    if (grossAmount == null || grossAmount < amount) {
      return 'Ingresa un total bruto válido mayor o igual al monto neto';
    }
  }
  return null;
}
