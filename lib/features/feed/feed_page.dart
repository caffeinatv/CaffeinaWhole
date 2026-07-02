import 'package:flutter/material.dart';
import '../../core/models/video_model.dart';
import '../../core/services/guest_session_service.dart';
import '../feed/feed_engine.dart';
import '../feed/widgets/video_card.dart';
import '../../config/theme.dart';

/// The main For You page — TikTok-style vertical swipe feed.
class FeedPage extends StatefulWidget {
  final GuestSessionService sessionService;
  final bool isTabActive;

  const FeedPage({super.key, required this.sessionService, this.isTabActive = true});

  @override
  State<FeedPage> createState() => _FeedPageState();
}

class _FeedPageState extends State<FeedPage> {
  final FeedEngine _feedEngine = FeedEngine();
  final PageController _pageController = PageController();
  final List<VideoModel> _videos = [];
  int _currentIndex = 0;
  bool _isLoading = true;
  bool _isLoadingMore = false;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    _loadFeed();
  }

  Future<void> _loadFeed() async {
    await _feedEngine.loadWeights();
    await _fetchVideos();
  }

  Future<void> _fetchVideos() async {
    if (_isLoadingMore) return;
    _isLoadingMore = true;

    final videos = await _feedEngine.getForYouFeed(
      sessionId: widget.sessionService.sessionId,
      limit: 10,
      offset: _page * 10,
    );

    if (mounted) {
      setState(() {
        _videos.addAll(videos);
        _isLoading = false;
        _isLoadingMore = false;
        _page++;
      });
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: CircularProgressIndicator(color: AppTheme.primaryColor),
        ),
      );
    }

    if (_videos.isEmpty) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.play_circle_outline,
                color: Colors.grey[600],
                size: 80,
              ),
              const SizedBox(height: 16),
              Text(
                'No videos yet',
                style: TextStyle(
                  color: Colors.grey[400],
                  fontSize: 20,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Videos will appear here once uploaded',
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      extendBodyBehindAppBar: true,
      body: PageView.builder(
        controller: _pageController,
        scrollDirection: Axis.vertical,
        allowImplicitScrolling: true, // Pre-build ±1 adjacent pages for faster video load
        itemCount: _videos.length,
        onPageChanged: (index) {
          setState(() => _currentIndex = index);

          // Pre-fetch more when near the end
          if (index >= _videos.length - 3) {
            _fetchVideos();
          }
        },
        itemBuilder: (context, index) {
          return VideoCard(
            video: _videos[index],
            isActive: index == _currentIndex && widget.isTabActive,
            sessionService: widget.sessionService,
          );
        },
      ),
    );
  }
}
