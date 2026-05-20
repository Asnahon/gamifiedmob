import 'package:flutter/material.dart';
import '../models/user.dart';

class UserProvider extends ChangeNotifier {
  User? _user;

  User? get user => _user;

  void setUser(User user) {
    _user = user;
    notifyListeners();
  }

  void updateXpAndLevel(int totalXp, int level) {
    if (_user != null) {
      _user = User(
        id: _user!.id,
        username: _user!.username,
        role: _user!.role,
        xp: totalXp,
        level: level,
      );
      notifyListeners();
    }
  }

  void clearUser() {
    _user = null;
    notifyListeners();
  }
}
