import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import '../models/video_model.dart';

class VideoProvider extends ChangeNotifier {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  List<VideoModel> _videos = [];
  bool _loading = false;
  String? _error;

  List<VideoModel> get videos  => _videos;
  bool             get loading => _loading;
  String?          get error   => _error;

  /// Charge toutes les videos depuis Firestore
  Future<void> fetchVideos() async {
    _loading = true;
    _error   = null;
    notifyListeners();

    try {
      final snapshot = await _db
          .collection('videos')
          .orderBy('title')
          .get();

      _videos = snapshot.docs
          .map((doc) => VideoModel.fromFirestore(doc))
          .toList();
    } catch (e) {
      _error = 'Impossible de charger les videos : $e';
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  /// Filtre les videos par categorie
  List<VideoModel> byCategory(String cat) =>
      _videos.where((v) => v.category == cat).toList();
}

