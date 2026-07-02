import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/video_model.dart';
import '../models/comment_model.dart';

/// Handles all video-related database operations.
class VideoService {
  final _supabase = Supabase.instance.client;

  /// Fetch videos for the Explore page (chronological, paginated)
  Future<List<VideoModel>> getExploreVideos({
    int limit = 20,
    int offset = 0,
  }) async {
    final response = await _supabase
        .from('videos')
        .select('*, video_tags(tag_id, tags(name))')
        .eq('is_published', true)
        .order('published_at', ascending: false)
        .range(offset, offset + limit - 1);

    return (response as List).map((json) {
      // Extract tag names from the join
      final tagNames = <String>[];
      if (json['video_tags'] != null) {
        for (final vt in json['video_tags']) {
          if (vt['tags'] != null && vt['tags']['name'] != null) {
            tagNames.add(vt['tags']['name'] as String);
          }
        }
      }
      json['tags'] = tagNames;
      return VideoModel.fromJson(json);
    }).toList();
  }

  /// Like a video (guest or authenticated)
  Future<bool> likeVideo({
    required String videoId,
    String? userId,
    required String sessionId,
  }) async {
    try {
      await _supabase.from('video_likes').insert({
        'video_id': videoId,
        'user_id': userId,
        'session_id': sessionId,
      });
      // Increment counter
      await _supabase.rpc('increment_video_counter', params: {
        'p_video_id': videoId,
        'p_column': 'like_count',
      });
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Unlike a video
  Future<bool> unlikeVideo({
    required String videoId,
    String? userId,
    required String sessionId,
  }) async {
    try {
      var query = _supabase
          .from('video_likes')
          .delete()
          .eq('video_id', videoId);

      if (userId != null) {
        query = query.eq('user_id', userId);
      } else {
        query = query.eq('session_id', sessionId);
      }

      await query;
      // Decrement counter
      await _supabase.rpc('decrement_video_counter', params: {
        'p_video_id': videoId,
        'p_column': 'like_count',
      });
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Check if user/session liked a video
  Future<bool> isVideoLiked({
    required String videoId,
    String? userId,
    required String sessionId,
  }) async {
    try {
      var query = _supabase
          .from('video_likes')
          .select('id')
          .eq('video_id', videoId);

      if (userId != null) {
        query = query.eq('user_id', userId);
      } else {
        query = query.eq('session_id', sessionId);
      }

      final response = await query.maybeSingle();
      return response != null;
    } catch (e) {
      return false;
    }
  }

  /// Get comments for a video
  Future<List<CommentModel>> getComments({
    required String videoId,
    int limit = 50,
    int offset = 0,
  }) async {
    final response = await _supabase
        .from('video_comments')
        .select()
        .eq('video_id', videoId)
        .order('created_at', ascending: false)
        .range(offset, offset + limit - 1);

    return (response as List)
        .map((json) => CommentModel.fromJson(json))
        .toList();
  }

  /// Post a comment
  Future<CommentModel?> postComment({
    required String videoId,
    required String content,
    String? userId,
    required String sessionId,
    String displayName = 'Guest',
  }) async {
    try {
      final response = await _supabase
          .from('video_comments')
          .insert({
            'video_id': videoId,
            'user_id': userId,
            'session_id': sessionId,
            'display_name': displayName,
            'content': content,
          })
          .select()
          .single();

      // Increment counter
      await _supabase.rpc('increment_video_counter', params: {
        'p_video_id': videoId,
        'p_column': 'comment_count',
      });

      return CommentModel.fromJson(response);
    } catch (e) {
      return null;
    }
  }

  /// Record a video view
  Future<void> recordView({
    required String videoId,
    String? userId,
    required String sessionId,
    int watchDurationMs = 0,
    bool completed = false,
  }) async {
    try {
      await _supabase.from('video_views').insert({
        'video_id': videoId,
        'user_id': userId,
        'session_id': sessionId,
        'watch_duration_ms': watchDurationMs,
        'completed': completed,
      });
      // Increment view counter
      await _supabase.rpc('increment_video_counter', params: {
        'p_video_id': videoId,
        'p_column': 'view_count',
      });
    } catch (e) {
      // Silently fail for view tracking
    }
  }

  /// Save a video (auth users only)
  Future<bool> saveVideo({
    required String videoId,
    required String userId,
  }) async {
    try {
      await _supabase.from('video_saves').insert({
        'video_id': videoId,
        'user_id': userId,
      });
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Unsave a video
  Future<bool> unsaveVideo({
    required String videoId,
    required String userId,
  }) async {
    try {
      await _supabase
          .from('video_saves')
          .delete()
          .eq('video_id', videoId)
          .eq('user_id', userId);
      return true;
    } catch (e) {
      return false;
    }
  }

  /// Check if user saved a video
  Future<bool> isVideoSaved({
    required String videoId,
    required String userId,
  }) async {
    try {
      final response = await _supabase
          .from('video_saves')
          .select('id')
          .eq('video_id', videoId)
          .eq('user_id', userId)
          .maybeSingle();
      return response != null;
    } catch (e) {
      return false;
    }
  }
  /// Fetch all saved videos for a user (joined with full video data)
  Future<List<VideoModel>> getSavedVideos({
    required String userId,
  }) async {
    try {
      final response = await _supabase
          .from('video_saves')
          .select('created_at, videos(*, video_tags(tag_id, tags(name)))')
          .eq('user_id', userId)
          .order('created_at', ascending: false);

      final videos = <VideoModel>[];
      for (final row in (response as List)) {
        final videoJson = row['videos'] as Map<String, dynamic>?;
        if (videoJson == null) continue;

        // Extract tag names from the join
        final tagNames = <String>[];
        if (videoJson['video_tags'] != null) {
          for (final vt in videoJson['video_tags']) {
            if (vt['tags'] != null && vt['tags']['name'] != null) {
              tagNames.add(vt['tags']['name'] as String);
            }
          }
        }
        videoJson['tags'] = tagNames;

        final video = VideoModel.fromJson(videoJson);
        video.isSaved = true;
        videos.add(video);
      }
      return videos;
    } catch (e) {
      return [];
    }
  }
  /// Fetch a single video by ID (for notification deep-linking)
  Future<VideoModel?> getVideoById({required String videoId}) async {
    try {
      final response = await _supabase
          .from('videos')
          .select('*, video_tags(tag_id, tags(name))')
          .eq('id', videoId)
          .maybeSingle();

      if (response == null) return null;

      final tagNames = <String>[];
      if (response['video_tags'] != null) {
        for (final vt in response['video_tags']) {
          if (vt['tags'] != null && vt['tags']['name'] != null) {
            tagNames.add(vt['tags']['name'] as String);
          }
        }
      }
      response['tags'] = tagNames;
      return VideoModel.fromJson(response);
    } catch (e) {
      return null;
    }
  }
}
