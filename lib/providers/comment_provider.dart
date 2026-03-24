import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class Comment {
  final String id;
  final String text;
  final String userId;
  final String userName;
  final DateTime createdAt;

  Comment({
    required this.id,
    required this.text,
    required this.userId,
    required this.userName,
    required this.createdAt,
  });

  factory Comment.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return Comment(
      id:        doc.id,
      text:      data['text']     ?? '',
      userId:    data['userId']   ?? '',
      userName:  data['userName'] ?? 'Anonyme',
      createdAt: (data['createdAt'] as Timestamp?)?.toDate()
                  ?? DateTime.now(),
    );
  }
}

class CommentProvider extends ChangeNotifier {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  final Map<String, List<Comment>> _comments = {};
  final Map<String, bool>          _loading  = {};

  List<Comment> getComments(String videoId) =>
      _comments[videoId] ?? [];

  bool isLoading(String videoId) => _loading[videoId] ?? false;

  // ─── Charger les commentaires d'une vidéo
  Future<void> fetchComments(String videoId) async {
    _loading[videoId] = true;
    notifyListeners();

    try {
      final snap = await _db
          .collection('videos')
          .doc(videoId)
          .collection('comments')
          .orderBy('createdAt', descending: true)
          .get();

      _comments[videoId] = snap.docs
          .map((doc) => Comment.fromFirestore(doc))
          .toList();
    } catch (e) {
      _comments[videoId] = [];
    }

    _loading[videoId] = false;
    notifyListeners();
  }

  // ─── Ajouter un commentaire
  Future<void> addComment({
    required String videoId,
    required String text,
    required String userId,
    required String userName,
  }) async {
    if (text.trim().isEmpty) return;

    try {
      final ref = await _db
          .collection('videos')
          .doc(videoId)
          .collection('comments')
          .add({
        'text':      text.trim(),
        'userId':    userId,
        'userName':  userName,
        'createdAt': FieldValue.serverTimestamp(),
      });

      // Ajouter localement sans recharger
      final newComment = Comment(
        id:        ref.id,
        text:      text.trim(),
        userId:    userId,
        userName:  userName,
        createdAt: DateTime.now(),
      );

      _comments[videoId] = [
        newComment,
        ...(_comments[videoId] ?? []),
      ];
      notifyListeners();
    } catch (e) {
      rethrow;
    }
  }

  // ─── Supprimer un commentaire
  Future<void> deleteComment({
    required String videoId,
    required String commentId,
  }) async {
    try {
      await _db
          .collection('videos')
          .doc(videoId)
          .collection('comments')
          .doc(commentId)
          .delete();

      _comments[videoId]?.removeWhere((c) => c.id == commentId);
      notifyListeners();
    } catch (e) {
      rethrow;
    }
  }
}