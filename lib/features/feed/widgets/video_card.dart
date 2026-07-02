import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/models/video_model.dart';
import '../../../core/widgets/video_player_widget.dart';
import '../../../core/widgets/video_action_buttons.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/video_service.dart';
import '../../../core/services/guest_session_service.dart';
import '../../comments/comments_sheet.dart';
import 'follow_tags_sheet.dart';

/// A single video card in the fullscreen feed.
/// Contains: video player + overlay info + action buttons.
class VideoCard extends StatefulWidget {
  final VideoModel video;
  final bool isActive;
  final GuestSessionService sessionService;

  const VideoCard({
    super.key,
    required this.video,
    required this.isActive,
    required this.sessionService,
  });

  @override
  State<VideoCard> createState() => _VideoCardState();
}

class _VideoCardState extends State<VideoCard> {
  final VideoService _videoService = VideoService();
  late VideoModel _video;
  bool _viewRecorded = false;

  @override
  void initState() {
    super.initState();
    _video = widget.video;
    _checkLikeStatus();
    _checkSaveStatus();
  }

  Future<void> _checkLikeStatus() async {
    final liked = await _videoService.isVideoLiked(
      videoId: _video.id,
      sessionId: widget.sessionService.sessionId,
    );
    if (mounted) {
      setState(() {
        _video.isLiked = liked;
      });
    }
  }

  Future<void> _checkSaveStatus() async {
    final auth = context.read<AuthService>();
    if (!auth.isLoggedIn) return;
    final saved = await _videoService.isVideoSaved(
      videoId: _video.id,
      userId: auth.currentUser!.id,
    );
    if (mounted) {
      setState(() {
        _video.isSaved = saved;
      });
    }
  }

  void _onWatchProgress(int watchDurationMs) {
    if (!_viewRecorded && watchDurationMs > 2000) {
      _viewRecorded = true;
      _videoService.recordView(
        videoId: _video.id,
        sessionId: widget.sessionService.sessionId,
        watchDurationMs: watchDurationMs,
        completed: watchDurationMs > (_video.durationSeconds * 800),
      );
    }
  }

  Future<void> _toggleLike() async {
    final wasLiked = _video.isLiked;

    setState(() {
      _video.isLiked = !wasLiked;
      _video = _video.copyWith(
        likeCount: wasLiked ? _video.likeCount - 1 : _video.likeCount + 1,
        isLiked: !wasLiked,
      );
    });

    if (wasLiked) {
      await _videoService.unlikeVideo(
        videoId: _video.id,
        sessionId: widget.sessionService.sessionId,
      );
    } else {
      await _videoService.likeVideo(
        videoId: _video.id,
        sessionId: widget.sessionService.sessionId,
      );
    }
  }

  Future<void> _toggleSave() async {
    final auth = context.read<AuthService>();
    if (!auth.isLoggedIn) return;

    final wasSaved = _video.isSaved;
    setState(() {
      _video.isSaved = !wasSaved;
    });

    if (wasSaved) {
      await _videoService.unsaveVideo(
        videoId: _video.id,
        userId: auth.currentUser!.id,
      );
    } else {
      await _videoService.saveVideo(
        videoId: _video.id,
        userId: auth.currentUser!.id,
      );
    }
  }

  void _openComments() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => CommentsSheet(
        videoId: _video.id,
        sessionService: widget.sessionService,
        onCommentAdded: () {
          setState(() {
            _video = _video.copyWith(
              commentCount: _video.commentCount + 1,
            );
          });
        },
      ),
    );
  }

  void _openFollowTags() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => FollowTagsSheet(
        videoTags: _video.tags,
        sessionService: widget.sessionService,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: [
        // Video Player
        VideoPlayerWidget(
          playbackUrl: _video.playbackUrl,
          thumbnailUrl: _video.thumbnailUrl,
          shouldPlay: widget.isActive,
          onWatchProgress: _onWatchProgress,
        ),

        // Gradient overlay at bottom for readability
        Positioned(
          bottom: 0,
          left: 0,
          right: 0,
          height: 250,
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  Colors.black.withOpacity(0.8),
                ],
              ),
            ),
          ),
        ),

        // Bottom left: Caption + Creator + Tags
        Positioned(
          bottom: 16,
          left: 16,
          right: 80,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_video.creatorName != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    '@${_video.creatorName}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      shadows: [
                        Shadow(blurRadius: 6, color: Colors.black54),
                      ],
                    ),
                  ),
                ),
              if (_video.caption != null && _video.caption!.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    _video.caption!,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      height: 1.3,
                      shadows: [
                        Shadow(blurRadius: 6, color: Colors.black54),
                      ],
                    ),
                  ),
                ),
              if (_video.tags.isNotEmpty)
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: _video.tags.map((tag) {
                    return Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '#$tag',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    );
                  }).toList(),
                ),
            ],
          ),
        ),

        // Right side: Action buttons
        Positioned(
          right: 12,
          bottom: 100,
          child: VideoActionButtons(
            likeCount: _video.likeCount,
            commentCount: _video.commentCount,
            isLiked: _video.isLiked,
            isSaved: _video.isSaved,
            isLoggedIn: context.watch<AuthService>().isLoggedIn,
            onLike: _toggleLike,
            onComment: _openComments,
            onSave: _toggleSave,
            onFollowTags: _openFollowTags,
            shareUrl: _video.playbackUrl,
          ),
        ),
      ],
    );
  }
}
