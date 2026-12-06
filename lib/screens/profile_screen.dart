// ignore_for_file: use_build_context_synchronously

import 'package:material_ui/material_ui.dart';
import 'package:repsystem/auth_service.dart';
import 'package:repsystem/theme.dart';
import 'package:repsystem/mysql_direct_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late Future<Map<String, dynamic>?> _userDataFuture;

  @override
  void initState() {
    super.initState();
    final userId = AuthService().currentUser?.userId ?? "1";
    _userDataFuture = _fetchUserData(userId);
  }

  Future<Map<String, dynamic>?> _fetchUserData(String userId) async {
    try {
      final userRows = await MySQLDirectService().query(
        "SELECT * FROM users WHERE userId = :userId LIMIT 1",
        {'userId': userId},
      );
      if (userRows.isEmpty) return null;

      final userData = userRows.first;
      final staffRows = await MySQLDirectService().query(
        "SELECT * FROM staff WHERE userId = :userId LIMIT 1",
        {'userId': userId},
      );
      final staffData =
          staffRows.isNotEmpty ? staffRows.first : <String, dynamic>{};

      final combined = <String, dynamic>{
        ...userData,
        ...staffData,
        'displayName': staffData['nombre'] ??
            '${userData['firstName'] ?? ''} ${userData['lastName'] ?? ''}'
                .trim(),
        'cargo': staffData['cargo'] ?? userData['role'] ?? 'Usuario',
      };

      return combined;
    } catch (e) {
      debugPrint("Error fetching profile: $e");
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceGrey,
      appBar: AppBar(
        title: const Text("Técnico - Perfil Profesional"),
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 500),
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 20),
            child: Container(
              padding: const EdgeInsets.all(40),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(28),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: FutureBuilder<Map<String, dynamic>?>(
                future: _userDataFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const SizedBox(
                        height: 300,
                        child: Center(child: CircularProgressIndicator()));
                  }

                  if (snapshot.hasError) {
                    return Text("Error: ${snapshot.error}");
                  }
                  final data = snapshot.data;
                  if (data == null) {
                    return const Text("No se pudo cargar el perfil.");
                  }

                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const CircleAvatar(
                        radius: 55,
                        backgroundColor: AppColors.googleBlue,
                        child:
                            Icon(Icons.person, size: 65, color: Colors.white),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        data['displayName'] ?? "Usuario",
                        style: const TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 4),
                      Text(
                        data['cargo'] ?? "Usuario",
                        style: const TextStyle(
                            fontSize: 16, color: AppColors.textSecondary),
                      ),
                      const SizedBox(height: 40),
                      _buildInfoRow(Icons.email_outlined, "Email",
                          data['email'] ?? "No asignado"),
                      const SizedBox(height: 20),
                      _buildInfoRow(Icons.phone_outlined, "Teléfono",
                          data['phone'] ?? "No asignado"),
                      const SizedBox(height: 20),
                      _buildInfoRow(Icons.work_outline, "Departamento",
                          "Soporte Técnico"),
                      const SizedBox(height: 40),
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: FilledButton(
                          onPressed: () => _showChangePasswordDialog(
                              context, data['userId']?.toString()),
                          child: const Text("CAMBIAR CONTRASEÑA"),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppColors.googleBlue.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: AppColors.googleBlue, size: 22),
        ),
        const SizedBox(width: 16),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: const TextStyle(
                    fontSize: 12, color: AppColors.textSecondary)),
            Text(value,
                style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary)),
          ],
        ),
      ],
    );
  }

  Future<void> _showChangePasswordDialog(
      BuildContext context, String? userId) async {
    if (userId == null || userId.isEmpty) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("No se pudo identificar al usuario.")),
        );
      }
      return;
    }

    final currentPassController = TextEditingController();
    final newPassController = TextEditingController();
    final confirmPassController = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text("Cambiar contraseña"),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: currentPassController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: "Contraseña actual",
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: newPassController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: "Nueva contraseña",
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: confirmPassController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: "Confirmar nueva contraseña",
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text("CANCELAR"),
            ),
            FilledButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text("GUARDAR"),
            ),
          ],
        );
      },
    );

    if (confirmed != true) return;

    final currentPlain = currentPassController.text.trim();
    final newPlain = newPassController.text.trim();
    final confirmPlain = confirmPassController.text.trim();

    if (newPlain.isEmpty || confirmPlain.isEmpty) {
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      messenger.showSnackBar(
        const SnackBar(content: Text("Completa todos los campos.")),
      );
      return;
    }

    if (newPlain != confirmPlain) {
      if (!mounted) return;
      final messenger = ScaffoldMessenger.of(context);
      messenger.showSnackBar(
        const SnackBar(
            content:
                Text("La confirmación no coincide con la nueva contraseña.")),
      );
      return;
    }

    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);

    try {
      final rows = await MySQLDirectService().query(
        "SELECT password FROM users WHERE userId = :userId LIMIT 1",
        {'userId': userId},
      );

      if (rows.isEmpty) {
        if (!mounted) return;
        final messenger = ScaffoldMessenger.of(context);
        messenger.showSnackBar(
          const SnackBar(content: Text("No se encontró el usuario.")),
        );
        return;
      }

      final storedPass = rows.first['password']?.toString() ?? "";

      if (storedPass != currentPlain) {
        if (!mounted) return;
        final messenger = ScaffoldMessenger.of(context);
        messenger.showSnackBar(
          const SnackBar(content: Text("La contraseña actual no es correcta.")),
        );
        return;
      }

      await MySQLDirectService().execute(
        "UPDATE users SET password = :password WHERE userId = :userId",
        {'password': newPlain, 'userId': userId},
      );

      messenger.showSnackBar(
        const SnackBar(content: Text("Contraseña actualizada correctamente.")),
      );
    } catch (e) {
      debugPrint("Error cambiando contraseña: $e");
      messenger.showSnackBar(
        SnackBar(content: Text("Error al cambiar contraseña: $e")),
      );
    }
  }
}
