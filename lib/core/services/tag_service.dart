import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/tag_model.dart';

/// Handles tag operations: listing, following, unfollowing.
class TagService {
  final _supabase = Supabase.instance.client;

  /// Get all available tags
  Future<List<TagModel>> getAllTags() async {
    final response = await _supabase
        .from('tags')
        .select()
        .order('name');

    return (response as List)
        .map((json) => TagModel.fromJson(json))
        .toList();
  }

  /// Get tags for a specific video
  Future<List<TagModel>> getVideoTags(String videoId) async {
    final response = await _supabase
        .from('video_tags')
        .select('tag_id, tags(id, name)')
        .eq('video_id', videoId);

    return (response as List).map((json) {
      return TagModel.fromJson(json['tags'] as Map<String, dynamic>);
    }).toList();
  }

  /// Get followed tags for a session/user
  Future<List<int>> getFollowedTagIds({
    String? userId,
    required String sessionId,
  }) async {
    var query = _supabase.from('user_followed_tags').select('tag_id');

    if (userId != null) {
      query = query.eq('user_id', userId);
    } else {
      query = query.eq('session_id', sessionId);
    }

    final response = await query;
    return (response as List)
        .map((json) => json['tag_id'] as int)
        .toList();
  }

  /// Follow a tag
  Future<bool> followTag({
    required int tagId,
    String? userId,
    required String sessionId,
  }) async {
    try {
      await _supabase.from('user_followed_tags').insert({
        'tag_id': tagId,
        'user_id': userId,
        'session_id': sessionId,
      });
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Unfollow a tag
  Future<bool> unfollowTag({
    required int tagId,
    String? userId,
    required String sessionId,
  }) async {
    try {
      var query = _supabase
          .from('user_followed_tags')
          .delete()
          .eq('tag_id', tagId);

      if (userId != null) {
        query = query.eq('user_id', userId);
      } else {
        query = query.eq('session_id', sessionId);
      }

      await query;
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Check if user has any followed tags
  Future<bool> hasFollowedTags({
    String? userId,
    required String sessionId,
  }) async {
    final ids = await getFollowedTagIds(
      userId: userId,
      sessionId: sessionId,
    );
    return ids.isNotEmpty;
  }
}
