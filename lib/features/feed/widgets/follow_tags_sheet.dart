import 'package:flutter/material.dart';
import '../../../core/models/tag_model.dart';
import '../../../core/services/tag_service.dart';
import '../../../core/services/guest_session_service.dart';
import '../../../config/theme.dart';

/// Bottom sheet to follow/unfollow tags from a video.
class FollowTagsSheet extends StatefulWidget {
  final List<String> videoTags;
  final GuestSessionService sessionService;

  const FollowTagsSheet({
    super.key,
    required this.videoTags,
    required this.sessionService,
  });

  @override
  State<FollowTagsSheet> createState() => _FollowTagsSheetState();
}

class _FollowTagsSheetState extends State<FollowTagsSheet> {
  final TagService _tagService = TagService();
  List<TagModel> _tags = [];
  Set<int> _followedTagIds = {};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTags();
  }

  Future<void> _loadTags() async {
    final allTags = await _tagService.getAllTags();
    final followedIds = await _tagService.getFollowedTagIds(
      sessionId: widget.sessionService.sessionId,
    );

    // Filter to show only tags relevant to this video
    final videoTags = allTags.where((t) =>
      widget.videoTags.contains(t.name)
    ).toList();

    // If no video tags match, show all tags
    final displayTags = videoTags.isEmpty ? allTags : videoTags;

    if (mounted) {
      setState(() {
        _tags = displayTags;
        _followedTagIds = followedIds.toSet();
        for (var tag in _tags) {
          tag.isFollowed = _followedTagIds.contains(tag.id);
        }
        _isLoading = false;
      });
    }
  }

  Future<void> _toggleTag(TagModel tag) async {
    final sessionId = widget.sessionService.sessionId;

    if (tag.isFollowed) {
      await _tagService.unfollowTag(
        tagId: tag.id,
        sessionId: sessionId,
      );
    } else {
      await _tagService.followTag(
        tagId: tag.id,
        sessionId: sessionId,
      );
    }

    setState(() {
      tag.isFollowed = !tag.isFollowed;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.5,
      decoration: const BoxDecoration(
        color: AppTheme.surfaceColor,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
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
          const Padding(
            padding: EdgeInsets.all(16),
            child: Text(
              'Follow Topics',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          const Divider(color: AppTheme.dividerColor, height: 1),
          Expanded(
            child: _isLoading
                ? const Center(
                    child: CircularProgressIndicator(
                      color: AppTheme.primaryColor,
                    ),
                  )
                : _tags.isEmpty
                    ? const Center(
                        child: Text(
                          'No tags available',
                          style: TextStyle(color: AppTheme.textSecondary),
                        ),
                      )
                    : ListView.builder(
                        itemCount: _tags.length,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 8,
                        ),
                        itemBuilder: (context, index) {
                          final tag = _tags[index];
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: AppTheme.cardColor,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: const Icon(
                                Icons.tag,
                                color: AppTheme.primaryColor,
                              ),
                            ),
                            title: Text(
                              tag.name,
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            trailing: GestureDetector(
                              onTap: () => _toggleTag(tag),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 20,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: tag.isFollowed
                                      ? AppTheme.cardColor
                                      : AppTheme.primaryColor,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  tag.isFollowed ? 'Following' : 'Follow',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
