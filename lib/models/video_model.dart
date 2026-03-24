import 'package:cloud_firestore/cloud_firestore.dart';

class VideoModel {
  final String id;
  final String title;
  final String description;
  final String url;         // chemin local OU URL distante
  final bool   isLocal;     // true = asset local, false = streaming
  final String thumbnail;
  final String duration;
  final String category;

  VideoModel({
    required this.id,
    required this.title,
    required this.description,
    required this.url,
    required this.isLocal,
    required this.thumbnail,
    required this.duration,
    required this.category,
  });

  /// Cree un VideoModel depuis un document Firestore
  factory VideoModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return VideoModel(
      id:          doc.id,
      title:       data['title']       ?? '',
      description: data['description'] ?? '',
      url:         data['url']         ?? '',
      isLocal:     data['isLocal']     ?? false,
      thumbnail:   data['thumbnail']   ?? '',
      duration:    data['duration']    ?? '',
      category:    data['category']    ?? '',
    );
  }

  /// Convertit en Map pour Firestore
  Map<String, dynamic> toMap() => {
    'title':       title,
    'description': description,
    'url':         url,
    'isLocal':     isLocal,
    'thumbnail':   thumbnail,
    'duration':    duration,
    'category':    category,
  };
}