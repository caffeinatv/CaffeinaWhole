import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import 'package:shimmer/shimmer.dart';

/// A fullscreen video player widget for HLS streaming via Bunny Stream.
/// Supports auto-play, pause on scroll away, and tap-to-toggle.
class VideoPlayerWidget extends StatefulWidget {
  final String playbackUrl;
  final String? thumbnailUrl;
  final bool shouldPlay;
  final Function(int watchDurationMs)? onWatchProgress;

  const VideoPlayerWidget({
    super.key,
    required this.playbackUrl,
    this.thumbnailUrl,
    this.shouldPlay = false,
    this.onWatchProgress,
  });

  @override
  State<VideoPlayerWidget> createState() => _VideoPlayerWidgetState();
}

class _VideoPlayerWidgetState extends State<VideoPlayerWidget> {
  late VideoPlayerController _controller;
  bool _isInitialized = false;
  bool _isPaused = false;
  bool _showPauseIcon = false;
  int _watchStartMs = 0;

  @override
  void initState() {
    super.initState();
    _initializePlayer();
  }

  Future<void> _initializePlayer() async {
    _controller = VideoPlayerController.networkUrl(
      Uri.parse(widget.playbackUrl),
      videoPlayerOptions: VideoPlayerOptions(mixWithOthers: true),
    );

    try {
      await _controller.initialize();
      _controller.setLooping(true);
      _controller.setVolume(1.0);

      if (mounted) {
        setState(() => _isInitialized = true);
        if (widget.shouldPlay) {
          _controller.play();
          _watchStartMs = DateTime.now().millisecondsSinceEpoch;
        }
      }
    } catch (e) {
      debugPrint('Video init error: $e');
    }
  }

  @override
  void didUpdateWidget(VideoPlayerWidget oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (widget.shouldPlay != oldWidget.shouldPlay) {
      if (widget.shouldPlay && !_isPaused) {
        _controller.play();
        _watchStartMs = DateTime.now().millisecondsSinceEpoch;
      } else {
        _reportWatchDuration();
        _controller.pause();
      }
    }
  }

  void _reportWatchDuration() {
    if (_watchStartMs > 0 && widget.onWatchProgress != null) {
      final duration = DateTime.now().millisecondsSinceEpoch - _watchStartMs;
      widget.onWatchProgress!(duration);
      _watchStartMs = 0;
    }
  }

  void _togglePlayPause() {
    setState(() {
      if (_controller.value.isPlaying) {
        _controller.pause();
        _isPaused = true;
        _showPauseIcon = true;
      } else {
        _controller.play();
        _isPaused = false;
        _showPauseIcon = false;
      }
    });

    if (_showPauseIcon) {
      Future.delayed(const Duration(seconds: 2), () {
        if (mounted && _isPaused) {
          setState(() => _showPauseIcon = true);
        }
      });
    }
  }

  @override
  void dispose() {
    _reportWatchDuration();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _togglePlayPause,
      child: Container(
        color: Colors.black,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Layer 1: Thumbnail — always present as instant placeholder
            _buildThumbnailLayer(),

            // Layer 2: Live video — fades in once initialized
            if (_isInitialized)
              AnimatedOpacity(
                opacity: 1.0,
                duration: const Duration(milliseconds: 300),
                child: SizedBox.expand(
                  child: FittedBox(
                    fit: BoxFit.cover,
                    child: SizedBox(
                      width: _controller.value.size.width,
                      height: _controller.value.size.height,
                      child: VideoPlayer(_controller),
                    ),
                  ),
                ),
              ),

            // Loading spinner — only while video is not yet ready
            if (!_isInitialized)
              Positioned(
                bottom: 80,
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Colors.white.withOpacity(0.7),
                  ),
                ),
              ),

            // Pause icon overlay
            if (_showPauseIcon && _isPaused)
              AnimatedOpacity(
                opacity: _isPaused ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 200),
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.5),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.play_arrow_rounded,
                    color: Colors.white,
                    size: 60,
                  ),
                ),
              ),

            // Progress indicator at bottom
            if (_isInitialized)
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: VideoProgressIndicator(
                  _controller,
                  allowScrubbing: true,
                  colors: const VideoProgressColors(
                    playedColor: Colors.white,
                    bufferedColor: Colors.white24,
                    backgroundColor: Colors.transparent,
                  ),
                  padding: EdgeInsets.zero,
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// Shows the thumbnail image instantly (from cache or network).
  /// Falls back to a dark shimmer if no thumbnail URL is available.
  Widget _buildThumbnailLayer() {
    if (widget.thumbnailUrl != null && widget.thumbnailUrl!.isNotEmpty) {
      return SizedBox.expand(
        child: Image.network(
          widget.thumbnailUrl!,
          fit: BoxFit.cover,
          // Use a frame builder to fade the image in smoothly once loaded
          frameBuilder: (context, child, frame, wasSynchronouslyLoaded) {
            if (wasSynchronouslyLoaded || frame != null) {
              return child;
            }
            // While the image hasn't decoded yet, show black
            return Container(color: Colors.black);
          },
          errorBuilder: (context, error, stackTrace) {
            return Container(color: Colors.black);
          },
        ),
      );
    }

    // Fallback: subtle shimmer when no thumbnail is available
    return Shimmer.fromColors(
      baseColor: Colors.grey[900]!,
      highlightColor: Colors.grey[800]!,
      child: Container(
        color: Colors.grey[900],
        child: const Center(
          child: Icon(
            Icons.play_circle_outline,
            color: Colors.white24,
            size: 80,
          ),
        ),
      ),
    );
  }
}
