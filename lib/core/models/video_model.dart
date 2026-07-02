import '../../config/bunny_config.dart';

class VideoModel {
  final String id;
  final String bunnyVideoId;
  final String playbackUrl;
  final String? thumbnailUrl;
  final String? caption;
  final String? creatorName;
  final String? creatorId;
  final int durationSeconds;
  final int likeCount;
  final int commentCount;
  final int viewCount;
  final DateTime? publishedAt;
  final List<String> tags;
  final double? score;

  // Local state
  bool isLiked;
  bool isSaved;

  VideoModel({
    required this.id,
    required this.bunnyVideoId,
    required this.playbackUrl,
    this.thumbnailUrl,
    this.caption,
    this.creatorName,
    this.creatorId,
    this.durationSeconds = 0,
    this.likeCount = 0,
    this.commentCount = 0,
    this.viewCount = 0,
    this.publishedAt,
    this.tags = const [],
    this.score,
    this.isLiked = false,
    this.isSaved = false,
  });

  factory VideoModel.fromJson(Map<String, dynamic> json) {
    final bunnyId = json['bunny_video_id'] as String;
    return VideoModel(
      id: json['id'] as String,
      bunnyVideoId: bunnyId,
      // Generate token-signed URLs at runtime
      playbackUrl: BunnyConfig.getPlaybackUrl(bunnyId),
      thumbnailUrl: BunnyConfig.getThumbnailUrl(bunnyId),
      caption: json['caption'] as String?,
      creatorName: json['creator_name'] as String?,
      creatorId: json['creator_id'] as String?,
      durationSeconds: json['duration_seconds'] as int? ?? 0,
      likeCount: json['like_count'] as int? ?? 0,
      commentCount: json['comment_count'] as int? ?? 0,
      viewCount: json['view_count'] as int? ?? 0,
      publishedAt: json['published_at'] != null
          ? DateTime.parse(json['published_at'] as String)
          : null,
      tags: json['tags'] != null
          ? List<String>.from(json['tags'] as List)
          : const [],
      score: json['score'] != null
          ? (json['score'] is num
              ? (json['score'] as num).toDouble()
              : double.tryParse(json['score'].toString()))
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'bunny_video_id': bunnyVideoId,
      'playback_url': playbackUrl,
      'thumbnail_url': thumbnailUrl,
      'caption': caption,
      'creator_name': creatorName,
      'creator_id': creatorId,
      'duration_seconds': durationSeconds,
      'like_count': likeCount,
      'comment_count': commentCount,
      'view_count': viewCount,
      'published_at': publishedAt?.toIso8601String(),
    };
  }

  VideoModel copyWith({
    int? likeCount,
    int? commentCount,
    bool? isLiked,
    bool? isSaved,
  }) {
    return VideoModel(
      id: id,
      bunnyVideoId: bunnyVideoId,
      playbackUrl: playbackUrl,
      thumbnailUrl: thumbnailUrl,
      caption: caption,
      creatorName: creatorName,
      creatorId: creatorId,
      durationSeconds: durationSeconds,
      likeCount: likeCount ?? this.likeCount,
      commentCount: commentCount ?? this.commentCount,
      viewCount: viewCount,
      publishedAt: publishedAt,
      tags: tags,
      score: score,
      isLiked: isLiked ?? this.isLiked,
      isSaved: isSaved ?? this.isSaved,
    );
  }
}
