import 'package:flutter/material.dart';
import '../../core/models/video_model.dart';
import '../../core/services/guest_session_service.dart';
import '../feed/feed_engine.dart';
import '../feed/widgets/video_card.dart';
import '../../config/theme.dart';

/// Following page — shows only videos with tags the user follows.
/// Same vertical swipe UI as For You feed.
class FollowingPage extends StatefulWidget {
  final GuestSessionService sessionService;
  final bool isTabActive;

  const FollowingPage({super.key, required this.sessionService, this.isTabActive = true});

  @override
  State<FollowingPage> createState() => _FollowingPageState();
}

class _FollowingPageState extends State<FollowingPage> {
  final FeedEngine _feedEngine = FeedEngine();
  final PageController _pageController = PageController();
  final List<VideoModel> _videos = [];
  int _currentIndex = 0;
  bool _isLoading = true;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    _loadFeed();
  }

  Future<void> _loadFeed() async {
    final videos = await _feedEngine.getFollowingFeed(
      sessionId: widget.sessionService.sessionId,
      limit: 10,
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
    final videos = await _feedEngine.getFollowingFeed(
      sessionId: widget.sessionService.sessionId,
      limit: 10,
      offset: _page * 10,
    );
    if (mounted && videos.isNotEmpty) {
      setState(() {
        _videos.addAll(videos);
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
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 40),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: AppTheme.surfaceColor,
                    borderRadius: BorderRadius.circular(40),
                  ),
                  child: const Icon(
                    Icons.tag,
                    color: AppTheme.primaryColor,
                    size: 40,
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Follow topics to see videos here',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Tap the + button on any video to follow its topics',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.grey[500],
                    fontSize: 14,
                  ),
                ),
              ],
            ),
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
        itemCount: _videos.length,
        onPageChanged: (index) {
          setState(() => _currentIndex = index);
          if (index >= _videos.length - 3) {
            _loadMore();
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
