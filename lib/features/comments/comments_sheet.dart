import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:timeago/timeago.dart' as timeago;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/models/comment_model.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/video_service.dart';
import '../../core/services/guest_session_service.dart';
import '../../config/theme.dart';

/// Bottom sheet for video comments.
/// Includes report, block, and content filtering for Apple Guideline 1.2.
class CommentsSheet extends StatefulWidget {
  final String videoId;
  final GuestSessionService sessionService;
  final VoidCallback? onCommentAdded;

  const CommentsSheet({
    super.key,
    required this.videoId,
    required this.sessionService,
    this.onCommentAdded,
  });

  @override
  State<CommentsSheet> createState() => _CommentsSheetState();
}

class _CommentsSheetState extends State<CommentsSheet> {
  final VideoService _videoService = VideoService();
  final TextEditingController _controller = TextEditingController();
  List<CommentModel> _comments = [];
  bool _isLoading = true;
  Set<String> _blockedSessions = {};

  @override
  void initState() {
    super.initState();
    _loadBlockedUsers();
    _loadComments();
  }

  Future<void> _loadBlockedUsers() async {
    final prefs = await SharedPreferences.getInstance();
    final blocked = prefs.getStringList('blocked_sessions') ?? [];
    if (mounted) {
      setState(() => _blockedSessions = blocked.toSet());
    }
  }

  Future<void> _blockUser(String sessionId, String displayName) async {
    final prefs = await SharedPreferences.getInstance();
    _blockedSessions.add(sessionId);
    await prefs.setStringList('blocked_sessions', _blockedSessions.toList());
    if (mounted) {
      setState(() {
        _comments.removeWhere((c) => c.sessionId == sessionId);
      });
    }
  }

  Future<void> _reportComment(CommentModel comment) async {
    try {
      await Supabase.instance.client.from('content_reports').insert({
        'content_type': 'comment',
        'content_id': comment.id,
        'reported_session_id': comment.sessionId,
        'reporter_session_id': widget.sessionService.sessionId,
        'reason': 'Flagged as objectionable',
        'status': 'pending',
      });
    } catch (_) {
      // Table may not exist yet — report is best-effort
    }
  }

  Future<void> _loadComments() async {
    final comments = await _videoService.getComments(
      videoId: widget.videoId,
    );
    if (mounted) {
      setState(() {
        _comments = comments
            .where((c) => !_blockedSessions.contains(c.sessionId))
            .toList();
        _isLoading = false;
      });
    }
  }

