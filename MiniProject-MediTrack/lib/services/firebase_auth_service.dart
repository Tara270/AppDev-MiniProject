import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class FirebaseAuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();

  /// ✅ Sign Up (Email & Password)
  Future<User?> signUp(String email, String password, [String? name]) async {
    try {
      // Create user in Firebase Auth
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );

      final user = userCredential.user;
      if (user != null) {
        // Update profile info
        await user.updateDisplayName(name ?? "User");
        await user.reload();

        // Store user data in Firestore
        await _firestore.collection('users').doc(user.uid).set({
          'uid': user.uid,
          'email': user.email,
          'name': name ?? user.displayName ?? 'User',
          'photoURL': user.photoURL ?? '',
          'createdAt': FieldValue.serverTimestamp(),

          // ✅ Added for Admin Panel
          'isAdmin': false,
          'isPremium': false,
        });
      }

      print("✅ User registered successfully: ${user?.email}");
      await user?.reload();
      return _auth.currentUser;
    } on FirebaseAuthException catch (e) {
      print("🔥 FirebaseAuth Signup Error: ${e.message}");
      return null;
    } catch (e) {
      print("🔥 General Signup Error: $e");
      return null;
    }
  }

  /// ✅ Login (Email & Password)
  Future<User?> signIn(String email, String password) async {
    try {
      final userCredential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );

      print("✅ Login successful: ${userCredential.user?.email}");
      return userCredential.user;
    } on FirebaseAuthException catch (e) {
      print("⚠️ FirebaseAuth Login Error: ${e.message}");
      return null;
    } catch (e) {
      print("⚠️ General Login Error: $e");
      return null;
    }
  }

  /// ✅ Google Sign-In (Handles new & returning users)
  Future<User?> signInWithGoogle() async {
    try {
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        print("⚠️ Google Sign-In aborted by user");
        return null;
      }

      final GoogleSignInAuthentication googleAuth =
          await googleUser.authentication;

      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      final userCredential = await _auth.signInWithCredential(credential);
      final user = userCredential.user;

      if (user != null) {
        final userDoc = _firestore.collection('users').doc(user.uid);
        final snapshot = await userDoc.get();

        if (!snapshot.exists) {
          await userDoc.set({
            'uid': user.uid,
            'email': user.email,
            'name': user.displayName ?? 'Google User',
            'photoURL': user.photoURL ?? '',
            'createdAt': FieldValue.serverTimestamp(),

            // ✅ Added for admin panel:
            'isAdmin': false,
            'isPremium': false,
          });
        } else {
          await userDoc.update({
            'name': user.displayName ?? snapshot['name'],
            'photoURL': user.photoURL ?? snapshot['photoURL'],
          });
        }

        await user.reload();
        print("✅ Google Sign-In successful: ${user.email}");
      }

      return user;
    } on FirebaseAuthException catch (e) {
      print("⚠️ FirebaseAuth Google Sign-In Error: ${e.message}");
      return null;
    } catch (e) {
      print("⚠️ General Google Sign-In Error: $e");
      return null;
    }
  }

  /// ✅ Logout (Firebase & Google)
  Future<void> signOut() async {
    try {
      await _auth.signOut();
      if (await _googleSignIn.isSignedIn()) {
        await _googleSignIn.signOut();
      }
      print("✅ User signed out successfully");
    } catch (e) {
      print("⚠️ SignOut Error: $e");
    }
  }

  /// ✅ Get current user
  User? get currentUser => _auth.currentUser;
}
