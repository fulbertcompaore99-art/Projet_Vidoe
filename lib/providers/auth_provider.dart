import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class AuthProvider extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  User? get currentUser => _auth.currentUser;
  bool  get isLoggedIn  => currentUser != null;

  // ─── PROFIL UTILISATEUR ──────────────────────────────────────
  String _nom    = '';
  String _prenom = '';
  String get nom       => _nom;
  String get prenom    => _prenom;
  String get nomComplet => '$_prenom $_nom'.trim();

  /// Flux d'état de connexion — écoute les changements en temps réel
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  AuthProvider() {
    // Dès qu'un utilisateur se connecte, charger son profil
    _auth.authStateChanges().listen((user) async {
      if (user != null) {
        await loadUserProfile();
      } else {
        _nom    = '';
        _prenom = '';
        notifyListeners();
      }
    });
  }

  // ─── CHARGER LE PROFIL DEPUIS FIRESTORE ──────────────────────
  Future<void> loadUserProfile() async {
    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(_auth.currentUser!.uid)
          .get();
      if (doc.exists) {
        _nom    = doc.data()?['nom']    ?? '';
        _prenom = doc.data()?['prenom'] ?? '';
        notifyListeners();
      }
    } catch (e) {
      // Silencieux — l'email sera affiché à la place
    }
  }

  // ─── INSCRIPTION ─────────────────────────────────────────────
  Future<String?> register({
    required String email,
    required String password,
    required String nom,
    required String prenom,
    required String contact,
  }) async {
    try {
      final credential = await _auth.createUserWithEmailAndPassword(
        email:    email.trim(),
        password: password,
      );

      // Sauvegarder le profil dans Firestore
      await FirebaseFirestore.instance
          .collection('users')
          .doc(credential.user!.uid)
          .set({
        'nom':       nom.trim(),
        'prenom':    prenom.trim(),
        'contact':   contact.trim(),
        'email':     email.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });

      _nom    = nom.trim();
      _prenom = prenom.trim();
      notifyListeners();
      return null; // null = succès

    } on FirebaseAuthException catch (e) {
      return _handleError(e.code);
    } catch (e) {
      return 'Erreur lors de la sauvegarde du profil.';
    }
  }

  // ─── CONNEXION ───────────────────────────────────────────────
  Future<String?> signIn({
    required String email,
    required String password,
  }) async {
    try {
      await _auth.signInWithEmailAndPassword(
        email:    email.trim(),
        password: password,
      );
      await loadUserProfile();
      notifyListeners();
      return null;
    } on FirebaseAuthException catch (e) {
      return _handleError(e.code);
    }
  }

  // ─── DÉCONNEXION ─────────────────────────────────────────────
  Future<void> signOut() async {
    _nom    = '';
    _prenom = '';
    await _auth.signOut();
    notifyListeners();
  }

  // ─── RÉINITIALISATION MOT DE PASSE ───────────────────────────
  Future<String?> sendPasswordReset(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
      return null; // succès
    } on FirebaseAuthException catch (e) {
      return _handleError(e.code);
    }
  }

  // ─── MESSAGES D'ERREUR LISIBLES ──────────────────────────────
  String _handleError(String code) {
    switch (code) {
      case 'email-already-in-use':
        return 'Cette adresse email est déjà utilisée.';
      case 'user-not-found':
        return 'Aucun compte associé à cet email.';
      case 'wrong-password':
        return 'Mot de passe incorrect.';
      case 'invalid-email':
        return 'Adresse email invalide.';
      case 'weak-password':
        return 'Mot de passe trop faible (min. 6 caractères).';
      case 'too-many-requests':
        return 'Trop de tentatives. Réessayez plus tard.';
      case 'invalid-credential':
        return 'Email ou mot de passe incorrect.';
      default:
        return 'Erreur : $code. Réessayez.';
    }
  }
}