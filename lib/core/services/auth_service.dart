import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/user_model.dart';
import '../config/firebase_config.dart';
import 'hive_service.dart';
import '../constants/app_constants.dart';

Map<String, dynamic> buildUserProfilePayload(
  UserModel user, {
  String? phone,
  bool includeCreatedAt = true,
}) {
  final normalizedPhone = (phone ?? user.phone).trim();
  final payload = <String, dynamic>{
    'id': user.id,
    'name': user.name.trim(),
    'email': user.email.trim(),
    'phone': normalizedPhone,
    'role':
        user.role.trim().isNotEmpty ? user.role.trim() : AppConstants.roleSales,
    'image': user.image,
  };

  if (includeCreatedAt) {
    payload['createdAt'] = FieldValue.serverTimestamp();
  }

  return payload;
}

class AuthService {
  final firebase_auth.FirebaseAuth _firebaseAuth;
  final FirebaseFirestore _firestore;

  AuthService({
    firebase_auth.FirebaseAuth? firebaseAuth,
    FirebaseFirestore? firestore,
  })  : _firebaseAuth = firebaseAuth ?? firebase_auth.FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  Stream<UserModel?> get authStateChanges {
    return _firebaseAuth.authStateChanges().asyncMap((user) async {
      if (user == null) return null;
      return _getUserFromFirestore(user.uid);
    });
  }

  Future<UserModel?> signInWithEmailAndPassword({
    required String email,
    required String password,
  }) async {
    try {
      final credential = await _firebaseAuth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      final user = credential.user;
      if (user == null) throw Exception('Authentication failed');

      // Try to get user from Firestore with timeout
      UserModel? userModel;
      bool existsInFirestore = false;
      try {
        final doc = await _firestore
            .collection(FirebaseConfig.usersCollection)
            .doc(user.uid)
            .get()
            .timeout(const Duration(seconds: 5));
        if (doc.exists) {
          userModel = UserModel.fromJson(doc.data()!);
          existsInFirestore = true;
        } else {
          userModel = _getCachedUser();
        }
      } catch (e) {
        print('Error fetching user from Firestore: $e');
        userModel = _getCachedUser();
      }

      if (userModel == null) {
        userModel = UserModel(
          id: user.uid,
          name: user.displayName ?? email.split('@').first,
          email: email.trim(),
          phone: user.phoneNumber ?? '',
          role: AppConstants.roleSales,
          image: user.photoURL ?? '',
          createdAt: DateTime.now(),
        );
      }

      // Persist the profile to Firestore on first sign-in so the document exists for later reads.
      try {
        await _saveUserProfileToFirestore(
          userModel,
          phone: user.phoneNumber ?? userModel.phone,
          includeCreatedAt: !existsInFirestore,
        );
      } catch (e) {
        print('Error writing user profile to Firestore: $e');
      }

      if (userModel == null) throw Exception('User data not found');
      await _cacheUser(userModel);
      return userModel;
    } on firebase_auth.FirebaseAuthException catch (e) {
      throw _mapFirebaseAuthException(e);
    }
  }

  Future<UserModel?> signUpWithEmailAndPassword({
    required String email,
    required String password,
    required String name,
    required String phone,
    required String role,
  }) async {
    try {
      final credential = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      final user = credential.user;
      if (user == null) throw Exception('Registration failed');

      final normalizedRole =
          email.trim().toLowerCase() == 'amrwaheeb@arkaza.app'
              ? AppConstants.roleCEO
              : (role.trim().isNotEmpty ? role.trim() : AppConstants.roleSales);
      final normalizedPhone = phone.trim();
      final userModel = UserModel(
        id: user.uid,
        name: name.trim(),
        email: email.trim(),
        phone: normalizedPhone,
        role: normalizedRole,
        image: '',
        createdAt: DateTime.now(),
      );

      await _saveUserProfileToFirestore(
        userModel,
        phone: normalizedPhone,
        includeCreatedAt: true,
      );

      try {
        await user.updateDisplayName(name.trim());
        await user.reload();
      } catch (e) {
        print('Warning: failed to update auth display name: $e');
      }

      await _cacheUser(userModel);
      return userModel;
    } on firebase_auth.FirebaseAuthException catch (e) {
      throw _mapFirebaseAuthException(e);
    }
  }

