import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:printing/printing.dart';

import '../../../core/services/file_service.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/data_view.dart';
import '../../orders/domain/order_models.dart';
import '../../orders/domain/orders_repository.dart';
import '../data/receipt_pdf.dart';
import '../domain/cashier_repository.dart';

typedef _Receipt = ({Payment payment, Order order, Uint8List pdf});

/// Struk digital: pratinjau, simpan ke perangkat, dan bagikan (FR-PAY-06, S-07).
class ReceiptPage extends StatefulWidget {
  const ReceiptPage({super.key, required this.paymentId, this.justPaid = false});

  final int paymentId;

  /// Dibuka langsung setelah bayar: tampilkan pesan sukses dan tombol Selesai.
  final bool justPaid;

  @override
  State<ReceiptPage> createState() => _ReceiptPageState();
}

class _ReceiptPageState extends State<ReceiptPage> {
  late final DataCubit<_Receipt> _cubit;

  @override
  void initState() {
    super.initState();
    final cashier = context.read<CashierRepository>();
    final orders = context.read<OrdersRepository>();
    _cubit = DataCubit(() async {
      final payment = await cashier.getPayment(widget.paymentId);
      final (order, outlet) = await (orders.getOrder(payment.orderId), cashier.getSettings()).wait;
      return (payment: payment, order: order, pdf: await buildReceiptPdf(outlet: outlet, order: order, payment: payment));
    });
  }

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  String _filename(Payment p) => 'struk-${p.code}.pdf';

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _cubit,
      child: BlocBuilder<DataCubit<_Receipt>, DataState<_Receipt>>(
        builder: (context, state) {
          final data = state.data;
          return Scaffold(
            appBar: AppBar(
              title: const Text('Struk'),
              actions: [
                if (data != null) ...[
                  IconButton(
                    tooltip: 'Simpan ke perangkat',
                    icon: const Icon(Icons.download_outlined),
                    onPressed: () => runAction(context, () async {
                      final path = await saveFile(data.pdf, _filename(data.payment));
                      if (context.mounted) showMessage(context, 'Struk disimpan di $path');
                    }),
                  ),
                  IconButton(
                    tooltip: 'Bagikan struk',
                    icon: const Icon(Icons.share_outlined),
                    onPressed: () => sharePdf(data.pdf, _filename(data.payment)),
                  ),
                ],
              ],
            ),
            body: DataBuilder<_Receipt>(
              builder: (context, data) => ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                children: [
                  if (widget.justPaid)
                    AppCard(
                      color: StatusTone.success.background,
                      child: Column(children: [
                        Icon(Icons.check_circle, size: 48, color: StatusTone.success.foreground),
                        const SizedBox(height: 8),
                        Text('Pembayaran Berhasil', style: displayStyle(24)),
                        const SizedBox(height: 4),
                        Text('${data.order.place} · ${rp(data.payment.amount)}', style: const TextStyle(color: AppColors.ink700)),
                        if (data.payment.changeAmount > 0)
                          Text('Kembalian ${rp(data.payment.changeAmount)}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                      ]),
                    ),
                  const SizedBox(height: 12),
                  SizedBox(
                    height: 560,
                    child: PdfPreview(
                      build: (_) => data.pdf,
                      useActions: false,
                      canChangeOrientation: false,
                      canChangePageFormat: false,
                      canDebug: false,
                      pdfFileName: _filename(data.payment),
                    ),
                  ),
                ],
              ),
            ),
            bottomNavigationBar: widget.justPaid && data != null
                ? SafeArea(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                      child: FilledButton(onPressed: () => context.go('/'), child: const Text('Selesai')),
                    ),
                  )
                : null,
          );
        },
      ),
    );
  }
}
