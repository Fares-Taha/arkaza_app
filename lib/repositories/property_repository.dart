import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/config/firebase_config.dart';
import '../core/services/hive_service.dart';
import '../core/constants/app_constants.dart';
import '../models/property_model.dart';

class PropertyRepository {
  final FirebaseFirestore _firestore;

  PropertyRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  Stream<List<PropertyModel>> getProperties() {
    return _firestore
        .collection(FirebaseConfig.propertiesCollection)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      final properties = snapshot.docs.map((doc) {
        final data =
            Map<String, dynamic>.from(doc.data() as Map<String, dynamic>);
        data['id'] = doc.id;
        return PropertyModel.fromJson(data);
      }).toList();
      _cacheProperties(properties);
      return properties;
    });
  }

  Future<List<PropertyModel>> getPropertiesOnce() async {
    try {
      final snapshot = await _firestore
          .collection(FirebaseConfig.propertiesCollection)
          .orderBy('createdAt', descending: true)
          .get();
      return snapshot.docs.map((doc) {
        final data =
            Map<String, dynamic>.from(doc.data() as Map<String, dynamic>);
        data['id'] = doc.id;
        return PropertyModel.fromJson(data);
      }).toList();
    } catch (e) {
      return _getCachedProperties();
    }
  }

  Future<PropertyModel> getPropertyById(String id) async {
    final doc = await _firestore
        .collection(FirebaseConfig.propertiesCollection)
        .doc(id)
        .get();
    if (!doc.exists) throw Exception('Property not found');
    final data = Map<String, dynamic>.from(doc.data()! as Map<String, dynamic>);
    data['id'] = doc.id;
    return PropertyModel.fromJson(data);
  }

  Stream<PropertyModel> getPropertyByIdStream(String id) {
    return _firestore
        .collection(FirebaseConfig.propertiesCollection)
        .doc(id)
        .snapshots()
        .map((doc) {
      if (!doc.exists) throw Exception('Property not found');
      final data =
          Map<String, dynamic>.from(doc.data()! as Map<String, dynamic>);
      data['id'] = doc.id;
      return PropertyModel.fromJson(data);
    });
  }

  Future<PropertyModel> addProperty(PropertyModel property) async {
    final docRef =
        _firestore.collection(FirebaseConfig.propertiesCollection).doc();
    final newProperty = property.copyWith(id: docRef.id);
    await docRef.set(newProperty.toJson());
    return newProperty;
  }

  Future<void> updateProperty(PropertyModel property) async {
    await _firestore
        .collection(FirebaseConfig.propertiesCollection)
        .doc(property.id)
        .update(property.toJson());
  }

  Future<void> deleteProperty(String id) async {
    await _firestore
        .collection(FirebaseConfig.propertiesCollection)
        .doc(id)
        .delete();
  }

  Stream<List<PropertyModel>> searchProperties(String query) {
    return _firestore
        .collection(FirebaseConfig.propertiesCollection)
        .orderBy('title')
        .startAt([query])
        .endAt(['$query\uf8ff'])
        .snapshots()
        .map((snapshot) => snapshot.docs.map((doc) {
              final data =
                  Map<String, dynamic>.from(doc.data() as Map<String, dynamic>);
              data['id'] = doc.id;
              return PropertyModel.fromJson(data);
            }).toList());
  }

  Future<List<PropertyModel>> filterProperties({
    String? status,
    double? minPrice,
    double? maxPrice,
    int? minBedrooms,
  }) async {
    Query query = _firestore.collection(FirebaseConfig.propertiesCollection);

    if (status != null) query = query.where('status', isEqualTo: status);
    if (minBedrooms != null)
      query = query.where('bedrooms', isGreaterThanOrEqualTo: minBedrooms);

    final snapshot = await query.get();
    var properties = snapshot.docs.map((doc) {
      final data =
          Map<String, dynamic>.from(doc.data() as Map<String, dynamic>);
      data['id'] = doc.id;
      return PropertyModel.fromJson(data);
    }).toList();

    if (minPrice != null) {
      properties = properties.where((p) => p.price >= minPrice!).toList();
    }
    if (maxPrice != null) {
      properties = properties.where((p) => p.price <= maxPrice!).toList();
    }

    return properties;
  }

  Future<int> getPropertyCount() async {
    final snapshot = await _firestore
        .collection(FirebaseConfig.propertiesCollection)
        .count()
        .get();
    return snapshot.count ?? 0;
  }

  void _cacheProperties(List<PropertyModel> properties) async {
    final data = properties.map((p) => p.toJson()).toList();
    await HiveService.putList(
        AppConstants.propertiesBox, 'all_properties', data);
  }

  List<PropertyModel> _getCachedProperties() {
    final data =
        HiveService.getList(AppConstants.propertiesBox, 'all_properties');
    if (data == null) return [];
    return data.map((e) => PropertyModel.fromJson(e)).toList();
  }
}
