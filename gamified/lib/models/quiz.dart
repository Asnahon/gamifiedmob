class Quiz {
  final int id;
  final int topicId;
  final String title;
  final String difficulty;

  Quiz({
    required this.id,
    required this.topicId,
    required this.title,
    required this.difficulty,
  });

  factory Quiz.fromJson(Map<String, dynamic> json) {
    return Quiz(
      id: json['id'] ?? json['Id'],
      topicId: json['topicId'] ?? json['TopicId'],
      title: json['title'] ?? json['Title'],
      difficulty: json['difficulty'] ?? json['Difficulty'],
    );
  }
}
