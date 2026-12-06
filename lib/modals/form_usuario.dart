import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:repsystem/mysql_direct_service.dart';
import 'package:repsystem/theme.dart';
import 'package:repsystem/image_service.dart';

class FormUsuarioModal extends StatefulWidget {
  final Map<String, dynamic>? member; // Si viene un miembro, es modo edición
  const FormUsuarioModal({super.key, this.member});

  @override
  State<FormUsuarioModal> createState() => _FormUsuarioModalState();
}

class _FormUsuarioModalState extends State<FormUsuarioModal> {
  late TextEditingController _nombreController;
  late TextEditingController _cargoController;

  String? _localImagePath;
  bool _isSaving = false;

  Future<void> _pickImage() async {
    final path = await ImageService.pickLocalImage();
    if (path != null) {
      setState(() {
        _localImagePath = path;
      });
    }
  }

  @override
  void initState() {
    super.initState();
    _nombreController =
        TextEditingController(text: widget.member?['nombre'] ?? '');
    _cargoController =
        TextEditingController(text: widget.member?['cargo'] ?? '');
  }

  Future<void> _saveUser() async {
    // 1. Validación de campos vacíos
    if (_nombreController.text.trim().isEmpty ||
        _cargoController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Por favor, ingresa el nombre y el cargo')),
      );
      return;
    }

    if (!mounted) return;
    setState(() => _isSaving = true);
    try {
      String? remoteUrl = widget
          .member?['foto_url']; // Mantener la anterior si no se sube nueva

      if (_localImagePath != null) {
        remoteUrl = await ImageService.uploadImage(_localImagePath!);

        // Si el usuario seleccionó una imagen pero la subida falló (remoteUrl es null)
        if (remoteUrl == null) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                  content: Text(
                      'Error al subir la imagen. ¿Está encendido el servidor Node.js?'),
                  backgroundColor: Colors.red),
            );
          }
          setState(() => _isSaving = false);
          return;
        }
      }

      if (widget.member == null) {
        // INSERT NUEVO
        await MySQLDirectService().execute(
          "INSERT INTO staff (nombre, cargo, foto_url, createdAt, updatedAt) VALUES (:nombre, :cargo, :foto, NOW(), NOW())",
          {
            'nombre': _nombreController.text.trim(),
            'cargo': _cargoController.text.trim(),
            'foto': remoteUrl,
          },
        );
      } else {
        // UPDATE EXISTENTE
        await MySQLDirectService().execute(
          "UPDATE staff SET nombre = :nombre, cargo = :cargo, foto_url = :foto, updatedAt = NOW() WHERE id = :id",
          {
            'nombre': _nombreController.text.trim(),
            'cargo': _cargoController.text.trim(),
            'foto': remoteUrl,
            'id': widget.member!['id'],
          },
        );
      }

      if (!mounted) return;
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(widget.member == null
                ? 'Registrado con éxito'
                : 'Perfil actualizado')),
      );
    } catch (e) {
      debugPrint("Error saving user: $e");
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Error de base de datos: $e'),
            backgroundColor: Colors.red),
      );
      setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Usamos Dialog para que parezca una ventana flotante
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Container(
        width: 400, // Ancho fijo estilo Desktop
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min, // Se ajusta al contenido
          children: [
            Text(
              widget.member == null ? "Nuevo Registro" : "Editar Perfil",
              style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w500,
                  color: AppColors.textPrimary),
            ),
            const SizedBox(height: 20),

            // Área de Vista Previa
            GestureDetector(
              onTap: _pickImage,
              child: CircleAvatar(
                radius: 50,
                backgroundColor: Colors.grey[200],
                backgroundImage: _localImagePath != null
                    ? FileImage(File(_localImagePath!))
                    : (widget.member?['foto_url'] != null
                        ? NetworkImage(widget.member!['foto_url'])
                        : null) as ImageProvider?,
                child: _localImagePath == null
                    ? const Icon(Icons.camera_alt, size: 40, color: Colors.grey)
                    : null,
              ),
            ),
            const SizedBox(height: 10),
            TextButton.icon(
              onPressed: _pickImage,
              icon: const Icon(Icons.photo_library, size: 16),
              label: Text(_localImagePath == null
                  ? "Seleccionar Foto"
                  : "Cambiar Foto"),
            ),
            const SizedBox(height: 16),

            TextField(
              controller: _nombreController,
              decoration: const InputDecoration(
                labelText: "Nombre completo",
                prefixIcon: Icon(Icons.person_outline),
              ),
            ),
            const SizedBox(height: 16),

            TextField(
              controller: _cargoController,
              decoration: const InputDecoration(
                labelText: "Cargo",
                prefixIcon: Icon(Icons.work_outline),
              ),
            ),
            const SizedBox(height: 24),

            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text("Cancel"),
                ),
                const SizedBox(width: 8),
                _isSaving
                    ? const CircularProgressIndicator()
                    : FilledButton(
                        onPressed: _saveUser,
                        child: const Text("Save"),
                      ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