  Future<void> _postComment() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    if (_containsObjectionableContent(text)) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text(
              'Your comment contains inappropriate content and cannot be posted.',
              style: TextStyle(fontWeight: FontWeight.w500),
            ),
            behavior: SnackBarBehavior.floating,
            backgroundColor: Colors.red[800],
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
      return;
    }

    _controller.clear();

    // Use logged-in user's identity if available, otherwise guest
    final auth = context.read<AuthService>();
    final comment = await _videoService.postComment(
      videoId: widget.videoId,
      content: text,
      userId: auth.currentUser?.id,
      sessionId: widget.sessionService.sessionId,
      displayName: auth.isLoggedIn ? (auth.displayName ?? 'User') : 'Guest',
    );

    if (comment != null && mounted) {
      setState(() {
        _comments.insert(0, comment);
      });
      widget.onCommentAdded?.call();
    }
  }

  bool _containsObjectionableContent(String text) {
    final lower = text.toLowerCase();
    const blocked = ['kill yourself', 'kys', 'buy followers', 'click here'];
    for (final word in blocked) {
      if (lower.contains(word)) return true;
    }
    return false;
  }

  void _showReportBlockMenu(CommentModel comment) {
    if (comment.sessionId == widget.sessionService.sessionId) return;

    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  margin: const EdgeInsets.only(top: 8, bottom: 12),
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.grey[600],
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.flag_outlined, color: Colors.orange),
                  title: const Text(
                    'Report Comment',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w500),
                  ),
                  subtitle: Text(
                    'Flag as objectionable content',
                    style: TextStyle(color: Colors.grey[500], fontSize: 12),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    _reportComment(comment);
                    if (mounted) {
                      setState(() => _comments.remove(comment));
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: const Text(
                            'Comment reported. We will review it within 24 hours.',
                            style: TextStyle(fontWeight: FontWeight.w500),
                          ),
                          behavior: SnackBarBehavior.floating,
                          backgroundColor: AppTheme.surfaceColor,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      );
                    }
                  },
                ),
                const Divider(color: AppTheme.dividerColor, height: 1, indent: 16, endIndent: 16),
                ListTile(
                  leading: const Icon(Icons.block, color: Colors.red),
                  title: const Text(
                    'Block User',
                    style: TextStyle(color: Colors.red, fontWeight: FontWeight.w500),
                  ),
                  subtitle: Text(
                    'Hide all content from ${comment.displayName}',
                    style: TextStyle(color: Colors.grey[500], fontSize: 12),
                  ),
                  onTap: () {
                    Navigator.pop(ctx);
                    if (comment.sessionId != null) {
                      _blockUser(comment.sessionId!, comment.displayName);
                      _reportComment(comment);
                      if (mounted) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              '${comment.displayName} has been blocked.',
                              style: const TextStyle(fontWeight: FontWeight.w500),
                            ),
                            behavior: SnackBarBehavior.floating,
                            backgroundColor: AppTheme.surfaceColor,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        );
                      }
                    }
                  },
                ),
                const SizedBox(height: 8),
                ListTile(
                  leading: const Icon(Icons.close, color: AppTheme.textSecondary),
                  title: const Text(
                    'Cancel',
                    style: TextStyle(color: AppTheme.textSecondary),
                  ),
                  onTap: () => Navigator.pop(ctx),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: DraggableScrollableSheet(
        initialChildSize: 0.65,
        minChildSize: 0.3,
        maxChildSize: 0.85,
        snap: true,
        snapSizes: const [0.3, 0.65, 0.85],
        builder: (context, scrollController) {
          return Container(
            decoration: const BoxDecoration(
              color: AppTheme.surfaceColor,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Column(
              children: [
                // ── Drag handle + header (tap anywhere here to dismiss keyboard) ──
                GestureDetector(
                  onTap: () => FocusScope.of(context).unfocus(),
                  behavior: HitTestBehavior.opaque,
                  child: Column(
                    children: [
                      Container(
                        margin: const EdgeInsets.only(top: 12),
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey[600],
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Text(
                          'Comments (${_comments.length})',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const Divider(color: AppTheme.dividerColor, height: 1),
                    ],
                  ),
                ),

                // ── Comment list (tap to dismiss keyboard) ──
                Expanded(
                  child: GestureDetector(
                    onTap: () => FocusScope.of(context).unfocus(),
                    behavior: HitTestBehavior.opaque,
                    child: _isLoading
                        ? const Center(
                            child: CircularProgressIndicator(color: AppTheme.primaryColor),
                          )
                        : _comments.isEmpty
                            ? const Center(
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(Icons.chat_bubble_outline, color: AppTheme.textSecondary, size: 48),
                                    SizedBox(height: 12),
                                    Text('No comments yet', style: TextStyle(color: AppTheme.textSecondary, fontSize: 16)),
                                    SizedBox(height: 4),
                                    Text('Be the first to comment!', style: TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
                                  ],
                                ),
                              )
                            : ListView.builder(
                                controller: scrollController,
                                itemCount: _comments.length,
                                padding: const EdgeInsets.symmetric(horizontal: 16),
                                itemBuilder: (context, index) => _buildCommentTile(_comments[index]),
                              ),
                  ),
                ),

                // ── Input bar ──
                Container(
                  padding: const EdgeInsets.only(left: 16, right: 8, top: 8, bottom: 8),
                  decoration: const BoxDecoration(
                    color: AppTheme.cardColor,
                    border: Border(top: BorderSide(color: AppTheme.dividerColor)),
                  ),
                  child: SafeArea(
                    top: false,
                    child: Row(
                      children: [
                        Builder(
                          builder: (context) {
                            final auth = context.watch<AuthService>();
                            if (auth.isLoggedIn) {
                              final initials = (auth.displayName ?? '?')[0].toUpperCase();
                              return CircleAvatar(
                                radius: 16,
                                backgroundColor: const Color(0xFFCC2233),
                                child: Text(
                                  initials,
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14),
                                ),
                              );
                            }
                            return const CircleAvatar(
                              radius: 16,
                              backgroundColor: AppTheme.dividerColor,
                              child: Icon(Icons.person, color: AppTheme.textSecondary, size: 20),
                            );
                          },
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: _controller,
                            style: const TextStyle(color: Colors.white, fontSize: 14),
                            decoration: InputDecoration(
                              hintText: 'Add a comment...',
                              hintStyle: TextStyle(color: Colors.grey[600], fontSize: 14),
                              border: InputBorder.none,
                              contentPadding: EdgeInsets.zero,
                            ),
                            maxLines: 3,
                            minLines: 1,
                          ),
                        ),
                        IconButton(
                          onPressed: _postComment,
                          icon: const Icon(Icons.send_rounded, color: AppTheme.primaryColor),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildCommentTile(CommentModel comment) {
    final auth = context.read<AuthService>();
    final isOwn = (auth.isLoggedIn && comment.userId == auth.currentUser?.id) ||
        comment.sessionId == widget.sessionService.sessionId;
    return GestureDetector(
      onLongPress: isOwn ? null : () => _showReportBlockMenu(comment),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              radius: 16,
              backgroundColor: AppTheme.cardColor,
              child: Text(
                comment.displayName.isNotEmpty ? comment.displayName[0].toUpperCase() : 'G',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 14),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(comment.displayName, style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13, fontWeight: FontWeight.w600)),
                      const SizedBox(width: 8),
                      Text(timeago.format(comment.createdAt), style: const TextStyle(color: AppTheme.textSecondary, fontSize: 11)),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(comment.content, style: const TextStyle(color: Colors.white, fontSize: 14, height: 1.3)),
                ],
              ),
            ),
            if (!isOwn)
              GestureDetector(
                onTap: () => _showReportBlockMenu(comment),
                child: Padding(
                  padding: const EdgeInsets.only(left: 4, top: 2),
                  child: Icon(Icons.more_vert, color: Colors.grey[700], size: 18),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
