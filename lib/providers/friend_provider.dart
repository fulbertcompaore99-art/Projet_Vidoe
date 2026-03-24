import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class FriendUser {
  final String id;
  final String nom;
  final String prenom;
  final String email;
  String get nomComplet => '$prenom $nom'.trim();

  FriendUser({
    required this.id,
    required this.nom,
    required this.prenom,
    required this.email,
  });

  factory FriendUser.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return FriendUser(
      id:     doc.id,
      nom:    data['nom']    ?? '',
      prenom: data['prenom'] ?? '',
      email:  data['email']  ?? '',
    );
  }
}

class FriendRequest {
  final String id;
  final String fromUserId;
  final String fromName;
  final String toUserId;
  final String status; // pending, accepted, refused
  final DateTime createdAt;

  FriendRequest({
    required this.id,
    required this.fromUserId,
    required this.fromName,
    required this.toUserId,
    required this.status,
    required this.createdAt,
  });

  factory FriendRequest.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return FriendRequest(
      id:         doc.id,
      fromUserId: data['fromUserId'] ?? '',
      fromName:   data['fromName']   ?? '',
      toUserId:   data['toUserId']   ?? '',
      status:     data['status']     ?? 'pending',
      createdAt:  (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }
}

class FriendProvider extends ChangeNotifier {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  List<FriendUser>    _searchResults   = [];
  List<FriendRequest> _receivedRequests = [];
  List<FriendRequest> _sentRequests     = [];
  List<FriendUser>    _friends          = [];
  bool _loading = false;

  List<FriendUser>    get searchResults    => _searchResults;
  List<FriendRequest> get receivedRequests => _receivedRequests;
  List<FriendRequest> get sentRequests     => _sentRequests;
  List<FriendUser>    get friends          => _friends;
  bool                get loading          => _loading;

  int get pendingCount => _receivedRequests
      .where((r) => r.status == 'pending').length;

  // ─── Rechercher des utilisateurs
  Future<void> searchUsers(String query, String currentUserId) async {
    if (query.trim().isEmpty) {
      _searchResults = [];
      notifyListeners();
      return;
    }

    _loading = true;
    notifyListeners();

    try {
      final snap = await _db.collection('users').get();
      _searchResults = snap.docs
          .map((doc) => FriendUser.fromFirestore(doc))
          .where((user) =>
              user.id != currentUserId &&
              (user.nomComplet.toLowerCase().contains(query.toLowerCase()) ||
               user.email.toLowerCase().contains(query.toLowerCase())))
          .toList();
    } catch (e) {
      _searchResults = [];
    }

    _loading = false;
    notifyListeners();
  }

  // ─── Envoyer une invitation
  Future<void> sendRequest({
    required String fromUserId,
    required String fromName,
    required String toUserId,
  }) async {
    // Vérifier si une invitation existe déjà
    final existing = await _db
        .collection('friend_requests')
        .where('fromUserId', isEqualTo: fromUserId)
        .where('toUserId', isEqualTo: toUserId)
        .get();

    if (existing.docs.isNotEmpty) return;

    await _db.collection('friend_requests').add({
      'fromUserId': fromUserId,
      'fromName':   fromName,
      'toUserId':   toUserId,
      'status':     'pending',
      'createdAt':  FieldValue.serverTimestamp(),
    });

    await loadSentRequests(fromUserId);
  }

  // ─── Charger les invitations reçues
  Future<void> loadReceivedRequests(String userId) async {
    try {
      final snap = await _db
          .collection('friend_requests')
          .where('toUserId', isEqualTo: userId)
          .where('status', isEqualTo: 'pending')
          .orderBy('createdAt', descending: true)
          .get();

      _receivedRequests = snap.docs
          .map((doc) => FriendRequest.fromFirestore(doc))
          .toList();
      notifyListeners();
    } catch (e) {
      _receivedRequests = [];
      notifyListeners();
    }
  }

  // ─── Charger les invitations envoyées
  Future<void> loadSentRequests(String userId) async {
    try {
      final snap = await _db
          .collection('friend_requests')
          .where('fromUserId', isEqualTo: userId)
          .where('status', isEqualTo: 'pending')
          .get();

      _sentRequests = snap.docs
          .map((doc) => FriendRequest.fromFirestore(doc))
          .toList();
      notifyListeners();
    } catch (e) {
      _sentRequests = [];
      notifyListeners();
    }
  }

  // ─── Accepter une invitation
  Future<void> acceptRequest(FriendRequest request) async {
    await _db.collection('friend_requests').doc(request.id).update({
      'status': 'accepted',
    });

    // Créer l'amitié
    await _db.collection('friendships').add({
      'users':     [request.fromUserId, request.toUserId],
      'createdAt': FieldValue.serverTimestamp(),
    });

    _receivedRequests.removeWhere((r) => r.id == request.id);
    notifyListeners();
  }

  // ─── Refuser une invitation
  Future<void> refuseRequest(FriendRequest request) async {
    await _db.collection('friend_requests').doc(request.id).update({
      'status': 'refused',
    });

    _receivedRequests.removeWhere((r) => r.id == request.id);
    notifyListeners();
  }

  // ─── Charger la liste d'amis
  Future<void> loadFriends(String userId) async {
    try {
      final snap = await _db
          .collection('friendships')
          .where('users', arrayContains: userId)
          .get();

      final friendIds = <String>[];
      for (final doc in snap.docs) {
        final users = List<String>.from(doc['users']);
        friendIds.addAll(users.where((id) => id != userId));
      }

      if (friendIds.isEmpty) {
        _friends = [];
        notifyListeners();
        return;
      }

      final usersSnap = await _db
          .collection('users')
          .where(FieldPath.documentId, whereIn: friendIds)
          .get();

      _friends = usersSnap.docs
          .map((doc) => FriendUser.fromFirestore(doc))
          .toList();
      notifyListeners();
    } catch (e) {
      _friends = [];
      notifyListeners();
    }
  }

  // ─── Vérifier si déjà ami ou invitation envoyée
  bool isFriend(String userId) =>
      _friends.any((f) => f.id == userId);

  bool hasRequestSent(String toUserId) =>
      _sentRequests.any((r) => r.toUserId == toUserId);
}