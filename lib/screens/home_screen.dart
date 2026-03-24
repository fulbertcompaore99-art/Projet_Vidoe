import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:path_provider/path_provider.dart';
import 'package:provider/provider.dart';
import 'package:video_player/video_player.dart';
import '../models/video_model.dart';
import '../providers/video_provider.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _searchCtrl   = TextEditingController();
  final _scrollCtrl   = ScrollController();
  String _searchQuery = '';
  int    _activeIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<VideoProvider>().fetchVideos();
    });
    _scrollCtrl.addListener(_onScroll);
  }

  void _onScroll() {
    final itemHeight = 320.0;
    final offset     = _scrollCtrl.offset;
    final newIndex   = (offset / itemHeight).round();
    if (newIndex != _activeIndex) {
      setState(() => _activeIndex = newIndex);
    }
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    _scrollCtrl.removeListener(_onScroll);
    _scrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final videoProv = context.watch<VideoProvider>();

    final filteredVideos = videoProv.videos.where((video) {
      final query = _searchQuery.toLowerCase();
      return video.title.toLowerCase().contains(query)
          || video.description.toLowerCase().contains(query)
          || video.category.toLowerCase().contains(query);
    }).toList();

    return Scaffold(
      appBar: AppBar(
        title: const Text('Mes Videos'),
        backgroundColor: Theme.of(context).colorScheme.primary,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // ─── BARRE DE RECHERCHE
          Container(
            color: Theme.of(context).colorScheme.primary,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (value) => setState(() => _searchQuery = value),
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                hintText: 'Rechercher une vidéo...',
                hintStyle: const TextStyle(color: Colors.white60),
                prefixIcon: const Icon(Icons.search, color: Colors.white70),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear, color: Colors.white70),
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _searchQuery = '');
                        },
                      )
                    : null,
                filled: true,
                fillColor: Colors.white.withOpacity(0.2),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(30),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(vertical: 10),
              ),
            ),
          ),

          // ─── CONTENU
          Expanded(
            child: () {
              if (videoProv.loading) {
                return const Center(child: CircularProgressIndicator());
              }
              if (videoProv.error != null) {
                return Center(child: Text(videoProv.error!));
              }
              if (videoProv.videos.isEmpty) {
                return const Center(
                  child: Text('Aucune vidéo disponible.',
                      style: TextStyle(fontSize: 16, color: Colors.grey)),
                );
              }
              if (filteredVideos.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.search_off, size: 60, color: Colors.grey),
                      const SizedBox(height: 16),
                      Text(
                        'Aucun résultat pour "$_searchQuery"',
                        style: const TextStyle(fontSize: 16, color: Colors.grey),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      TextButton(
                        onPressed: () {
                          _searchCtrl.clear();
                          setState(() => _searchQuery = '');
                        },
                        child: const Text('Effacer la recherche'),
                      ),
                    ],
                  ),
                );
              }
              return RefreshIndicator(
                onRefresh: () => context.read<VideoProvider>().fetchVideos(),
                child: ListView.builder(
                  controller: _scrollCtrl,
                  padding: const EdgeInsets.all(12),
                  itemCount: filteredVideos.length,
                  itemBuilder: (_, i) => _VideoCard(
                    video:    filteredVideos[i],
                    isActive: i == _activeIndex,
                  ),
                ),
              );
            }(),
          ),
        ],
      ),
    );
  }
}

// ─── Widget carte video avec lecture automatique
class _VideoCard extends StatefulWidget {
  final VideoModel video;
  final bool       isActive;
  const _VideoCard({required this.video, required this.isActive});

  @override
  State<_VideoCard> createState() => _VideoCardState();
}

class _VideoCardState extends State<_VideoCard> {
  VideoPlayerController? _controller;
  bool _initialized = false;
  bool _showPreview = false;

  @override
  void initState() {
    super.initState();
    if (widget.isActive) _initPreview();
  }

  @override
  void didUpdateWidget(_VideoCard old) {
    super.didUpdateWidget(old);
    if (widget.isActive && !old.isActive) {
      _initPreview();
    } else if (!widget.isActive && old.isActive) {
      _stopPreview();
    }
  }

