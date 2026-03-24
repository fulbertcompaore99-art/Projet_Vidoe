import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import '../models/video_model.dart';

class DownloadProvider extends ChangeNotifier {
  final Dio _dio = Dio();

  // État des téléchargements
  final Map<String, double>  _progress   = {};
  final Map<String, bool>    _downloading = {};
  final Map<String, String>  _localPaths  = {};
  final Map<String, String?> _errors      = {};

  double  getProgress(String id)    => _progress[id]    ?? 0.0;
  bool    isDownloading(String id)  => _downloading[id] ?? false;
  bool    isDownloaded(String id)   => _localPaths.containsKey(id);
  String? getLocalPath(String id)   => _localPaths[id];
  String? getError(String id)       => _errors[id];

  // ─── Télécharger une vidéo
  Future<void> downloadVideo(VideoModel video) async {
    if (video.isLocal) return; // Déjà locale
    if (_downloading[video.id] == true) return; // Déjà en cours

    // Demander permission
    final status = await Permission.storage.request();
    if (!status.isGranted) {
      _errors[video.id] = 'Permission de stockage refusée';
      notifyListeners();
      return;
    }

    _downloading[video.id] = true;
    _progress[video.id]    = 0.0;
    _errors[video.id]      = null;
    notifyListeners();

    try {
      // Dossier de téléchargement
      final dir = await getApplicationDocumentsDirectory();
      final savePath = '${dir.path}/${video.id}.mp4';

      await _dio.download(
        video.url,
        savePath,
        onReceiveProgress: (received, total) {
          if (total != -1) {
            _progress[video.id] = received / total;
            notifyListeners();
          }
        },
      );

      _localPaths[video.id]  = savePath;
      _downloading[video.id] = false;
      _progress[video.id]    = 1.0;
      notifyListeners();

    } catch (e) {
      _downloading[video.id] = false;
      _errors[video.id]      = 'Échec du téléchargement';
      _progress[video.id]    = 0.0;
      notifyListeners();
    }
  }

  // ─── Supprimer une vidéo téléchargée
  Future<void> deleteDownload(String videoId) async {
    final path = _localPaths[videoId];
    if (path != null) {
      final file = File(path);
      if (await file.exists()) await file.delete();
      _localPaths.remove(videoId);
      _progress.remove(videoId);
      notifyListeners();
    }
  }

  // ─── Taille du fichier téléchargé
  Future<String> getFileSize(String videoId) async {
    final path = _localPaths[videoId];
    if (path == null) return '0 MB';
    final file = File(path);
    if (!await file.exists()) return '0 MB';
    final bytes = await file.length();
    final mb = bytes / (1024 * 1024);
    return '${mb.toStringAsFixed(1)} MB';
  }
}