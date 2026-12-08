import 'package:equatable/equatable.dart';

import '../../../core/utils/json.dart';
import '../../orders/domain/order_models.dart';

class OutletSettings extends Equatable {
  const OutletSettings({
    required this.outletName,
    this.address = '',
    this.phone = '',
    this.taxPercent = 0,
    this.servicePercent = 0,
    this.cashEnabled = true,
  });

  factory OutletSettings.fromJson(Json j) => OutletSettings(
        outletName: asText(j['outletName']),
        address: asText(j['address']),
        phone: asText(j['phone']),
        taxPercent: asDouble(j['taxPercent']),
        servicePercent: asDouble(j['servicePercent']),
        cashEnabled: (j['paymentMethods'] as Map?)?['CASH'] != false,
      );

  final String outletName;
  final String address;
  final String phone;
  final double taxPercent;
  final double servicePercent;
  final bool cashEnabled;

  @override
  List<Object?> get props => [outletName, address, phone, taxPercent, servicePercent, cashEnabled];
}

abstract class CashierRepository {
  Future<OutletSettings> getSettings();

  /// [paidAmount] wajib untuk tunai (≥ total). Mengembalikan pembayaran yang tercatat.
  Future<Payment> pay(int orderId, {required int paidAmount});

  Future<Payment> getPayment(int id);


}

/// Kembalian tunai (FR-PAY-03): `null` bila uang kurang dari total.
int? cashChange({required int paid, required int total}) => paid >= total ? paid - total : null;

/// Tombol nominal cepat: uang pas lalu pembulatan ke atas 50.000 dan 100.000 terdekat.
List<int> quickCashAmounts(int total) {
  int roundUp(int step) => ((total + step - 1) ~/ step) * step;
  return {total, roundUp(50000), roundUp(100000)}.toList()..sort();
}
