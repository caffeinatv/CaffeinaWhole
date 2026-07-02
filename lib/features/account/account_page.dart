import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shimmer/shimmer.dart';
import '../../config/theme.dart';
import '../../core/models/video_model.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/video_service.dart';
import '../../core/services/guest_session_service.dart';
import 'saved_video_viewer.dart';

/// Account page — shows login prompt for guests, profile + saved videos for logged-in users.
class AccountPage extends StatefulWidget {
  final GuestSessionService sessionService;
  final VoidCallback? onSignedIn;

  const AccountPage({super.key, required this.sessionService, this.onSignedIn});

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  final VideoService _videoService = VideoService();
  List<VideoModel>? _savedVideos;
  bool _isLoadingSaved = false;

  @override
  void initState() {
    super.initState();
    _loadSavedVideos();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Reload when auth state changes (e.g. user just logged in)
    final auth = context.read<AuthService>();
    if (auth.isLoggedIn && _savedVideos == null && !_isLoadingSaved) {
      _loadSavedVideos();
    }
  }

  Future<void> _loadSavedVideos() async {
    final auth = context.read<AuthService>();
    if (!auth.isLoggedIn) return;

    setState(() => _isLoadingSaved = true);
    final videos = await _videoService.getSavedVideos(
      userId: auth.currentUser!.id,
    );
    if (mounted) {
      setState(() {
        _savedVideos = videos;
        _isLoadingSaved = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthService>(
      builder: (context, auth, _) {
        return Scaffold(
          backgroundColor: Colors.black,
          appBar: AppBar(
            backgroundColor: Colors.black,
            title: const Text(
              'Account',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 24),
            ),
            centerTitle: false,
            actions: auth.isLoggedIn
                ? [
                    IconButton(
                      onPressed: () => _confirmSignOut(context, auth),
                      icon: const Icon(Icons.logout, color: AppTheme.textSecondary),
                    ),
                  ]
                : null,
          ),
          body: auth.isLoggedIn
              ? _buildLoggedInView(auth)
              : _buildGuestView(context, auth),
        );
      },
    );
  }

  Widget _buildLoggedInView(AuthService auth) {
    return RefreshIndicator(
      onRefresh: _loadSavedVideos,
      color: AppTheme.primaryColor,
      backgroundColor: AppTheme.surfaceColor,
      child: CustomScrollView(
        slivers: [
          // Profile header
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                children: [
                  const SizedBox(height: 16),
                  // Avatar
                  Container(
                    width: 90,
                    height: 90,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFCC2233), Color(0xFF880011)],
                      ),
                      borderRadius: BorderRadius.circular(45),
                    ),
                    child: Center(
                      child: Text(
                        _getInitials(auth.displayName),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 32,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    auth.displayName ?? 'CaffeinaTv User',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (auth.email != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      auth.email!,
                      style: TextStyle(color: Colors.grey[500], fontSize: 14),
                    ),
                  ],
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),

          // Saved Videos section header
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  const Icon(Icons.bookmark, color: Colors.white, size: 20),
                  const SizedBox(width: 8),
                  const Text(
                    'Saved Videos',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (_savedVideos != null)
                    Text(
                      '${_savedVideos!.length}',
                      style: TextStyle(color: Colors.grey[500], fontSize: 14),
                    ),
                ],
              ),
            ),
          ),

          const SliverToBoxAdapter(
            child: SizedBox(height: 12),
          ),

          // Saved Videos grid
          _buildSavedVideosGrid(),

          // Bottom padding
          const SliverToBoxAdapter(
            child: SizedBox(height: 32),
          ),
        ],
      ),
    );
  }

  Widget _buildSavedVideosGrid() {
    if (_isLoadingSaved) {
      return _buildShimmerGrid();
    }

    if (_savedVideos == null || _savedVideos!.isEmpty) {
      return SliverToBoxAdapter(
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          padding: const EdgeInsets.symmetric(vertical: 48),
          decoration: BoxDecoration(
            color: AppTheme.surfaceColor,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.bookmark_border, color: Colors.grey[600], size: 48),
              const SizedBox(height: 12),
              Text(
                'No saved videos yet',
                style: TextStyle(color: Colors.grey[400], fontSize: 16, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 4),
              Text(
                'Tap the bookmark icon on any video to save it',
                style: TextStyle(color: Colors.grey[600], fontSize: 13),
              ),
            ],
          ),
        ),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          childAspectRatio: 9 / 16,
          crossAxisSpacing: 2,
          mainAxisSpacing: 2,
        ),
        delegate: SliverChildBuilderDelegate(
          (context, index) => _buildVideoTile(index),
          childCount: _savedVideos!.length,
        ),
      ),
    );
  }

  Widget _buildVideoTile(int index) {
    final video = _savedVideos![index];
    return GestureDetector(
      onTap: () async {
        await Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => SavedVideoViewer(
              videos: _savedVideos!,
              initialIndex: index,
              sessionService: widget.sessionService,
            ),
          ),
        );
        // Refresh saved videos when returning (user may have unsaved some)
        _loadSavedVideos();
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Thumbnail
            if (video.thumbnailUrl != null)
              Image.network(
                video.thumbnailUrl!,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(
                  color: AppTheme.surfaceColor,
                  child: const Icon(Icons.play_circle_outline, color: Colors.white24, size: 32),
                ),
              )
            else
              Container(
                color: AppTheme.surfaceColor,
                child: const Icon(Icons.play_circle_outline, color: Colors.white24, size: 32),
              ),

            // Bottom gradient
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              height: 40,
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.transparent, Colors.black.withOpacity(0.7)],
                  ),
                ),
              ),
            ),

            // View count
            Positioned(
              bottom: 4,
              left: 6,
              child: Row(
                children: [
                  const Icon(Icons.play_arrow, color: Colors.white, size: 14),
                  const SizedBox(width: 2),
                  Text(
                    _formatCount(video.viewCount),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShimmerGrid() {
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          childAspectRatio: 9 / 16,
          crossAxisSpacing: 2,
          mainAxisSpacing: 2,
        ),
        delegate: SliverChildBuilderDelegate(
          (context, _) => Shimmer.fromColors(
            baseColor: Colors.grey[900]!,
            highlightColor: Colors.grey[800]!,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.grey[900],
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          childCount: 6,
        ),
      ),
    );
  }

  String _formatCount(int count) {
    if (count >= 1000000) return '${(count / 1000000).toStringAsFixed(1)}M';
    if (count >= 1000) return '${(count / 1000).toStringAsFixed(1)}K';
    return count.toString();
  }

  Widget _buildGuestView(BuildContext context, AuthService auth) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Avatar placeholder
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: AppTheme.surfaceColor,
                borderRadius: BorderRadius.circular(50),
                border: Border.all(
                  color: AppTheme.dividerColor,
                  width: 2,
                ),
              ),
              child: const Icon(
                Icons.person_outline,
                color: AppTheme.textSecondary,
                size: 50,
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'Sign in to unlock',
              style: TextStyle(
                color: Colors.white,
                fontSize: 22,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Keep your likes, follows, and bookmarks\nacross all your devices',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.grey[500],
                fontSize: 14,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 32),

            // Sign in button — platform-specific
            if (Platform.isIOS)
              _AppleSignInButton(
                onPressed: () => _handleAppleSignIn(context, auth),
              )
            else
              _GoogleSignInButton(
                onPressed: () => _handleGoogleSignIn(context, auth),
              ),

            const SizedBox(height: 32),

            // Benefits list
            _buildBenefit(Icons.favorite, 'Persistent likes across devices'),
            const SizedBox(height: 12),
            _buildBenefit(Icons.bookmark, 'Save & bookmark videos'),
            const SizedBox(height: 12),
            _buildBenefit(Icons.tag, 'Sync followed topics'),
            const SizedBox(height: 12),
            _buildBenefit(Icons.chat_bubble, 'Comment with your name'),
          ],
        ),
      ),
    );
  }

  Widget _buildBenefit(IconData icon, String text) {
    return Row(
      children: [
        Icon(icon, color: const Color(0xFFCC2233), size: 20),
        const SizedBox(width: 12),
        Text(
          text,
          style: TextStyle(
            color: Colors.grey[400],
            fontSize: 14,
          ),
        ),
      ],
    );
  }

  Future<void> _handleAppleSignIn(BuildContext context, AuthService auth) async {
    try {
      await auth.signInWithApple();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Welcome to CaffeinaTv! 🎉'),
            behavior: SnackBarBehavior.floating,
          ),
        );
        widget.onSignedIn?.call();
        _loadSavedVideos();
      }
    } catch (e) {
      if (context.mounted) {
        // Don't show error if user just cancelled
        final msg = e.toString();
        if (!msg.contains('canceled') && !msg.contains('cancelled')) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Sign in failed: $msg'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    }
  }

  Future<void> _handleGoogleSignIn(BuildContext context, AuthService auth) async {
    try {
      await auth.signInWithGoogle();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Welcome to CaffeinaTv! 🎉'),
            behavior: SnackBarBehavior.floating,
          ),
        );
        widget.onSignedIn?.call();
        _loadSavedVideos();
      }
    } catch (e) {
      if (context.mounted) {
        final msg = e.toString();
        if (!msg.contains('canceled') && !msg.contains('cancelled')) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Sign in failed: $msg'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    }
  }

  Future<void> _confirmSignOut(BuildContext context, AuthService auth) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.surfaceColor,
        title: const Text('Sign Out?', style: TextStyle(color: Colors.white)),
        content: const Text(
          'You\'ll continue as a guest. Your data is safe and will be restored when you sign in again.',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sign Out', style: TextStyle(color: Color(0xFFCC2233))),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await auth.signOut();
      if (mounted) {
        setState(() {
          _savedVideos = null;
        });
      }
    }
  }

  String _getInitials(String? name) {
    if (name == null || name.isEmpty) return '?';
    final parts = name.trim().split(' ');
    if (parts.length >= 2) {
      return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
    }
    return parts.first[0].toUpperCase();
  }
}

/// Apple-styled sign-in button matching Apple's HIG.
class _AppleSignInButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _AppleSignInButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: Colors.black,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 0,
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.apple, size: 24),
            SizedBox(width: 8),
            Text(
              'Sign in with Apple',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Google-styled sign-in button.
class _GoogleSignInButton extends StatelessWidget {
  final VoidCallback onPressed;

  const _GoogleSignInButton({required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: Colors.black,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 0,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Google "G" logo
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(4),
              ),
              child: const Text(
                'G',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF4285F4),
                ),
              ),
            ),
            const SizedBox(width: 8),
            const Text(
              'Sign in with Google',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
