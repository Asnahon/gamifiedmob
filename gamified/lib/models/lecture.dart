class Lecture {
  final int id;
  final int subjectId;
  final String title;
  final String content;

  Lecture({
    required this.id,
    required this.subjectId,
    required this.title,
    required this.content,
  });

  factory Lecture.fromJson(Map<String, dynamic> json) {
    return Lecture(
      id: json['id'] ?? json['Id'],
      subjectId: json['subjectId'] ?? json['SubjectId'],
      title: json['title'] ?? json['Title'],
      content: json['content'] ?? json['Content'],
    );
  }
}
