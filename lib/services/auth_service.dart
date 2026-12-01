import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  User? get currentUser => _auth.currentUser;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  Future<UserCredential> registerMember({
    required String fullName,
    required String email,
    required String phone,
    required String password,
  }) async {
    UserCredential credential =
    await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );

    final user = credential.user;

    if (user == null) {
      throw Exception('Registration failed.');
    }

    try {
      await user.updateDisplayName(fullName.trim());

      await _firestore.collection('users').doc(user.uid).set({
        'uid': user.uid,
        'fullName': fullName.trim(),
        'email': email.trim(),
        'phone': phone.trim(),
        'role': 'member',
        'status': 'active',
        'createdAt': FieldValue.serverTimestamp(),
      });

      return credential;
    } catch (e) {
      // Remove the newly created Auth account if profile creation fails.
      await user.delete();
      rethrow;
    }
  }

  Future<UserCredential> login({
    required String email,
    required String password,
  }) async {
    return await _auth.signInWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
  }

  Future<DocumentSnapshot<Map<String, dynamic>>> getUserProfile(
      String uid,
      ) async {
    return await _firestore.collection('users').doc(uid).get();
  }

  Future<void> logout() async {
    await _auth.signOut();
  }
}
