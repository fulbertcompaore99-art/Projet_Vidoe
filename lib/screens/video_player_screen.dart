import 'package:chewie/chewie.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:video_player/video_player.dart';
import 'dart:io';
import '../models/video_model.dart';
import '../providers/auth_provider.dart';
import '../providers/comment_provider.dart';
import '../providers/download_provider.dart';

class VideoPlayerScreen extends StatefulWidget {
  final VideoModel video;
  const VideoPlayerScreen({super.key, required this.video});

  @override
  State<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen> {
  late VideoPlayerController _controller;
  ChewieController? _chewieController;
  bool _isInitialized = false;
  String? _error;

  // ─── Like
  bool _liked    = false;
  int  _likeCount = 0;

  @override
  void initState() {
    super.initState();
    _initPlayer();
    _likeCount = 100 + (widget.video.id.hashCode % 900).abs();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<CommentProvider>().fetchComments(widget.video.id);
    });
  }

  Future<void> _initPlayer() async {
    try {
      if (widget.video.isLocal) {
        final byteData = await rootBundle.load(widget.video.url);
        final tempDir  = await getTemporaryDirectory();
        final tempFile = File(
          '${tempDir.path}/${widget.video.url.split('/').last}',
        );
        await tempFile.writeAsBytes(byteData.buffer.asUint8List());
        _controller = VideoPlayerController.file(tempFile);
      } else {
        final dl        = context.read<DownloadProvider>();
        final localPath = dl.getLocalPath(widget.video.id);
        if (localPath != null && await File(localPath).exists()) {
          _controller = VideoPlayerController.file(File(localPath));
        } else {
          _controller = VideoPlayerController.networkUrl(
            Uri.parse(widget.video.url),
          );
        }
      }

      await _controller.initialize();

      _chewieController = ChewieController(
        videoPlayerController: _controller,
        autoPlay:        true,
        looping:         false,
        allowFullScreen: true,
        allowMuting:     true,
        showControls:    true,
        aspectRatio:     _controller.value.aspectRatio,
        placeholder: Container(color: Colors.black),
        materialProgressColors: ChewieProgressColors(
          playedColor:     Theme.of(context).colorScheme.primary,
          bufferedColor:   Colors.grey,
          backgroundColor: Colors.grey.shade800,
        ),
      );

      if (mounted) setState(() => _isInitialized = true);
    } catch (e) {
      if (mounted) setState(() => _error = e.toString());
    }
  }

  @override
  void dispose() {
    _chewieController?.dispose();
    _controller.dispose();
    super.dispose();
  }

  // ─── Toggle Like
  void _toggleLike() {
    setState(() {
      _liked = !_liked;
      _likeCount += _liked ? 1 : -1;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(_liked ? '❤️ Vous aimez cette vidéo !' : 'Like retiré'),
        backgroundColor: _liked ? Colors.red : Colors.grey,
        duration: const Duration(seconds: 1),
      ),
    );
  }

  // ─── Partager
  void _shareVideo() {
    Share.share(
      '🎬 ${widget.video.title}\n\n'
      '${widget.video.description}\n\n'
      'Regardez cette vidéo sur Video App !',
      subject: widget.video.title,
    );
  }

  // ─── Afficher commentaires
  void _showComments(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => _CommentsSheet(videoId: widget.video.id),
    );
  }

  String _formatCount(int count) {
    if (count >= 1000) return '${(count / 1000).toStringAsFixed(1)}K';
    return '$count';
  }

  @override
  Widget build(BuildContext context) {
    final comments = context.watch<CommentProvider>()
        .getComments(widget.video.id);

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(
          widget.video.title,
          style: const TextStyle(color: Colors.white, fontSize: 16),
        ),
      ),
      body: Column(
        children: [
          // ─── LECTEUR VIDÉO
          if (_error != null)
            Expanded(
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.error_outline,
                        color: Colors.red, size: 60),
                    const SizedBox(height: 12),
                    Text(
                      'Erreur de lecture\n$_error',
                      style: const TextStyle(color: Colors.white),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            )
          else if (!_isInitialized)
            const AspectRatio(
              aspectRatio: 16 / 9,
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(color: Colors.white),
                    SizedBox(height: 16),
                    Text(
                      'Chargement de la vidéo...',
                      style: TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
            )
          else
            AspectRatio(
              aspectRatio: _controller.value.aspectRatio,
              child: Chewie(controller: _chewieController!),
            ),

          // ─── INFORMATIONS
          Expanded(
            child: Container(
              color: Colors.white,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Titre
                    Text(
                      widget.video.title,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 10),

                    // Badges
                    Row(
                      children: [
                        _Badge(
                          label: widget.video.isLocal
                              ? 'Fichier local'
                              : 'Streaming en ligne',
                          color: widget.video.isLocal
                              ? Colors.green
                              : Colors.blue,
                        ),
                        const SizedBox(width: 10),
                        _Badge(
                          label: widget.video.duration,
                          color: Colors.grey,
                        ),
                      ],
                    ),

                    const Divider(height: 24),

                    // ─── LIKE ET PARTAGE
                    Row(
                      children: [
                        // Bouton Like
                        Expanded(
                          child: InkWell(
                            onTap: _toggleLike,
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  vertical: 12),
                              decoration: BoxDecoration(
                                color: _liked
                                    ? Colors.red.shade50
                                    : Colors.grey[50],
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: _liked
                                      ? Colors.red.shade200
                                      : Colors.grey.shade200,
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(
                                    _liked
                                        ? Icons.favorite
                                        : Icons.favorite_border,
                                    color: _liked
                                        ? Colors.red
                                        : Colors.grey,
                                    size: 22,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    _formatCount(_likeCount),
                                    style: TextStyle(
                                      color: _liked
                                          ? Colors.red
                                          : Colors.grey[700],
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),

                        const SizedBox(width: 12),

                        // Bouton Partage
                        Expanded(
                          child: InkWell(
                            onTap: _shareVideo,
                            borderRadius: BorderRadius.circular(12),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  vertical: 12),
                              decoration: BoxDecoration(
                                color: Colors.blue.shade50,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                    color: Colors.blue.shade200),
                              ),
                              child: const Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Icon(Icons.share_outlined,
                                      color: Colors.blue, size: 22),
                                  SizedBox(width: 6),
                                  Text(
                                    'Partager',
                                    style: TextStyle(
                                      color: Colors.blue,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),

                    const Divider(height: 24),

                    // Description
                    Text(
                      widget.video.description,
                      style: const TextStyle(
                        fontSize: 15,
                        color: Colors.black87,
                        height: 1.5,
                      ),
                    ),

                    const SizedBox(height: 20),

                    // ─── BOUTON TÉLÉCHARGEMENT
                    if (!widget.video.isLocal)
                      Consumer<DownloadProvider>(
                        builder: (context, dl, _) {
                          final id          = widget.video.id;
                          final downloaded  = dl.isDownloaded(id);
                          final downloading = dl.isDownloading(id);
                          final progress    = dl.getProgress(id);
                          final error       = dl.getError(id);
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (downloading) ...[
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(10),
                                  child: LinearProgressIndicator(
                                    value: progress,
                                    minHeight: 8,
                                    backgroundColor: Colors.grey[200],
                                    color: Theme.of(context).colorScheme.primary,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Téléchargement en cours... ${(progress * 100).toInt()}%',
                                  style: const TextStyle(fontSize: 13, color: Colors.grey),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 12),
                              ],
                              if (error != null) ...[
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: Colors.red.shade50,
                                    borderRadius: BorderRadius.circular(10),
                                    border: Border.all(color: Colors.red.shade200),
                                  ),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.error_outline, color: Colors.red, size: 20),
                                      const SizedBox(width: 8),
                                      Text(error, style: const TextStyle(color: Colors.red, fontSize: 13)),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 12),
                              ],
                              if (!downloading)
                                ElevatedButton.icon(
                                  onPressed: downloaded
                                      ? () async {
                                          await dl.deleteDownload(id);
                                          if (!context.mounted) return;
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            const SnackBar(
                                              content: Text('Vidéo supprimée'),
                                              backgroundColor: Colors.orange,
                                            ),
                                          );
                                        }
                                      : () => dl.downloadVideo(widget.video),
                                  icon: Icon(downloaded ? Icons.delete_outline : Icons.download_outlined),
                                  label: Text(downloaded ? 'Supprimer le téléchargement' : 'Télécharger la vidéo'),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: downloaded ? Colors.orange : Theme.of(context).colorScheme.primary,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(vertical: 14),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                  ),
                                ),
                              if (downloaded) ...[
                                const SizedBox(height: 10),
                                FutureBuilder<String>(
                                  future: dl.getFileSize(id),
                                  builder: (_, snap) => Container(
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: Colors.green.shade50,
                                      borderRadius: BorderRadius.circular(10),
                                      border: Border.all(color: Colors.green.shade200),
                                    ),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        const Icon(Icons.check_circle, color: Colors.green, size: 20),
                                        const SizedBox(width: 8),
                                        Text(
                                          'Disponible hors ligne • ${snap.data ?? "..."}',
                                          style: const TextStyle(color: Colors.green, fontSize: 13, fontWeight: FontWeight.w600),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          );
                        },
                      ),

                    const SizedBox(height: 24),

                    // ─── SECTION COMMENTAIRES
                    InkWell(
                      onTap: () => _showComments(context),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.grey[50],
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: Colors.grey.shade200),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.comment_outlined, color: Colors.grey),
                            const SizedBox(width: 10),
                            Text(
                              '${comments.length} commentaire${comments.length != 1 ? 's' : ''}',
                              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
                            ),
                            const Spacer(),
                            const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey),
                          ],
                        ),
                      ),
                    ),

                    if (comments.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      ...comments.take(2).map((c) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              radius: 16,
                              backgroundColor: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                              child: Text(
                                c.userName.isNotEmpty ? c.userName[0].toUpperCase() : '?',
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.primary,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(c.userName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                                  Text(c.text, style: const TextStyle(fontSize: 13, color: Colors.black87), maxLines: 2, overflow: TextOverflow.ellipsis),
                                ],
                              ),
                            ),
                          ],
                        ),
                      )),
                      if (comments.length > 2)
                        TextButton(
                          onPressed: () => _showComments(context),
                          child: Text(
                            'Voir tous les ${comments.length} commentaires',
                            style: TextStyle(color: Theme.of(context).colorScheme.primary),
                          ),
                        ),
                    ],

                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Feuille commentaires
