class Topic {
  final int id;
  final int subjectId;
  final String title;
  final String description;

  Topic({
    required this.id,
    required this.subjectId,
    required this.title,
    required this.description,
  });

  factory Topic.fromJson(Map<String, dynamic> json) {
    return Topic(
      id: json['id'] ?? json['Id'],
      subjectId: json['subjectId'] ?? json['SubjectId'],
      title: json['title'] ?? json['Title'],
      description: json['description'] ?? json['Description'],
    );
  }
}
