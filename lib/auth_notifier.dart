import 'package:material_ui/material_ui.dart';

class AuthNotifier extends ChangeNotifier {
  bool isLoggedIn;

  AuthNotifier() : isLoggedIn = true;

  void logout() {
    isLoggedIn = false;
    notifyListeners();
  }
}
