import 'package:material_ui/material_ui.dart';
import 'package:repsystem/mysql_direct_service.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      home: UserManagementScreen(),
    );
  }
}

class UserManagementScreen extends StatefulWidget {
  const UserManagementScreen({super.key});

  @override
  State<UserManagementScreen> createState() => _UserManagementScreenState();
}

class _UserManagementScreenState extends State<UserManagementScreen> {
  // Mantenemos el future, pero ahora lo usaremos de forma más segura
  late Future<List<Map<String, dynamic>>> _usersFuture;

  @override
  void initState() {
    super.initState();
    _refreshUsers(); // La llamada asíncrona ya incluye la verificación interna si fuera necesario,
    // pero aquí solo iniciamos el proceso.
  }

  /// Método corregido: Ahora espera a terminar y verifica mounted antes de actualizar UI
  Future<void> _refreshUsers() async {
    // Asegurarse de que el widget aún existe antes de hacer cualquier llamada costosa
    if (!mounted) return;

    try {
      final result = await MySQLDirectService().query(
        "SELECT userId, firstName, lastName, email, role, isActive FROM users ORDER BY createdAt DESC",
      );

      if (mounted) {
        setState(() {
          _usersFuture = Future.value(result);
        });
      }
    } catch (e) {
      debugPrint("Error al obtener usuarios: $e");
      // Si hay error, actualizamos con un futuro vacío para mostrar el mensaje de error en UI
      if (mounted) {
        setState(() {
          _usersFuture = Future.error(e);
        });
      }
    }
  }

  Future<void> _updateUser(String userId, String role, int isActive) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await MySQLDirectService().execute(
        "UPDATE users SET role = :role, isActive = :isActive WHERE userId = :id",
        {'role': role, 'isActive': isActive, 'id': userId},
      );

      if (mounted) {
        messenger.showSnackBar(
          const SnackBar(content: Text("Usuario actualizado correctamente")),
        );
        // Refrescar solo si el widget sigue ahí
        _refreshUsers();
      }
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(
              content: Text("Error al actualizar: $e"),
              backgroundColor: Colors.red),
        );
      }
    }
  }

  Future<void> _showAddUserDialog() async {
    final formKey = GlobalKey<FormState>();
    final firstNameController = TextEditingController();
    final lastNameController = TextEditingController();
    final emailController = TextEditingController();
    final passwordController = TextEditingController();
    String selectedRole = 'technician';

    return showDialog(
      context: context,
      builder: (dialogContext) {
        final scaffoldMessenger = ScaffoldMessenger.of(dialogContext);
        return AlertDialog(
          title: const Text("Registrar Nuevo Usuario"),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: firstNameController,
                    decoration: const InputDecoration(labelText: "Nombre *"),
                    validator: (v) =>
                        v!.trim().isEmpty ? "Campo obligatorio" : null,
                  ),
                  TextFormField(
                    controller: lastNameController,
                    decoration: const InputDecoration(labelText: "Apellido"),
                  ),
                  TextFormField(
                    controller: emailController,
                    decoration: const InputDecoration(labelText: "Email *"),
                    keyboardType: TextInputType.emailAddress,
                    validator: (v) =>
                        v!.contains('@') ? null : "Email no válido",
                  ),
                  TextFormField(
                    controller: passwordController,
                    decoration:
                        const InputDecoration(labelText: "Contraseña *"),
                    obscureText: true,
                    validator: (v) =>
                        v!.length < 4 ? "Mínimo 4 caracteres" : null,
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: selectedRole,
                    decoration: const InputDecoration(labelText: "Rol"),
                    items: ['admin', 'technician', 'manager', 'receptionist']
                        .map((r) => DropdownMenuItem(
                            value: r, child: Text(r.toUpperCase())))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) selectedRole = val;
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text("CANCELAR")),
            FilledButton(
              onPressed: () async {
                if (!formKey.currentState!.validate()) {
                  return;
                }

                try {
                  // Generar ID único
                  final lastUser = await MySQLDirectService().query(
                      "SELECT userId FROM users WHERE userId LIKE 'VTU-%' ORDER BY userId DESC LIMIT 1");

                  int nextNum = 1;
                  if (mounted && lastUser.isNotEmpty) {
                    // Verificación extra de mounted
                    final lastId = lastUser.first['userId'].toString();
                    final lastNumPart = lastId.split('-').last;
                    nextNum = (int.tryParse(lastNumPart) ?? 0) + 1;
                  }

                  final newUserId = 'VTU-${nextNum.toString().padLeft(3, '0')}';

                  await MySQLDirectService().execute(
                    "INSERT INTO users (userId, firstName, lastName, email, password, role, isActive, createdAt) "
                    "VALUES (:id, :fn, :ln, :email, :pass, :role, 1, NOW())",
                    {
                      'id': newUserId,
                      'fn': firstNameController.text.trim(),
                      'ln': lastNameController.text.trim(),
                      'email': emailController.text.trim(),
                      'pass': passwordController.text,
                      'role': selectedRole,
                    },
                  );

                  if (mounted && dialogContext.mounted) {
                    Navigator.pop(dialogContext);
                    _refreshUsers();
                    scaffoldMessenger.showSnackBar(
                      const SnackBar(
                          content: Text("Usuario registrado exitosamente")),
                    );
                  }
                } catch (e) {
                  debugPrint("Error al registrar usuario: $e");
                  if (mounted && dialogContext.mounted) {
                    scaffoldMessenger.showSnackBar(
                      SnackBar(
                          content: Text("Error: $e"),
                          backgroundColor: Colors.red),
                    );
                  }
                }
              },
              child: const Text("REGISTRAR"),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text("Gestión de Usuarios"),
        actions: [
          IconButton(onPressed: _refreshUsers, icon: const Icon(Icons.refresh)),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddUserDialog,
        icon: const Icon(Icons.person_add),
        label: const Text("NUEVO USUARIO"),
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _usersFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
                child: Text("Error al cargar usuarios: ${snapshot.error}"));
          }
          final users = snapshot.data ?? [];

          // Usamos isEmpty correctamente para evitar null exceptions si data es null y no hay error explícito
          if (users.isEmpty) {
            return const Center(child: Text("No se encontraron usuarios."));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: users.length,
            itemBuilder: (context, index) {
              final user = users[index];
              final String userId = user['userId'].toString();
              final String fullName =
                  "${user['firstName']} ${user['lastName']}";
              final String email = user['email'].toString();
              String role = user['role'].toString();
              // Ajuste: asegurarse que el valor sea int o string '1'/'0' consistente
              bool isActive = (user['isActive'] as num?) == 1;

              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    children: [
                      ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(fullName,
                            style:
                                const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text(email),
                        trailing: Switch(
                          value: isActive,
                          onChanged: (val) {
                            _updateUser(userId, role, val ? 1 : 0);
                          },
                        ),
                      ),
                      const Divider(),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text("Rol del Usuario:",
                              style: TextStyle(fontWeight: FontWeight.w500)),
                          DropdownButton<String>(
                            value: role,
                            underline: const SizedBox(),
                            items: [
                              'admin',
                              'technician',
                              'manager',
                              'receptionist'
                            ]
                                .map((r) => DropdownMenuItem(
                                    value: r,
                                    child: Text(r.toUpperCase(),
                                        style: TextStyle(
                                            color: theme.colorScheme.primary))))
                                .toList(),
                            onChanged: (newRole) {
                              if (newRole != null) {
                                _updateUser(userId, newRole, isActive ? 1 : 0);
                              }
                            },
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
