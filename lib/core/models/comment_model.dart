class CommentModel {
  final String id;
  final String videoId;
  final String? userId;
  final String? sessionId;
  final String displayName;
  final String content;
  final DateTime createdAt;

  CommentModel({
    required this.id,
    required this.videoId,
    this.userId,
    this.sessionId,
    this.displayName = 'Guest',
    required this.content,
    required this.createdAt,
  });

  factory CommentModel.fromJson(Map<String, dynamic> json) {
    return CommentModel(
      id: json['id'] as String,
      videoId: json['video_id'] as String,
      userId: json['user_id'] as String?,
      sessionId: json['session_id'] as String?,
      displayName: json['display_name'] as String? ?? 'Guest',
      content: json['content'] as String,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}
