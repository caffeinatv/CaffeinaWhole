class MessageModel {
  final String id;
  final String title;
  final String body;
  final String type;
  final DateTime createdAt;

  MessageModel({
    required this.id,
    required this.title,
    required this.body,
    this.type = 'broadcast',
    required this.createdAt,
  });

  factory MessageModel.fromJson(Map<String, dynamic> json) {
    return MessageModel(
      id: json['id'] as String,
      title: json['title'] as String,
      body: json['body'] as String,
      type: json['type'] as String? ?? 'broadcast',
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }
}
