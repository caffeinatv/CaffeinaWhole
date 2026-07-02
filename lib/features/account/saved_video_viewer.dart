import 'package:flutter/material.dart';
import '../../core/models/video_model.dart';
import '../../core/services/guest_session_service.dart';
import '../feed/widgets/video_card.dart';

/// Full-screen viewer for saved videos.
/// Reuses the same VideoCard + PageView pattern as the main feed.
class SavedVideoViewer extends StatefulWidget {
  final List<VideoModel> videos;
  final int initialIndex;
  final GuestSessionService sessionService;

  const SavedVideoViewer({
    super.key,
    required this.videos,
    required this.initialIndex,
    required this.sessionService,
  });

  @override
  State<SavedVideoViewer> createState() => _SavedVideoViewerState();
}

class _SavedVideoViewerState extends State<SavedVideoViewer> {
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
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.arrow_back_ios, color: Colors.white),
        ),
        title: const Text(
          'Saved Videos',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: 17,
          ),
        ),
        centerTitle: true,
      ),
      body: PageView.builder(
        controller: _pageController,
        scrollDirection: Axis.vertical,
        allowImplicitScrolling: true,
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
