import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/config/firebase_config.dart';
import '../core/services/hive_service.dart';
import '../core/constants/app_constants.dart';
import '../models/customer_model.dart';

class CustomerRepository {
  final FirebaseFirestore _firestore;

  CustomerRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  Stream<List<CustomerModel>> getCustomers() {
    return _firestore
        .collection(FirebaseConfig.customersCollection)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      final customers = snapshot.docs.map((doc) {
        final data =
            Map<String, dynamic>.from(doc.data() as Map<String, dynamic>);
        data['id'] = doc.id;
        return CustomerModel.fromJson(data);
      }).toList();
      _cacheCustomers(customers);
      return customers;
    });
  }

  Stream<List<CustomerModel>> getCustomersBySales(String salesId) {
    return _firestore
        .collection(FirebaseConfig.customersCollection)
        .where('salesId', isEqualTo: salesId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) {
              final data =
                  Map<String, dynamic>.from(doc.data() as Map<String, dynamic>);
              data['id'] = doc.id;
              return CustomerModel.fromJson(data);
            }).toList());
  }

  Future<CustomerModel> getCustomerById(String id) async {
    final doc = await _firestore
        .collection(FirebaseConfig.customersCollection)
        .doc(id)
        .get();
    if (!doc.exists) throw Exception('Customer not found');
    final data = Map<String, dynamic>.from(doc.data()! as Map<String, dynamic>);
    data['id'] = doc.id;
    return CustomerModel.fromJson(data);
  }

  Stream<CustomerModel> getCustomerByIdStream(String id) {
    return _firestore
        .collection(FirebaseConfig.customersCollection)
        .doc(id)
        .snapshots()
        .map((doc) {
      if (!doc.exists) throw Exception('Customer not found');
      final data =
          Map<String, dynamic>.from(doc.data()! as Map<String, dynamic>);
      data['id'] = doc.id;
      return CustomerModel.fromJson(data);
    });
  }

  Future<CustomerModel> addCustomer(CustomerModel customer) async {
    final docRef =
        _firestore.collection(FirebaseConfig.customersCollection).doc();
    final newCustomer = customer.copyWith(id: docRef.id);
    await docRef.set(newCustomer.toJson());
    return newCustomer;
  }

  Future<void> updateCustomer(CustomerModel customer) async {
    await _firestore
        .collection(FirebaseConfig.customersCollection)
        .doc(customer.id)
        .update(customer.toJson());
  }

  Future<void> deleteCustomer(String id) async {
    await _firestore
        .collection(FirebaseConfig.customersCollection)
        .doc(id)
        .delete();
  }

  Future<List<CustomerModel>> searchCustomers(String query) async {
    final snapshot = await _firestore
        .collection(FirebaseConfig.customersCollection)
        .orderBy('name')
        .startAt([query]).endAt(['$query\uf8ff']).get();
    return snapshot.docs.map((doc) {
      final data =
          Map<String, dynamic>.from(doc.data() as Map<String, dynamic>);
      data['id'] = doc.id;
      return CustomerModel.fromJson(data);
    }).toList();
  }

  Future<int> getCustomerCount() async {
    final snapshot = await _firestore
        .collection(FirebaseConfig.customersCollection)
        .count()
        .get();
    return snapshot.count ?? 0;
  }

  Future<int> getCustomerCountByStatus(String status) async {
    final snapshot = await _firestore
        .collection(FirebaseConfig.customersCollection)
        .where('status', isEqualTo: status)
        .count()
        .get();
    return snapshot.count ?? 0;
  }

  void _cacheCustomers(List<CustomerModel> customers) async {
    final data = customers.map((c) => c.toJson()).toList();
    await HiveService.putList(AppConstants.customersBox, 'all_customers', data);
  }
}
