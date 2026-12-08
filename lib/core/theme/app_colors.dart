import 'package:flutter/material.dart';

/// Token warna dari Qaseer Design System (tokens/colors.css).
abstract final class AppColors {
  static const ink900 = Color(0xFF0F0F12);
  static const ink700 = Color(0xFF3A3C43);
  static const ink600 = Color(0xFF5E616A);
  static const ink300 = Color(0xFFCDCFD5);
  static const ink100 = Color(0xFFF1F2F5);
  static const page = Color(0xFFEEF0F4);
  static const divider = Color(0xFFEDEEF1);

  /// Indikator non-teks (outline terpilih, switch, progress).
  static const accent = Color(0xFFEE6608);

  /// Isi tombol utama dan teks oranye (kontras ≥ 4,5:1).
  static const accentStrong = Color(0xFFC94C00);
  static const accentSoft = Color(0xFFFFF4EA);

  static const amber100 = Color(0xFFFFF1C9);
  static const danger = Color(0xFFD92D2D);
}

/// Pasangan latar/teks untuk StatusBadge; teks selalu ≥ 4,5:1 di atas latarnya.
enum StatusTone {
  success(Color(0xFFE2F6E7), Color(0xFF136F2F)),
  warning(Color(0xFFFFF0D1), Color(0xFF8F5100)),
  danger(Color(0xFFFFE5E5), Color(0xFFB42020)),
  info(Color(0xFFE1F0FD), Color(0xFF155E9E)),
  neutral(AppColors.ink100, AppColors.ink700);

  const StatusTone(this.background, this.foreground);
  final Color background;
  final Color foreground;
}

const cardShadow = [BoxShadow(color: Color(0x0F0F0F12), blurRadius: 12, offset: Offset(0, 2))];
