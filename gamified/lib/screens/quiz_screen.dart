import 'dart:convert';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/quiz.dart';
import '../models/question.dart';
import '../services/api_service.dart';
import '../providers/user_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'login_screen.dart';

class QuizScreen extends StatefulWidget {
  final Quiz quiz;

  const QuizScreen({super.key, required this.quiz});

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  final ApiService _api = ApiService();
  List<Question> _questions = [];
  bool _isLoading = true;
  
  int _currentIndex = 0;
  int _score = 0;
  String? _selectedOption;
  bool _isAnswered = false;
  bool? _isCorrect;

  Timer? _timer;
  int _timeLeft = 0;
  int _maxTime = 0;

  @override
  void initState() {
    super.initState();
    _fetchQuestions();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _fetchQuestions() async {
    try {
      final response = await _api.get('/Questions/quiz/${widget.quiz.id}');
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        setState(() {
          _questions = data.map((e) => Question.fromJson(e)).toList();
          _isLoading = false;
        });
        if (_questions.isNotEmpty) {
          _startTimer();
        }
      } else {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  void _setTimeForDifficulty() {
    switch (widget.quiz.difficulty.toLowerCase()) {
      case 'easy':
        _maxTime = 30;
        break;
      case 'medium':
        _maxTime = 20;
        break;
      case 'hard':
        _maxTime = 10;
        break;
      default:
        _maxTime = 20;
    }
    _timeLeft = _maxTime;
  }

  void _startTimer() {
    _timer?.cancel();
    _setTimeForDifficulty();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_timeLeft > 0) {
        setState(() {
          _timeLeft--;
        });
      } else {
        _timer?.cancel();
        if (!_isAnswered) {
          _submitAnswer();
        }
      }
    });
  }

  void _submitAnswer() {
    _timer?.cancel();
    
    final currentQ = _questions[_currentIndex];
    bool isCorrect = false;

    if (_selectedOption != null && _selectedOption!.isNotEmpty) {
      if (currentQ.type == 'MultipleChoice') {
        isCorrect = _selectedOption == currentQ.correctAnswer;
      } else {
        isCorrect = _selectedOption?.trim().toLowerCase() == currentQ.correctAnswer.trim().toLowerCase();
      }
    }

    if (isCorrect) _score++;

    setState(() {
      _isAnswered = true;
      _isCorrect = isCorrect;
    });
  }

  void _nextQuestion() {
    if (_currentIndex < _questions.length - 1) {
      setState(() {
        _currentIndex++;
        _selectedOption = null;
        _isAnswered = false;
        _isCorrect = null;
      });
      _startTimer();
    } else {
      _finishQuiz();
    }
  }

