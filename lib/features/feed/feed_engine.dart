import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../core/models/video_model.dart';

/// The Feed Engine — isolated algorithm layer.
/// Reads configurable weights from the database.
/// NO hardcoded algorithm logic in UI code.
class FeedEngine {
  final _supabase = Supabase.instance.client;

  Map<String, double> _weights = {};

  /// Load algorithm weights from feed_algorithm_config table
  Future<void> loadWeights() async {
    try {
      final response = await _supabase
          .from('feed_algorithm_config')
          .select();

      _weights = {};
      for (final row in response) {
        final val = row['value'];
        _weights[row['key'] as String] = val is num
            ? val.toDouble()
            : double.tryParse(val.toString()) ?? 1.0;
      }
      debugPrint('FeedEngine: Loaded ${_weights.length} weights');
    } catch (e) {
      debugPrint('FeedEngine: Failed to load weights: $e');
    }
  }

  double getWeight(String key, [double defaultValue = 1.0]) {
    return _weights[key] ?? defaultValue;
  }

  /// Fetch the "For You" feed using the server-side scoring function
  Future<List<VideoModel>> getForYouFeed({
    String? userId,
    required String sessionId,
    int limit = 10,
    int offset = 0,
  }) async {
    try {
      debugPrint('FeedEngine: Fetching For You feed (session=$sessionId, offset=$offset)');
      final response = await _supabase.rpc('get_for_you_feed', params: {
        'p_session_id': sessionId,
        'p_user_id': userId,
        'p_limit': limit,
        'p_offset': offset,
      });

      final videos = (response as List)
          .map((json) => VideoModel.fromJson(json as Map<String, dynamic>))
          .toList();
      debugPrint('FeedEngine: Got ${videos.length} videos from RPC');
      return videos;
    } catch (e) {
      debugPrint('FeedEngine: RPC failed: $e');
      // Fallback: simple chronological fetch
      return _fallbackFeed(limit: limit, offset: offset);
    }
  }

  /// Fetch the "Following" feed — videos with tags the user follows
  Future<List<VideoModel>> getFollowingFeed({
    String? userId,
    required String sessionId,
    int limit = 10,
    int offset = 0,
  }) async {
    try {
      final response = await _supabase.rpc('get_following_feed', params: {
        'p_session_id': sessionId,
        'p_user_id': userId,
        'p_limit': limit,
        'p_offset': offset,
      });

      return (response as List)
          .map((json) => VideoModel.fromJson(json as Map<String, dynamic>))
          .toList();
    } catch (e) {
      debugPrint('FeedEngine: Following feed failed: $e');
      return [];
    }
  }

  /// Fallback feed: simple chronological fetch from videos table
  Future<List<VideoModel>> _fallbackFeed({
    int limit = 10,
    int offset = 0,
  }) async {
    try {
      debugPrint('FeedEngine: Using fallback feed');
      final response = await _supabase
          .from('videos')
          .select()
          .eq('is_published', true)
          .order('published_at', ascending: false)
          .range(offset, offset + limit - 1);

      final videos = (response as List)
          .map((json) {
            json['tags'] = <String>[];
            return VideoModel.fromJson(json as Map<String, dynamic>);
          })
          .toList();
      debugPrint('FeedEngine: Fallback got ${videos.length} videos');
      return videos;
    } catch (e) {
      debugPrint('FeedEngine: Fallback also failed: $e');
      return [];
    }
  }
}
