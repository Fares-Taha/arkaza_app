import 'package:cloud_firestore/cloud_firestore.dart';
import '../core/services/auth_service.dart';
import '../core/services/hive_service.dart';
import '../core/config/firebase_config.dart';
import '../core/constants/app_constants.dart';
import '../models/user_model.dart';

class AuthRepository {
  final AuthService _authService;
  final FirebaseFirestore _firestore;

  AuthRepository({
    required AuthService authService,
    FirebaseFirestore? firestore,
  })  : _authService = authService,
        _firestore = firestore ?? FirebaseFirestore.instance;

  Stream<UserModel?> get authStateChanges => _authService.authStateChanges;

  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    final user = await _authService.signInWithEmailAndPassword(
      email: email,
      password: password,
    );
    if (user == null) throw Exception('Login failed');
    return user;
  }

  Future<UserModel> register({
    required String email,
    required String password,
    required String name,
    required String phone,
    required String role,
  }) async {
    final user = await _authService.signUpWithEmailAndPassword(
      email: email,
      password: password,
      name: name,
      phone: phone,
      role: role,
    );
    if (user == null) throw Exception('Registration failed');
    return user;
  }

  Future<void> logout() async {
    await _authService.signOut();
  }

  Future<UserModel?> getCurrentUser() async {
    return _authService.getCurrentUser();
  }

  Future<void> updateUserProfile(UserModel user) async {
    await _firestore
        .collection(FirebaseConfig.usersCollection)
        .doc(user.id)
        .set(user.toJson(), SetOptions(merge: true));
    await HiveService.putMap(AppConstants.userBox, user.id, user.toJson());
  }

  Future<List<UserModel>> getAllEmployees() async {
    final snapshot = await _firestore
        .collection(FirebaseConfig.usersCollection)
        .where('role', isEqualTo: AppConstants.roleSales)
        .get();
    return snapshot.docs.map((doc) => UserModel.fromJson(doc.data())).toList();
  }

  Future<UserModel> getUserById(String uid) async {
    final doc = await _firestore
        .collection(FirebaseConfig.usersCollection)
        .doc(uid)
        .get();
    if (!doc.exists) throw Exception('User not found');
    return UserModel.fromJson(doc.data()!);
  }
}