  Future<void> _finishQuiz() async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final prefs = await SharedPreferences.getInstance();
      if (!prefs.containsKey('jwt_token')) {
        if (!mounted) return;
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Token missing in device storage!')),
        );
        return;
      }

      final response = await _api.post('/Quizzes/${widget.quiz.id}/submit?score=$_score');
      if (!mounted) return;
      Navigator.pop(context); // Close loading

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        int totalXp = data['totalXP'] ?? data['totalXp'] ?? 0;
        int level = data['level'] ?? 1;
        int xpEarned = data['xpEarned'] ?? 0;

        Provider.of<UserProvider>(context, listen: false).updateXpAndLevel(totalXp, level);

        _showResults(xpEarned, level);
      } else if (response.statusCode == 401) {
        if (!mounted) return;
        Provider.of<UserProvider>(context, listen: false).clearUser();
        
        String errorMsg = 'Session expired. Please login again.';
        try {
          final decoded = jsonDecode(response.body);
          if (decoded is Map && decoded['message'] != null) {
            errorMsg = decoded['message'];
          }
        } catch (_) {}

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(errorMsg)),
        );
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => const LoginScreen()),
          (Route<dynamic> route) => false,
        );
      } else {
        String errorMessage = 'Failed to submit quiz (HTTP ${response.statusCode})';
        try {
          final decoded = jsonDecode(response.body);
          if (decoded is Map && decoded['message'] != null) {
            errorMessage = decoded['message'];
          } else {
            errorMessage += ' - ${response.body}';
          }
        } catch (_) {
          if (response.body.isNotEmpty) {
            errorMessage = response.body;
          }
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(errorMessage)),
        );
        Navigator.pop(context); // close quiz screen
      }
    } catch (e) {
      if (mounted) {
        Navigator.pop(context); // close loading if open
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    }
  }

  void _showResults(int xpEarned, int newLevel) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF22223B), // Match dark background
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        contentPadding: const EdgeInsets.all(32),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.emoji_events_outlined, color: Colors.green, size: 60),
            const SizedBox(height: 16),
            const Text(
              'Quiz Completed!',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: Colors.green,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            Text(
              'You scored $_score / ${_questions.length}',
              style: const TextStyle(
                fontSize: 22,
                color: Colors.white,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            if (xpEarned == 0) ...[
              const Text(
                'Quiz already completed.',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.lightBlue,
                ),
                textAlign: TextAlign.center,
              ),
            ] else ...[
              Text(
                '+ $xpEarned XP',
                style: const TextStyle(color: Colors.greenAccent, fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(
                'Current Level: $newLevel',
                style: const TextStyle(color: Colors.white70, fontSize: 14),
              ),
            ],
            const SizedBox(height: 32),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.blue, // Blue button
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: () {
                Navigator.pop(context); // close dialog
                Navigator.pop(context); // close quiz screen
              },
              child: const Text('Back to Quizzes', style: TextStyle(color: Colors.white, fontSize: 16)),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.quiz.title)),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    if (_questions.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.quiz.title)),
        body: const Center(child: Text('No questions for this quiz.')),
      );
    }

    final currentQ = _questions[_currentIndex];
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.quiz.title} (${_currentIndex + 1}/${_questions.length})'),
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 16.0),
              child: Row(
                children: [
                  const Icon(Icons.star, color: Colors.amber, size: 20),
                  const SizedBox(width: 4),
                  Text(
                    '$_score',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Icon(Icons.timer, color: _isAnswered ? Colors.grey : (_timeLeft <= 5 ? Colors.redAccent : Colors.white)),
                  const SizedBox(width: 4),
                  Text(
                    '$_timeLeft s',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: _isAnswered ? Colors.grey : (_timeLeft <= 5 ? Colors.redAccent : Colors.white),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: (_currentIndex + 1) / _questions.length,
                backgroundColor: Colors.white24,
                valueColor: const AlwaysStoppedAnimation<Color>(Colors.greenAccent),
                minHeight: 10,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              currentQ.text,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 32),
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    if (currentQ.type == 'MultipleChoice')
                      ...currentQ.options.map((option) {
                        bool isSelected = _selectedOption == option;
                        Color cardColor = const Color(0xFF1E1E2C);
                        
                        if (_isAnswered) {
                          if (option == currentQ.correctAnswer) {
                            cardColor = Colors.green.shade800; // Correct
                          } else if (isSelected) {
                            cardColor = Colors.red.shade800; // Incorrect selected
                          }
                        } else if (isSelected) {
                          cardColor = Colors.deepPurple;
                        }

                        return GestureDetector(
                          onTap: _isAnswered ? null : () => setState(() => _selectedOption = option),
                          child: Card(
                            color: cardColor,
                            margin: const EdgeInsets.only(bottom: 12),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                              side: BorderSide(color: isSelected ? Colors.deepPurpleAccent : Colors.transparent, width: 2),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Row(
                                children: [
                                  Expanded(child: Text(option, style: const TextStyle(fontSize: 18))),
                                  if (_isAnswered && option == currentQ.correctAnswer)
                                    const Icon(Icons.check_circle, color: Colors.greenAccent)
                                  else if (_isAnswered && isSelected)
                                    const Icon(Icons.cancel, color: Colors.redAccent)
                                ],
                              ),
                            ),
                          ),
                        );
                      }),
                    if (currentQ.type != 'MultipleChoice')
                      TextField(
                        enabled: !_isAnswered,
                        onChanged: (val) => setState(() => _selectedOption = val),
                        decoration: InputDecoration(
                          hintText: 'Type your answer here...',
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                          filled: true,
                          fillColor: const Color(0xFF1E1E2C),
                        ),
                      ),
                    if (_isAnswered && _isCorrect != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 16, bottom: 8),
                        child: Text(
                          _isCorrect! ? 'Correct!' : 'Incorrect!',
                          style: TextStyle(
                            color: _isCorrect! ? Colors.greenAccent : Colors.redAccent,
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    if (_isAnswered && currentQ.type != 'MultipleChoice' && !_isCorrect!)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          'Correct Answer: ${currentQ.correctAnswer}',
                          style: TextStyle(color: Colors.greenAccent.shade400, fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            if (!_isAnswered)
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: Colors.deepPurpleAccent,
                ),
                onPressed: (_selectedOption == null || _selectedOption!.isEmpty) ? null : _submitAnswer,
                child: const Text('SUBMIT', style: TextStyle(fontSize: 18, color: Colors.white, fontWeight: FontWeight.bold)),
              )
            else
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  backgroundColor: Colors.greenAccent.shade700,
                ),
                onPressed: _nextQuestion,
                child: Text(
                  _currentIndex < _questions.length - 1 ? 'NEXT QUESTION' : 'FINISH QUIZ',
                  style: const TextStyle(fontSize: 18, color: Colors.white, fontWeight: FontWeight.bold),
                ),
              )
          ],
        ),
      ),
    );
  }
}
