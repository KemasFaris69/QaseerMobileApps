import 'dart:typed_data';

import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;

import '../../../core/constants/status.dart';
import '../../../core/utils/formatters.dart';
import '../../orders/domain/order_models.dart';
import '../domain/cashier_repository.dart';

/// Struk 80 mm (FR-PAY-06): outlet, nomor pesanan, kasir, meja, item, service, pajak, total, metode bayar, waktu.
Future<Uint8List> buildReceiptPdf({required OutletSettings outlet, required Order order, required Payment payment}) {
  final doc = pw.Document(title: 'Struk ${order.code}', author: outlet.outletName);
  const small = pw.TextStyle(fontSize: 8);
  pw.Widget row(String label, String value, {bool bold = false}) => pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 1),
        child: pw.Row(children: [
          pw.Expanded(child: pw.Text(label, style: bold ? pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold) : small)),
          pw.Text(value, style: bold ? pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold) : small),
        ]),
      );
  pw.Widget divider() => pw.Padding(padding: const pw.EdgeInsets.symmetric(vertical: 4), child: pw.Divider(thickness: 0.5, borderStyle: pw.BorderStyle.dashed));

  doc.addPage(pw.Page(
    pageFormat: PdfPageFormat.roll80.copyWith(marginLeft: 12, marginRight: 12, marginTop: 12, marginBottom: 12),
    build: (context) => pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.stretch,
      children: [
        pw.Text(outlet.outletName, textAlign: pw.TextAlign.center, style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
        if (outlet.address.isNotEmpty) pw.Text(outlet.address, textAlign: pw.TextAlign.center, style: small),
        if (outlet.phone.isNotEmpty) pw.Text('Telp ${outlet.phone}', textAlign: pw.TextAlign.center, style: small),
        divider(),
        row('No. pesanan', order.code),
        row('No. bayar', payment.code),
        row('Waktu', dateTime(payment.createdAt)),
        row('Kasir', payment.cashier),
        row(order.tableNumber != null ? 'Meja' : 'Pelanggan', order.tableNumber ?? (order.customerName.isEmpty ? 'Takeaway' : order.customerName)),
        divider(),
        for (final item in order.activeItems) ...[
          pw.Text(item.name, style: small),
          row('  ${item.qty} x ${rp(item.unitPrice)}', rp(item.total)),
        ],
        divider(),
        row('Subtotal', rp(order.subtotal)),
        row('Service', rp(order.service)),
        row('Pajak', rp(order.tax)),
        row('TOTAL', rp(order.total), bold: true),
        divider(),
        row('Metode', paymentMethodLabels[payment.method] ?? payment.method),
        if (payment.method == 'CASH') ...[
          row('Dibayar', rp(payment.paidAmount)),
          row('Kembalian', rp(payment.changeAmount)),
        ],
        if (payment.reference.isNotEmpty) row('Referensi', payment.reference),
        pw.SizedBox(height: 8),
        pw.Text('Terima kasih atas kunjungan Anda', textAlign: pw.TextAlign.center, style: small),
      ],
    ),
  ));
  return doc.save();
}
