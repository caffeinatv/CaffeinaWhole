class TagModel {
  final int id;
  final String name;
  bool isFollowed;

  TagModel({
    required this.id,
    required this.name,
    this.isFollowed = false,
  });

  factory TagModel.fromJson(Map<String, dynamic> json) {
    return TagModel(
      id: json['id'] as int,
      name: json['name'] as String,
    );
  }
}
