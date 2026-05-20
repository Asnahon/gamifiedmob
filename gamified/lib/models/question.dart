import 'dart:convert';

class Question {
  final int id;
  final int quizId;
  final String text;
  final String type;
  final List<String> options;
  final String correctAnswer;

  Question({
    required this.id,
    required this.quizId,
    required this.text,
    required this.type,
    required this.options,
    required this.correctAnswer,
  });

  factory Question.fromJson(Map<String, dynamic> json) {
    List<String> parsedOptions = [];
    if (json['options'] != null || json['Options'] != null) {
        final optionsStr = json['options'] ?? json['Options'];
        try {
            parsedOptions = List<String>.from(jsonDecode(optionsStr));
        } catch (e) {
            if (optionsStr is String && optionsStr.contains(',')) {
              parsedOptions = optionsStr.split(',').map((e) => e.trim()).toList();
            } else {
              parsedOptions = [optionsStr.toString()];
            }
        }
    }
    
    return Question(
      id: json['id'] ?? json['Id'],
      quizId: json['quizId'] ?? json['QuizId'],
      text: json['text'] ?? json['Text'],
      type: json['type'] ?? json['Type'],
      options: parsedOptions,
      correctAnswer: json['correctAnswer'] ?? json['CorrectAnswer'],
    );
  }
}
