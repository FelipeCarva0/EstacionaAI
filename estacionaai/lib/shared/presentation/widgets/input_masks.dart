import 'package:flutter/services.dart';

String onlyDigits(String value) => value.replaceAll(RegExp(r'[^0-9]'), '');

String _applyMask(String digits, String mask) {
  final buffer = StringBuffer();
  var index = 0;

  for (var i = 0; i < mask.length && index < digits.length; i++) {
    if (mask[i] == '0') {
      buffer.write(digits[index]);
      index++;
    } else {
      buffer.write(mask[i]);
    }
  }

  return buffer.toString();
}

String formatCpf(String value) => _applyMask(onlyDigits(value), '000.000.000-00');

String formatCnpj(String value) => _applyMask(onlyDigits(value), '00.000.000/0000-00');

String formatPhone(String value) {
  final digits = onlyDigits(value);
  return _applyMask(digits, '(00) 00000-0000');
}

class MaskedTextInputFormatter extends TextInputFormatter {
  final String mask;

  MaskedTextInputFormatter({required this.mask});

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = onlyDigits(newValue.text);
    final masked = _applyMask(digits, mask);
    return TextEditingValue(
      text: masked,
      selection: TextSelection.collapsed(offset: masked.length),
    );
  }
}

class CpfInputFormatter extends MaskedTextInputFormatter {
  CpfInputFormatter() : super(mask: '000.000.000-00');
}

class CnpjInputFormatter extends MaskedTextInputFormatter {
  CnpjInputFormatter() : super(mask: '00.000.000/0000-00');
}

class PhoneInputFormatter extends MaskedTextInputFormatter {
  PhoneInputFormatter() : super(mask: '(00) 00000-0000');
}
