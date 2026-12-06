import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:repsystem/mysql_direct_service.dart';
import 'package:repsystem/image_service.dart';

class DeviceFormModal extends StatefulWidget {
  final String clientId;
  final Map<String, dynamic>? device;

  const DeviceFormModal({super.key, required this.clientId, this.device});

  @override
  State<DeviceFormModal> createState() => _DeviceFormModalState();
}

class _DeviceFormModalState extends State<DeviceFormModal> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _typeController;
  late TextEditingController _brandController;
  late TextEditingController _modelController;
  late TextEditingController _serialController;
  bool _isSaving = false;
  String? _localImagePath;
  bool _imageRemoved = false;

  @override
  void initState() {
    super.initState();
    _typeController =
        TextEditingController(text: widget.device?['deviceType'] ?? '');
    _brandController =
        TextEditingController(text: widget.device?['brand'] ?? '');
    _modelController =
        TextEditingController(text: widget.device?['model'] ?? '');
    _serialController =
        TextEditingController(text: widget.device?['serialNumber'] ?? '');
  }

  @override
  void dispose() {
    _typeController.dispose();
    _brandController.dispose();
    _modelController.dispose();
    _serialController.dispose();
    super.dispose();
  }

  Future<void> _pickImage() async {
    final path = await ImageService.pickLocalImage();
    if (path != null) {
      setState(() {
        _localImagePath = path;
        _imageRemoved = false;
      });
    }
  }

  void _clearImage() {
    setState(() {
      _localImagePath = null;
      _imageRemoved = true;
    });
  }

  Future<void> _saveDevice() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    try {
      String? remoteUrl = widget.device?['deviceImage'];

      // Si el usuario marcó para eliminar la imagen
      if (_imageRemoved) {
        remoteUrl = null;
      }

      // Si hay una nueva imagen local seleccionada, la subimos primero
      if (_localImagePath != null) {
        remoteUrl = await ImageService.uploadImage(_localImagePath!);
        if (remoteUrl == null) {
          throw Exception("No se pudo subir la imagen al servidor.");
        }
      }

      if (widget.device == null) {
        await MySQLDirectService().execute(
          "INSERT INTO devices (clientId, deviceType, brand, model, serialNumber, deviceImage, createdAt, updatedAt) "
          "VALUES (:cId, :type, :brand, :model, :serial, :img, NOW(), NOW())",
          {
            'cId': widget.clientId,
            'type': _typeController.text.trim(),
            'brand': _brandController.text.trim(),
            'model': _modelController.text.trim(),
            'serial': _serialController.text.trim(),
            'img': remoteUrl,
          },
        );
      } else {
        await MySQLDirectService().execute(
          "UPDATE devices SET deviceType = :type, brand = :brand, model = :model, serialNumber = :serial, deviceImage = :img, updatedAt = NOW() "
          "WHERE deviceId = :dId",
          {
            'type': _typeController.text.trim(),
            'brand': _brandController.text.trim(),
            'model': _modelController.text.trim(),
            'serial': _serialController.text.trim(),
            'img': remoteUrl,
            'dId': widget.device!['deviceId'],
          },
        );
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      debugPrint("Error saving device: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text("Error al guardar: $e"),
              backgroundColor: Colors.red),
        );
      }
    } finally {
      setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: 450,
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
        ),
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.device == null
                    ? "Registrar Nuevo Equipo"
                    : "Editar Equipo",
                style: textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 20),
              // Selector de Imagen
              Center(
                child: Stack(
                  children: [
                    GestureDetector(
                      onTap: _pickImage,
                      child: Container(
                        width: 140,
                        height: 100,
                        decoration: BoxDecoration(
                          color: colorScheme.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: theme.dividerColor),
                          image: _localImagePath != null
                              ? DecorationImage(
                                  image: FileImage(File(_localImagePath!)),
                                  fit: BoxFit.cover)
                              : (!_imageRemoved &&
                                      widget.device?['deviceImage'] != null
                                  ? DecorationImage(
                                      image: NetworkImage(
                                          widget.device!['deviceImage']),
                                      fit: BoxFit.cover)
                                  : null),
                        ),
                        child: (_localImagePath == null &&
                                (_imageRemoved ||
                                    widget.device?['deviceImage'] == null))
                            ? Icon(Icons.add_a_photo_outlined,
                                size: 32, color: colorScheme.onSurfaceVariant)
                            : null,
                      ),
                    ),
                    if (_localImagePath != null ||
                        (!_imageRemoved &&
                            widget.device?['deviceImage'] != null))
                      Positioned(
                        top: 4,
                        right: 4,
                        child: GestureDetector(
                          onTap: _clearImage,
                          child: Container(
                            padding: const EdgeInsets.all(2),
                            decoration: const BoxDecoration(
                                color: Colors.red, shape: BoxShape.circle),
                            child: const Icon(Icons.close,
                                size: 16, color: Colors.white),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Center(
                child: TextButton.icon(
                  onPressed: _pickImage,
                  icon: Icon(Icons.photo_library_outlined,
                      size: 16, color: colorScheme.primary),
                  label: Text(
                    "Seleccionar Foto",
                    style: TextStyle(
                        color: colorScheme.primary,
                        fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              TextFormField(
                controller: _typeController,
                decoration: const InputDecoration(
                    labelText: "Tipo de Dispositivo (Ej: Laptop, PC, Consola)"),
                validator: (v) =>
                    v!.isEmpty ? "Este campo es obligatorio" : null,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                        controller: _brandController,
                        decoration: const InputDecoration(labelText: "Marca")),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextFormField(
                        controller: _modelController,
                        decoration: const InputDecoration(labelText: "Modelo")),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                  controller: _serialController,
                  decoration:
                      const InputDecoration(labelText: "Número de Serie")),
              const SizedBox(height: 32),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text("CANCELAR",
                        style: TextStyle(color: colorScheme.secondary)),
                  ),
                  const SizedBox(width: 12),
                  FilledButton(
                    onPressed: _isSaving ? null : _saveDevice,
                    style: FilledButton.styleFrom(
                      backgroundColor: colorScheme.primary,
                      foregroundColor: colorScheme.onPrimary,
                    ),
                    child: _isSaving
                        ? SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: colorScheme.onPrimary),
                          )
                        : const Text("GUARDAR"),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
