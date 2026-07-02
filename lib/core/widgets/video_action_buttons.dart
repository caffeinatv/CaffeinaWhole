import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../../config/theme.dart';

/// Right-side action buttons overlay for each video.
/// Order: Follow Tags (+) → Like → Comments → Save → Share
class VideoActionButtons extends StatelessWidget {
  final int likeCount;
  final int commentCount;
  final bool isLiked;
  final bool isSaved;
  final bool isLoggedIn;
  final VoidCallback onLike;
  final VoidCallback onComment;
  final VoidCallback onSave;
  final VoidCallback onFollowTags;
  final String shareUrl;

  const VideoActionButtons({
    super.key,
    required this.likeCount,
    required this.commentCount,
    this.isLiked = false,
    this.isSaved = false,
    this.isLoggedIn = false,
    required this.onLike,
    required this.onComment,
    required this.onSave,
    required this.onFollowTags,
    this.shareUrl = '',
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // 1. Follow Tags Button (Red +)
        _ActionButton(
          icon: Icons.add_circle,
          label: 'Follow',
          color: AppTheme.primaryColor,
          iconSize: 40,
          onTap: onFollowTags,
        ),
        const SizedBox(height: 20),

        // 2. Like Button
        _ActionButton(
          icon: isLiked ? Icons.favorite : Icons.favorite_border,
          label: _formatCount(likeCount),
          color: isLiked ? AppTheme.primaryColor : Colors.white,
          onTap: onLike,
        ),
        const SizedBox(height: 20),

        // 3. Comments
        _ActionButton(
          icon: Icons.chat_bubble_outline,
          label: _formatCount(commentCount),
          color: Colors.white,
          onTap: onComment,
        ),
        const SizedBox(height: 20),

        // 4. Save (auth only)
        _ActionButton(
          icon: isSaved ? Icons.bookmark : Icons.bookmark_border,
          label: 'Save',
          color: isSaved ? AppTheme.warningColor : Colors.white,
          onTap: () {
            if (!isLoggedIn) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Login to save videos'),
                  behavior: SnackBarBehavior.floating,
                ),
              );
              return;
            }
            onSave();
          },
        ),
        const SizedBox(height: 20),

        // 5. Share
        _ActionButton(
          icon: Icons.reply,
          label: 'Share',
          color: Colors.white,
          isFlipped: true,
          onTap: () async {
            final text = shareUrl.isNotEmpty
                ? 'Check out this video on CaffeinaTv! 🎬\n$shareUrl'
                : 'Check out CaffeinaTv — Notizie in 60 secondi! 🎬';
            await SharePlus.instance.share(ShareParams(text: text));
          },
        ),
      ],
    );
  }

  String _formatCount(int count) {
    if (count >= 1000000) {
      return '${(count / 1000000).toStringAsFixed(1)}M';
    }
    if (count >= 1000) {
      return '${(count / 1000).toStringAsFixed(1)}K';
    }
    return count.toString();
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final double iconSize;
  final bool isFlipped;
  final VoidCallback onTap;

  const _ActionButton({
    required this.icon,
    required this.label,
    this.color = Colors.white,
    this.iconSize = 32,
    this.isFlipped = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Transform(
            alignment: Alignment.center,
            transform: isFlipped
                ? (Matrix4.identity()..scale(-1.0, 1.0, 1.0))
                : Matrix4.identity(),
            child: Icon(
              icon,
              color: color,
              size: iconSize,
              shadows: const [
                Shadow(
                  blurRadius: 8,
                  color: Colors.black54,
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: color,
              fontSize: 11,
              fontWeight: FontWeight.w500,
              shadows: const [
                Shadow(
                  blurRadius: 6,
                  color: Colors.black54,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
