import '../../../core/network/api_client.dart';
import '../../orders/domain/order_models.dart';
import '../domain/cashier_repository.dart';

class RemoteCashierRepository implements CashierRepository {
  RemoteCashierRepository(this._api);

  final ApiClient _api;

  @override
  Future<OutletSettings> getSettings() async => OutletSettings.fromJson(await _api.get('/settings'));

  @override
  Future<Payment> pay(int orderId, {required int paidAmount}) async {
    final data = await _api.post('/orders/$orderId/payments', {
      'method': 'CASH',
      'paidAmount': paidAmount,
    });
    return Payment.fromJson(data['payment']);
  }

  @override
  Future<Payment> getPayment(int id) async => Payment.fromJson(await _api.get('/payments/$id'));

}
