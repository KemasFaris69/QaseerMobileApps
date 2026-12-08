import 'package:flutter/material.dart';

import '../constants/status.dart';
import '../theme/app_colors.dart';

/// Status selalu ditampilkan dengan teks + warna + titik, tidak hanya warna.
class StatusBadge extends StatelessWidget {
  const StatusBadge({super.key, required this.label, required this.tone});

  /// Dari kode status API, contoh `OCCUPIED` → "Terisi".
  StatusBadge.code(String code, {super.key})
      : label = statusLabel(code),
        tone = statusTone(code);

  final String label;
  final StatusTone tone;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 22,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(color: tone.background, borderRadius: BorderRadius.circular(999)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: tone.foreground, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: tone.foreground)),
        ],
      ),
    );
  }
}