  Future<void> _initPreview() async {
    if (_initialized) {
      _controller?.play();
      if (mounted) setState(() => _showPreview = true);
      return;
    }
    try {
      if (widget.video.isLocal) {
        final data    = await rootBundle.load(widget.video.url);
        final tempDir = await getTemporaryDirectory();
        final file    = File('${tempDir.path}/${widget.video.url.split('/').last}');
        await file.writeAsBytes(data.buffer.asUint8List());
        _controller = VideoPlayerController.file(file);
      } else {
        _controller = VideoPlayerController.networkUrl(Uri.parse(widget.video.url));
      }
      await _controller!.initialize();
      _controller!.setLooping(true);
      _controller!.setVolume(0);
      if (widget.isActive) _controller!.play();
      if (mounted) setState(() { _initialized = true; _showPreview = true; });
    } catch (_) {}
  }

  void _stopPreview() {
    _controller?.pause();
    if (mounted) setState(() => _showPreview = false);
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  Widget _defaultThumb(String title) => Container(
    height: 180, width: double.infinity,
    color: const Color(0xFF1A237E),
    child: Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        const Icon(Icons.play_circle_outline, size: 60, color: Colors.white),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Text(title,
            style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center, maxLines: 2, overflow: TextOverflow.ellipsis),
        ),
      ],
    ),
  );

  Widget _buildThumbnail() {
    if (_showPreview && _initialized && _controller != null) {
      return SizedBox(
        height: 180,
        child: Stack(
          fit: StackFit.expand,
          children: [
            AspectRatio(
              aspectRatio: _controller!.value.aspectRatio,
              child: VideoPlayer(_controller!),
            ),
            Positioned(
              bottom: 8, right: 8,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(color: Colors.black54, borderRadius: BorderRadius.circular(20)),
                child: const Icon(Icons.volume_off, color: Colors.white, size: 16),
              ),
            ),
            Positioned(
              top: 8, left: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(color: Colors.red.withOpacity(0.85), borderRadius: BorderRadius.circular(12)),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.play_arrow, color: Colors.white, size: 12),
                    SizedBox(width: 2),
                    Text('En lecture', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }
    if (widget.video.thumbnail.isEmpty) return _defaultThumb(widget.video.title);
    if (widget.video.thumbnail.startsWith('assets/')) {
      return Image.asset(widget.video.thumbnail,
        height: 180, width: double.infinity, fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _defaultThumb(widget.video.title));
    }
    return CachedNetworkImage(
      imageUrl: widget.video.thumbnail,
      height: 180, width: double.infinity, fit: BoxFit.cover,
      placeholder: (_, __) => Container(
        height: 180, color: Colors.grey[200],
        child: const Center(child: CircularProgressIndicator(strokeWidth: 2))),
      errorWidget: (_, __, ___) => _defaultThumb(widget.video.title),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      elevation: 3,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: InkWell(
        onTap: () => context.push('/player', extra: widget.video),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                _buildThumbnail(),
                if (!_showPreview)
                  Container(
                    decoration: BoxDecoration(color: Colors.black.withOpacity(0.3), shape: BoxShape.circle),
                    child: const Icon(Icons.play_circle_fill, size: 60, color: Colors.white),
                  ),
                Positioned(
                  top: 10, right: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: widget.video.isLocal ? Colors.green.withOpacity(0.9) : Colors.blue.withOpacity(0.9),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      widget.video.isLocal ? 'LOCAL' : 'EN LIGNE',
                      style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(widget.video.title,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text(widget.video.description,
                      maxLines: 2, overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: Colors.grey, fontSize: 13)),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      const Icon(Icons.timer_outlined, size: 14, color: Colors.grey),
                      const SizedBox(width: 4),
                      Text(widget.video.duration,
                          style: const TextStyle(color: Colors.grey, fontSize: 12)),
                      const Spacer(),
                      Chip(
                        label: Text(widget.video.category, style: const TextStyle(fontSize: 11)),
                        padding: EdgeInsets.zero,
                        visualDensity: VisualDensity.compact,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}