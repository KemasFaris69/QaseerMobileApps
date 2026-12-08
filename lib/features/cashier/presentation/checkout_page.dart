import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/constants/status.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/widgets/common.dart';
import '../../../core/widgets/data_view.dart';
import '../../../core/widgets/money_field.dart';
import '../../orders/domain/order_models.dart';
import '../../orders/domain/orders_repository.dart';
import '../domain/cashier_repository.dart';

typedef _CheckoutData = ({Order order, OutletSettings settings});

class CheckoutPage extends StatefulWidget {
  const CheckoutPage({super.key, required this.orderId});

  final int orderId;

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  late final CashierRepository _cashier;
  late final DataCubit<_CheckoutData> _cubit;
  final _cash = TextEditingController();
  int _paid = 0;


  @override
  void initState() {
    super.initState();
    _cashier = context.read<CashierRepository>();
    final orders = context.read<OrdersRepository>();
    _cubit = DataCubit(() async {
      final (order, settings) = await (orders.getOrder(widget.orderId), _cashier.getSettings()).wait;
      return (order: order, settings: settings);
    });
  }

  @override
  void dispose() {
    _cubit.close();
    _cash.dispose();
    super.dispose();
  }

  Future<void> _pay(Order order) async {
    await runAction(context, () async {
      final payment = await _cashier.pay(order.id, paidAmount: _paid);
      if (mounted) context.pushReplacement('/receipts/${payment.id}?done=1');
    }, success: 'Pembayaran berhasil.');
  }

  @override
  Widget build(BuildContext context) {
    return BlocProvider.value(
      value: _cubit,
      child: Scaffold(
        appBar: AppBar(title: const Text('Checkout')),
        body: DataBuilder<_CheckoutData>(
          builder: (context, data) {
            final order = data.order;
            final change = cashChange(paid: _paid, total: order.total);
            final valid = order.status == 'ACTIVE' && change != null && order.total > 0 && data.settings.cashEnabled;
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              children: [
                if (!data.settings.cashEnabled) const _Banner(text: 'Pembayaran tunai tidak aktif.'),
                if (order.status != 'ACTIVE') _Banner(text: 'Pesanan ini sudah ${statusLabel(order.status).toLowerCase()}.'),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(order.place, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                      Text('${order.code} · ${order.pax} tamu', style: const TextStyle(color: AppColors.ink600)),
                      const Divider(height: 24, color: AppColors.divider),
                      for (final item in order.activeItems) InfoRow('${item.qty}× ${item.name}', rp(item.total)),
                      const Divider(height: 24, color: AppColors.divider),
                      InfoRow('Subtotal', rp(order.subtotal)),
                      InfoRow('Service ${number(data.settings.servicePercent)}%', rp(order.service)),
                      InfoRow('Pajak ${number(data.settings.taxPercent)}%', rp(order.tax)),
                      InfoRow('Total', rp(order.total), bold: true),
                    ],
                  ),
                ),
                const SectionTitle('METODE PEMBAYARAN'),
                const AppCard(child: ListTile(leading: Icon(Icons.payments_outlined), title: Text('Tunai'))),
                const SizedBox(height: 16),
                  MoneyField(controller: _cash, label: 'Uang diterima', onChanged: (v) => setState(() => _paid = v)),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final amount in quickCashAmounts(order.total))
                        ChoiceChip(
                          label: Text(amount == order.total ? 'Uang pas' : rp(amount)),
                          selected: _paid == amount,
                          backgroundColor: AppColors.ink100,
                          onSelected: (_) => setState(() {
                            _paid = amount;
                            setMoney(_cash, amount);
                          }),
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  AppCard(
                    color: change == null ? StatusTone.warning.background : StatusTone.success.background,
                    child: InfoRow('Kembalian', change == null ? 'Uang kurang ${rp(order.total - _paid)}' : rp(change), bold: true),
                  ),
                const SizedBox(height: 24),
                BusyButton(label: 'Bayar ${rp(order.total)}', icon: Icons.check_circle_outline, onPressed: valid ? () => _pay(order) : null),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppCard(
        color: StatusTone.warning.background,
        padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
        child: Row(children: [
          Icon(
            Icons.info_outline,
            color: StatusTone.warning.foreground,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: StatusTone.warning.foreground,
              ),
            ),
          ),
        ]),
      ),
    );
  }
}
