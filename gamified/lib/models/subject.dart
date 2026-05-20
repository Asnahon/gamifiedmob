class Subject {
  final int id;
  final String title;
  final String description;

  Subject({
    required this.id,
    required this.title,
    required this.description,
  });

  factory Subject.fromJson(Map<String, dynamic> json) {
    return Subject(
      id: json['id'] ?? json['Id'],
      title: json['title'] ?? json['Title'],
      description: json['description'] ?? json['Description'],
    );
  }
}
