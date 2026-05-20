import 'dart:convert';
import 'package:flutter/material.dart';
import '../models/topic.dart';
import '../models/lecture.dart';
import '../models/quiz.dart';
import '../services/api_service.dart';
import 'quiz_screen.dart';

class TopicDetailsScreen extends StatefulWidget {
  final Topic topic;

  const TopicDetailsScreen({super.key, required this.topic});

  @override
  State<TopicDetailsScreen> createState() => _TopicDetailsScreenState();
}

class _TopicDetailsScreenState extends State<TopicDetailsScreen> {
  final ApiService _api = ApiService();
  List<Lecture> _lectures = [];
  List<Quiz> _quizzes = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchData();
  }

  Future<void> _fetchData() async {
    try {
      final futures = await Future.wait([
        _api.get('/Lectures/subject/${widget.topic.subjectId}'),
        _api.get('/Quizzes?topicId=${widget.topic.id}')
      ]);

      if (futures[0].statusCode == 200) {
        final List<dynamic> lecturesData = jsonDecode(futures[0].body);
        _lectures = lecturesData.map((e) => Lecture.fromJson(e)).toList();
      }

      if (futures[1].statusCode == 200) {
        final List<dynamic> quizzesData = jsonDecode(futures[1].body);
        _quizzes = quizzesData.map((e) => Quiz.fromJson(e)).toList();
      }

      setState(() {
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  void _showLecture(Lecture lecture) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1E1E2C),
        title: Text(lecture.title),
        content: SingleChildScrollView(
          child: Text(lecture.content),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close', style: TextStyle(color: Colors.deepPurpleAccent)),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.topic.title),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.topic.description,
                    style: const TextStyle(fontSize: 16, color: Colors.white70),
                  ),
                  const SizedBox(height: 24),
                  const Text('Lectures', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  if (_lectures.isEmpty) const Text('No lectures available.'),
                  ..._lectures.map((lecture) => Card(
                    color: const Color(0xFF1E1E2C),
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: const Icon(Icons.article, color: Colors.blueAccent),
                      title: Text(lecture.title),
                      onTap: () => _showLecture(lecture),
                    ),
                  )),
                  const SizedBox(height: 24),
                  const Text('Quizzes', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  if (_quizzes.isEmpty) const Text('No quizzes available.'),
                  ..._quizzes.map((quiz) => Card(
                    color: const Color(0xFF1E1E2C),
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      leading: const Icon(Icons.videogame_asset, color: Colors.greenAccent),
                      title: Text(quiz.title),
                      subtitle: Text('Difficulty: ${quiz.difficulty}'),
                      trailing: ElevatedButton(
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.deepPurple),
                        onPressed: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => QuizScreen(quiz: quiz),
                            ),
                          );
                        },
                        child: const Text('Play', style: TextStyle(color: Colors.white)),
                      ),
                    ),
                  )),
                ],
              ),
            ),
    );
  }
}