  Future<void> signOut() async {
    await _firebaseAuth.signOut();
    await HiveService.clear(AppConstants.authBox);
    await HiveService.delete(AppConstants.userBox, AppConstants.uidKey);
  }

  Future<UserModel?> getCurrentUser() async {
    final firebaseUser = _firebaseAuth.currentUser;
    if (firebaseUser == null) {
      // Do not treat cached user metadata as an authenticated Firebase user.
      // This prevents stale local state from allowing Firestore writes when
      // Firebase auth is not actually signed in.
      return null;
    }

    try {
      // Try to get from Firestore first
      final userModel = await _getUserFromFirestore(firebaseUser.uid)
          .timeout(const Duration(seconds: 5));
      if (userModel != null) return userModel;
    } catch (e) {
      print('Error fetching current user from Firestore: $e');
    }

    // Last resort: create basic user from Firebase Auth
    final fallbackRole =
        firebaseUser.email?.trim().toLowerCase() == 'amrwaheeb@arkaza.app'
            ? AppConstants.roleCEO
            : AppConstants.roleSales;
    final fallbackName = (firebaseUser.displayName?.trim().isNotEmpty == true)
        ? firebaseUser.displayName!
        : firebaseUser.email?.split('@')[0] ?? 'User';

    return UserModel(
      id: firebaseUser.uid,
      name: fallbackName,
      email: firebaseUser.email ?? '',
      phone: firebaseUser.phoneNumber ?? '',
      role: fallbackRole,
      image: firebaseUser.photoURL ?? '',
      createdAt: DateTime.now(),
    );
  }

  Future<UserModel?> _getUserFromFirestore(String uid) async {
    try {
      final doc = await _firestore
          .collection(FirebaseConfig.usersCollection)
          .doc(uid)
          .get();
      if (!doc.exists) {
        final cached = _getCachedUser();
        if (cached != null) {
          try {
            await _saveUserProfileToFirestore(
              cached,
              includeCreatedAt: true,
            );
          } catch (e) {
            print('Error restoring user to Firestore: $e');
          }
        }
        return cached;
      }
      final userModel = UserModel.fromJson(doc.data()!);
      await _cacheUser(userModel);
      return userModel;
    } catch (e) {
      return _getCachedUser();
    }
  }

  Future<void> _saveUserProfileToFirestore(
    UserModel user, {
    String? phone,
    bool includeCreatedAt = true,
  }) async {
    final payload = buildUserProfilePayload(
      user,
      phone: phone,
      includeCreatedAt: includeCreatedAt,
    );

    await _firestore
        .collection(FirebaseConfig.usersCollection)
        .doc(user.id)
        .set(payload, SetOptions(merge: true));
  }

  Future<void> _cacheUser(UserModel user) async {
    await HiveService.putMap(AppConstants.userBox, user.id, user.toJson());
    await HiveService.put(AppConstants.authBox, AppConstants.uidKey, user.id);
  }

  UserModel? _getCachedUser() {
    final uid = HiveService.get(AppConstants.authBox, AppConstants.uidKey);
    if (uid == null) return null;
    final data = HiveService.getMap(AppConstants.userBox, uid as String);
    if (data == null) return null;
    return UserModel.fromJson(data);
  }

  String _mapFirebaseAuthException(firebase_auth.FirebaseAuthException e) {
    switch (e.code) {
      case 'user-not-found':
        return 'No user found with this phone number.';
      case 'wrong-password':
        return 'Incorrect password.';
      case 'email-already-in-use':
        return 'This email is already registered.';
      case 'weak-password':
        return 'Password is too weak.';
      case 'invalid-email':
        return 'Invalid email address.';
      case 'user-disabled':
        return 'This account has been disabled.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      case 'network-request-failed':
        return 'Network error. Please check your connection.';
      default:
        return 'Authentication failed: ${e.message}';
    }
  }
}
