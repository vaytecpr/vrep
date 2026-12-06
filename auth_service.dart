import 'package:material_ui/material_ui.dart';

class UserSession {
  final String userId;
  final String username;
  final String fullName;
  final String role;

  UserSession({
    required this.userId,
    required this.username,
    required this.fullName,
    required this.role,
  });

  bool get isAdmin => role == 'admin';
}

class AuthService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  UserSession? _currentUser;
  UserSession? get currentUser => _currentUser;

  // Intenta restaurar la sesión desde el almacenamiento local
  Future<void> initializeSession() async {
    // Simulación de sesión activa para desarrollo y pruebas rápidas
    _currentUser = UserSession(
      userId: "user_admin_001",
      username: "admin",
      fullName: "Administrador de Pruebas",
      role: "admin",
    );
  }

  Future<bool> login(String username, String password) async {
    try {
      // Simulación de login exitoso para que puedas entrar al Dashboard
      if (username == "admin" && password == "admin123") {
        _currentUser = UserSession(
          userId: "user_admin_001",
          username: "admin",
          fullName: "Administrador de Pruebas",
          role: "admin",
        );

        return true;
      }
      return false;
    } catch (e) {
      debugPrint("Login error: $e");
      return false;
    }
  }

  void logout() {
    _currentUser = null;
  }
}
