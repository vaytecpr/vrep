import 'package:flutter/services.dart';

class PhoneInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
      TextEditingValue oldValue, TextEditingValue newValue) {
    final text = newValue.text;

    if (text.isEmpty) return newValue;

    // Extraemos solo los números para evitar duplicados o caracteres inválidos
    final digits = text.replaceAll(RegExp(r'\D'), '');
    final buffer = StringBuffer();

    // Aplicamos la máscara (###) ###-#### paso a paso
    for (int i = 0; i < digits.length; i++) {
      if (i == 0) buffer.write('(');
      if (i == 3) buffer.write(') ');
      if (i == 6) buffer.write('-');
      if (i >= 10) break; // Límite estándar de 10 dígitos
      buffer.write(digits[i]);
    }

    final String formattedText = buffer.toString();
    return TextEditingValue(
      text: formattedText,
      selection: TextSelection.collapsed(offset: formattedText.length),
    );
  }
}