class _CommentsSheet extends StatefulWidget {
  final String videoId;
  const _CommentsSheet({required this.videoId});

  @override
  State<_CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends State<_CommentsSheet> {
  final _commentCtrl = TextEditingController();
  bool _sending = false;

  @override
  void dispose() {
    _commentCtrl.dispose();
    super.dispose();
  }

  Future<void> _sendComment() async {
    if (_commentCtrl.text.trim().isEmpty) return;
    setState(() => _sending = true);

    final auth     = context.read<AuthProvider>();
    final provider = context.read<CommentProvider>();

    try {
      await provider.addComment(
        videoId:  widget.videoId,
        text:     _commentCtrl.text,
        userId:   auth.currentUser?.uid ?? '',
        userName: auth.nomComplet.isNotEmpty
            ? auth.nomComplet
            : auth.currentUser?.email ?? 'Anonyme',
      );
      _commentCtrl.clear();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Erreur lors de l\'envoi'), backgroundColor: Colors.red),
      );
    }

    if (mounted) setState(() => _sending = false);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<CommentProvider>();
    final auth     = context.read<AuthProvider>();
    final comments = provider.getComments(widget.videoId);
    final loading  = provider.isLoading(widget.videoId);

    return DraggableScrollableSheet(
      initialChildSize: 0.7,
      maxChildSize:     0.95,
      minChildSize:     0.4,
      expand: false,
      builder: (_, scrollController) => Column(
        children: [
          Container(
            margin: const EdgeInsets.symmetric(vertical: 8),
            width: 40, height: 4,
            decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(2)),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                Text(
                  '${comments.length} Commentaire${comments.length != 1 ? 's' : ''}',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const Spacer(),
                IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(context)),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : comments.isEmpty
                    ? const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.comment_outlined, size: 60, color: Colors.grey),
                            SizedBox(height: 12),
                            Text('Aucun commentaire pour l\'instant', style: TextStyle(color: Colors.grey, fontSize: 15)),
                            SizedBox(height: 4),
                            Text('Soyez le premier à commenter !', style: TextStyle(color: Colors.grey, fontSize: 13)),
                          ],
                        ),
                      )
                    : ListView.builder(
                        controller: scrollController,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: comments.length,
                        itemBuilder: (_, i) {
                          final c = comments[i];
                          final isOwner = c.userId == auth.currentUser?.uid;
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                CircleAvatar(
                                  radius: 20,
                                  backgroundColor: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                                  child: Text(
                                    c.userName.isNotEmpty ? c.userName[0].toUpperCase() : '?',
                                    style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.bold),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Row(
                                        children: [
                                          Text(c.userName, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                                          const SizedBox(width: 8),
                                          Text(_formatDate(c.createdAt), style: const TextStyle(color: Colors.grey, fontSize: 11)),
                                        ],
                                      ),
                                      const SizedBox(height: 4),
                                      Text(c.text, style: const TextStyle(fontSize: 14, color: Colors.black87)),
                                    ],
                                  ),
                                ),
                                if (isOwner)
                                  IconButton(
                                    icon: const Icon(Icons.delete_outline, color: Colors.red, size: 18),
                                    onPressed: () async {
                                      await context.read<CommentProvider>().deleteComment(
                                        videoId: widget.videoId,
                                        commentId: c.id,
                                      );
                                    },
                                  ),
                              ],
                            ),
                          );
                        },
                      ),
          ),
          const Divider(height: 1),
          Padding(
            padding: EdgeInsets.only(
              left: 16, right: 16, top: 8,
              bottom: MediaQuery.of(context).viewInsets.bottom + 12,
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: Theme.of(context).colorScheme.primary.withOpacity(0.1),
                  child: Text(
                    auth.nomComplet.isNotEmpty ? auth.nomComplet[0].toUpperCase() : '?',
                    style: TextStyle(color: Theme.of(context).colorScheme.primary, fontWeight: FontWeight.bold),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextField(
                    controller: _commentCtrl,
                    decoration: InputDecoration(
                      hintText: 'Ajouter un commentaire...',
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(25), borderSide: BorderSide.none),
                      filled: true,
                      fillColor: Colors.grey[100],
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    ),
                    maxLines: null,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _sendComment(),
                  ),
                ),
                const SizedBox(width: 8),
                _sending
                    ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2))
                    : IconButton(
                        icon: Icon(Icons.send, color: Theme.of(context).colorScheme.primary),
                        onPressed: _sendComment,
                      ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  String _formatDate(DateTime date) {
    final now  = DateTime.now();
    final diff = now.difference(date);
    if (diff.inSeconds < 60) return 'à l\'instant';
    if (diff.inMinutes < 60) return 'il y a ${diff.inMinutes} min';
    if (diff.inHours < 24)   return 'il y a ${diff.inHours} h';
    return 'il y a ${diff.inDays} j';
  }
}

class _Badge extends StatelessWidget {
  final String label;
  final Color  color;
  const _Badge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
    decoration: BoxDecoration(
      color: color.withOpacity(0.15),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(color: color.withOpacity(0.4)),
    ),
    child: Text(label, style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600)),
  );
}