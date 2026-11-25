import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:finanzas_app/views/transaction/transaction_amount_input.dart';

void main() {
  group('CurrencyAmountInputFormatter', () {
    const formatter = CurrencyAmountInputFormatter();

    TextEditingValue format(String text) => formatter.formatEditUpdate(
      const TextEditingValue(),
      TextEditingValue(
        text: text,
        selection: TextSelection.collapsed(offset: text.length),
      ),
    );

    test('inserta separadores de miles y conserva decimales', () {
      expect(format('1234567.89').text, '1,234,567.89');
      expect(format('1234.').text, '1,234.');
    });

    test('filtra caracteres inválidos y limita a dos decimales', () {
      expect(format('\$1a23.4567').text, '123.45');
    });

    test('permite borrar el contenido y conserva el cursor', () {
      expect(format('').text, isEmpty);
      final value = format('1234');
      expect(value.text, '1,234');
      expect(value.selection.extentOffset, value.text.length);
    });
  });

  group('validateTransactionAmounts', () {
    String? validate({
      required String amount,
      String gross = '',
      bool isIncome = false,
      bool isNetAmount = true,
    }) {
      return validateTransactionAmounts(
        amountText: amount,
        grossAmountText: gross,
        isIncome: isIncome,
        isNetAmount: isNetAmount,
      );
    }

    test('rechaza monto vacío, inválido, cero y negativo', () {
      expect(validate(amount: ''), isNotNull);
      expect(validate(amount: 'abc'), isNotNull);
      expect(validate(amount: '0'), isNotNull);
      expect(validate(amount: '-10'), isNotNull);
    });

    test('acepta monto positivo con separadores', () {
      expect(validate(amount: '1,234.50'), isNull);
    });

    test('valida el bruto solo para ingreso no neto', () {
      expect(
        validate(amount: '100', isIncome: true, isNetAmount: false),
        isNotNull,
      );
      expect(
        validate(
          amount: '100',
          gross: '99.99',
          isIncome: true,
          isNetAmount: false,
        ),
        isNotNull,
      );
      expect(
        validate(
          amount: '100',
          gross: '100',
          isIncome: true,
          isNetAmount: false,
        ),
        isNull,
      );
      expect(
        validate(amount: '100', isIncome: true, isNetAmount: true),
        isNull,
      );
    });
  });
}
