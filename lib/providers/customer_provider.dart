import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/services/notification_service.dart';
import '../models/customer_model.dart';
import '../repositories/customer_repository.dart';

final customerRepositoryProvider = Provider<CustomerRepository>((ref) {
  return CustomerRepository();
});

enum CustomerListStatus { initial, loading, loaded, error }

class CustomerListState {
  final CustomerListStatus status;
  final List<CustomerModel> customers;
  final String? error;

  const CustomerListState({
    this.status = CustomerListStatus.initial,
    this.customers = const [],
    this.error,
  });

  CustomerListState copyWith({
    CustomerListStatus? status,
    List<CustomerModel>? customers,
    String? error,
  }) =>
      CustomerListState(
        status: status ?? this.status,
        customers: customers ?? this.customers,
        error: error,
      );
}

class CustomerNotifier extends StateNotifier<CustomerListState> {
  final CustomerRepository _repository;

  CustomerNotifier(this._repository) : super(const CustomerListState());

  void loadAllCustomers() {
    state = state.copyWith(status: CustomerListStatus.loading);
    _repository.getCustomers().listen(
      (customers) {
        state = state.copyWith(
          status: CustomerListStatus.loaded,
          customers: customers,
        );
      },
      onError: (error) {
        state = state.copyWith(
          status: CustomerListStatus.error,
          error: error.toString(),
        );
      },
    );
  }

  void loadCustomersBySales(String salesId) {
    state = state.copyWith(status: CustomerListStatus.loading);
    _repository.getCustomersBySales(salesId).listen(
      (customers) {
        state = state.copyWith(
          status: CustomerListStatus.loaded,
          customers: customers,
        );
      },
      onError: (error) {
        state = state.copyWith(
          status: CustomerListStatus.error,
          error: error.toString(),
        );
      },
    );
  }

  Future<CustomerModel> addCustomer(CustomerModel customer) async {
    final added = await _repository.addCustomer(customer);
    await NotificationService.notifyAllCEOs(
      title: 'New customer added',
      body: '${customer.name} was added as a new customer.',
      type: 'customer_added',
    );
    return added;
  }

  Future<void> updateCustomer(CustomerModel customer) async {
    await _repository.updateCustomer(customer);
  }

  Future<void> deleteCustomer(String id) async {
    await _repository.deleteCustomer(id);
  }

  Future<List<CustomerModel>> searchCustomers(String query) async {
    return _repository.searchCustomers(query);
  }
}

final customerProvider =
    StateNotifierProvider<CustomerNotifier, CustomerListState>((ref) {
  return CustomerNotifier(ref.read(customerRepositoryProvider));
});

final customerDetailProvider = StreamProvider.family<CustomerModel, String>(
  (ref, id) {
    final repo = ref.read(customerRepositoryProvider);
    return repo.getCustomerByIdStream(id);
  },
);
