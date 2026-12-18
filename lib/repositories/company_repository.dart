import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/config/firebase_config.dart';

class CompanyRepository {
  final FirebaseFirestore _firestore;

  CompanyRepository({FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance;

  Stream<Map<String, dynamic>?> companyConfigStream() {
    return _firestore
        .collection(FirebaseConfig.companyConfigCollection)
        .doc(FirebaseConfig.companyConfigDoc)
        .snapshots()
        .map((snap) => snap.exists ? snap.data() : null);
  }

  Future<void> setCompanyLocation(double latitude, double longitude) async {
    await _firestore
        .collection(FirebaseConfig.companyConfigCollection)
        .doc(FirebaseConfig.companyConfigDoc)
        .set({'latitude': latitude, 'longitude': longitude},
            SetOptions(merge: true));
  }

  Future<Map<String, dynamic>?> getCompanyConfig() async {
    final doc = await _firestore
        .collection(FirebaseConfig.companyConfigCollection)
        .doc(FirebaseConfig.companyConfigDoc)
        .get();
    if (!doc.exists) return null;
    final data = doc.data();
    if (data is Map<String, dynamic>) return data;
    return null;
  }
}
