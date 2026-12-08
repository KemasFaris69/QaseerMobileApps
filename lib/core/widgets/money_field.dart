import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../utils/formatters.dart';

/// Angka bulat dari teks berformat `150.000`.
int parseMoney(String text) => int.tryParse(text.replaceAll(RegExp(r'\D'), '')) ?? 0;

/// Input nominal Rupiah: hanya angka, titik ribuan ditambahkan otomatis.
class MoneyField extends StatelessWidget {
  const MoneyField({super.key, required this.controller, required this.label, this.onChanged, this.errorText, this.validator});

  final TextEditingController controller;
  final String label;
  final ValueChanged<int>? onChanged;
  final String? errorText;
  final FormFieldValidator<String>? validator;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly, _ThousandsFormatter()],
      decoration: InputDecoration(labelText: label, prefixText: 'Rp ', errorText: errorText),
      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600),
      validator: validator,
      onChanged: (v) => onChanged?.call(parseMoney(v)),
    );
  }
}

class _ThousandsFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    if (newValue.text.isEmpty) return newValue;
    final text = number(parseMoney(newValue.text));
    return TextEditingValue(text: text, selection: TextSelection.collapsed(offset: text.length));
  }
}

/// Mengisi controller dengan nominal berformat.
void setMoney(TextEditingController controller, int value) => controller.text = number(value);
