import 'package:intl/intl.dart';

final _rupiah = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
final _number = NumberFormat.decimalPattern('id_ID');

/// Format Rupiah sesuai pedoman: `Rp 28.000`.
String rp(num value) => _rupiah.format(value);

/// Angka dengan koma desimal Indonesia: `4,2`.
String number(num value) => _number.format(value);

/// `24 Okt 2026, 14.30` dalam waktu lokal perangkat. Butuh `initializeDateFormatting('id_ID')` di main.
String dateTime(DateTime value) => DateFormat('d MMM yyyy, HH.mm', 'id_ID').format(value.toLocal());

String date(DateTime value) => DateFormat('d MMM yyyy', 'id_ID').format(value.toLocal());

/// Format tanggal untuk API: `YYYY-MM-DD`.
String apiDate(DateTime value) => DateFormat('yyyy-MM-dd').format(value);

String minutesAgo(DateTime? since) => since == null ? '-' : '${DateTime.now().difference(since).inMinutes} mnt';
