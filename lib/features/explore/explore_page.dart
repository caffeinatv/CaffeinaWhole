import 'package:flutter/material.dart';
import '../../core/models/video_model.dart';
import '../../core/services/video_service.dart';
import '../../core/services/guest_session_service.dart';
import '../feed/widgets/video_card.dart';
import '../../config/theme.dart';
import 'package:cached_network_image/cached_network_image.dart';

/// Explore page — Instagram-style grid of videos sorted chronologically.
class ExplorePage extends StatefulWidget {
  final GuestSessionService sessionService;

  const ExplorePage({super.key, required this.sessionService});

  @override
  State<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends State<ExplorePage> {
  final VideoService _videoService = VideoService();
  final List<VideoModel> _videos = [];
  bool _isLoading = true;
  int _page = 0;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _loadVideos();
    _scrollController.addListener(_onScroll);
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
        _scrollController.position.maxScrollExtent - 200) {
      _loadMore();
    }
  }

  Future<void> _loadVideos() async {
    final videos = await _videoService.getExploreVideos(
      limit: 20,
      offset: 0,
    );
    if (mounted) {
      setState(() {
        _videos.addAll(videos);
        _isLoading = false;
        _page = 1;
      });
    }
  }

  Future<void> _loadMore() async {
    final videos = await _videoService.getExploreVideos(
      limit: 20,
      offset: _page * 20,
    );
    if (mounted && videos.isNotEmpty) {
      setState(() {
        _videos.addAll(videos);
        _page++;
      });
    }
  }

  void _openVideoViewer(int startIndex) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => _VideoViewerPage(
          videos: _videos,
          initialIndex: startIndex,
          sessionService: widget.sessionService,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top + 56; // status bar + tab bar
    return Scaffold(
      backgroundColor: Colors.black,
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppTheme.primaryColor),
            )
          : _videos.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.explore_outlined,
                          color: Colors.grey[600], size: 60),
                      const SizedBox(height: 12),
                      Text(
                        'Nothing to explore yet',
                        style: TextStyle(
                          color: Colors.grey[400],
                          fontSize: 16,
                        ),
                      ),
                    ],
                  ),
                )
              : GridView.builder(
                  controller: _scrollController,
                  padding: EdgeInsets.only(top: topPad, left: 2, right: 2, bottom: 2),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: 2,
                    crossAxisSpacing: 2,
                    childAspectRatio: 9 / 16,
                  ),
                  itemCount: _videos.length,
                  itemBuilder: (context, index) {
                    final video = _videos[index];
                    return GestureDetector(
                      onTap: () => _openVideoViewer(index),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          // Thumbnail
                          video.thumbnailUrl != null
                              ? CachedNetworkImage(
                                  imageUrl: video.thumbnailUrl!,
                                  fit: BoxFit.cover,
                                  placeholder: (_, __) => Container(
                                    color: AppTheme.surfaceColor,
                                  ),
                                  errorWidget: (_, __, ___) => Container(
                                    color: AppTheme.surfaceColor,
                                    child: const Icon(
                                      Icons.play_circle_outline,
                                      color: AppTheme.textSecondary,
                                      size: 32,
                                    ),
                                  ),
                                )
                              : Container(
                                  color: AppTheme.surfaceColor,
                                  child: const Icon(
                                    Icons.play_circle_outline,
                                    color: AppTheme.textSecondary,
                                    size: 32,
                                  ),
                                ),
                          // View count overlay
                          Positioned(
                            bottom: 4,
                            left: 4,
                            child: Row(
                              children: [
                                const Icon(
                                  Icons.play_arrow,
                                  color: Colors.white,
                                  size: 14,
                                ),
                                const SizedBox(width: 2),
                                Text(
                                  _formatCount(video.viewCount),
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    shadows: [
                                      Shadow(
                                        blurRadius: 4,
                                        color: Colors.black,
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
    );
  }

  String _formatCount(int count) {
    if (count >= 1000000) return '${(count / 1000000).toStringAsFixed(1)}M';
    if (count >= 1000) return '${(count / 1000).toStringAsFixed(1)}K';
    return count.toString();
  }
}

/// Fullscreen vertical video viewer opened from the Explore grid.
class _VideoViewerPage extends StatefulWidget {
  final List<VideoModel> videos;
  final int initialIndex;
  final GuestSessionService sessionService;

  const _VideoViewerPage({
    required this.videos,
    required this.initialIndex,
    required this.sessionService,
  });

  @override
  State<_VideoViewerPage> createState() => _VideoViewerPageState();
}

class _VideoViewerPageState extends State<_VideoViewerPage> {
  late PageController _pageController;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: PageView.builder(
        controller: _pageController,
        scrollDirection: Axis.vertical,
        itemCount: widget.videos.length,
        onPageChanged: (index) {
          setState(() => _currentIndex = index);
        },
        itemBuilder: (context, index) {
          return VideoCard(
            video: widget.videos[index],
            isActive: index == _currentIndex,
            sessionService: widget.sessionService,
          );
        },
      ),
    );
  }
}
