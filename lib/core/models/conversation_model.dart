class ConversationModel {
  final String id;
  final String otherUserId;
  final String otherUserName;
  final String? lastMessageText;
  final DateTime? lastMessageAt;
  final DateTime createdAt;

  ConversationModel({
    required this.id,
    required this.otherUserId,
    required this.otherUserName,
    this.lastMessageText,
    this.lastMessageAt,
    required this.createdAt,
  });

  factory ConversationModel.fromJson(Map<String, dynamic> json, String currentUserId) {
    final isUserOne = json['user_one'] == currentUserId;
    final otherProfile = isUserOne ? json['user_two_profile'] : json['user_one_profile'];

    return ConversationModel(
      id: json['id'] as String,
      otherUserId: isUserOne ? json['user_two'] as String : json['user_one'] as String,
      otherUserName: otherProfile?['display_name'] as String? ?? 'User',
      lastMessageText: json['last_message_text'] as String?,
      lastMessageAt: json['last_message_at'] != null
          ? DateTime.parse(json['last_message_at'] as String)
          : null,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}
