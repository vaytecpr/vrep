import 'package:material_ui/material_ui.dart';
import 'package:repsystem/image_service.dart';
import 'package:repsystem/mysql_direct_service.dart';
import 'package:repsystem/theme.dart';

class CreateRepairModal extends StatefulWidget {
  const CreateRepairModal({super.key});

  @override
  State<CreateRepairModal> createState() => _CreateRepairModalState();
}

class _CreateRepairModalState extends State<CreateRepairModal> {
  final TextEditingController _deviceNameController = TextEditingController();
  final TextEditingController _customerNameController = TextEditingController();
  String _selectedStatus = 'pending'; // Estado por defecto
  final List<String> _uploadedImages = [];
  int _currentStep = 0;
  bool _isUploading = false;
  bool _isSaving = false;

  @override
  void dispose() {
    _deviceNameController.dispose();
    _customerNameController.dispose();
    super.dispose();
  }

  Future<void> _handleImageUpload() async {
    setState(() => _isUploading = true);
    try {
      final url = await ImageService.pickAndUploadImage();
      if (url != null) {
        setState(() => _uploadedImages.add(url));
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al subir la imagen: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      setState(() => _isUploading = false);
    }
  }

  Future<void> _submitNewRepair() async {
    if (_deviceNameController.text.trim().isEmpty ||
        _customerNameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content:
                Text('Por favor, ingresa el nombre del equipo y del cliente.')),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final result = await MySQLDirectService().execute(
        "INSERT INTO `orders` (deviceName, customerName, `status`, `deviceImage`, createdAt, updatedAt) VALUES (:deviceName, :customerName, :status, :mainImage, NOW(), NOW())",
        {
          'deviceName': _deviceNameController.text.trim(),
          'customerName': _customerNameController.text.trim(),
          'status': _selectedStatus,
          'mainImage':
              _uploadedImages.isNotEmpty ? _uploadedImages.first : null,
        },
      );

      final orderId = result.lastInsertID;
      for (var url in _uploadedImages) {
        await MySQLDirectService().execute(
          "INSERT INTO order_images (orderId, imageUrl) VALUES (:orderId, :url)",
          {'orderId': orderId, 'url': url},
        );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Nueva reparación creada con éxito.')),
      );
      Navigator.pop(context,
          true); // Cierra el modal y notifica éxito para refrescar la lista
    } catch (e) {
      debugPrint("Error creating new repair: $e");
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text('Error al crear la reparación: $e'),
            backgroundColor: Colors.red),
      );
    } finally {
      setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: SizedBox(
        width: 550, // Un poco más ancho para el Stepper
        height: 700,
        child: Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(primary: AppColors.googleBlue),
          ),
          child: Stepper(
            type: StepperType.vertical,
            currentStep: _currentStep,
            onStepContinue: () {
              if (_currentStep < 2) {
                setState(() => _currentStep++);
              } else {
                _submitNewRepair();
              }
            },
            onStepCancel: () {
              if (_currentStep > 0) {
                setState(() => _currentStep--);
              } else {
                Navigator.pop(context);
              }
            },
            controlsBuilder: (context, details) {
              return Padding(
                padding: const EdgeInsets.only(top: 20),
                child: Row(
                  children: [
                    if (_isSaving)
                      const CircularProgressIndicator()
                    else ...[
                      FilledButton(
                        onPressed: details.onStepContinue,
                        child:
                            Text(_currentStep == 2 ? "Finalizar" : "Siguiente"),
                      ),
                      const SizedBox(width: 12),
                      TextButton(
                        onPressed: details.onStepCancel,
                        child: const Text("Atrás"),
                      ),
                    ]
                  ],
                ),
              );
            },
            steps: [
              Step(
                title: const Text("Información del Equipo"),
                isActive: _currentStep >= 0,
                state:
                    _currentStep > 0 ? StepState.complete : StepState.indexed,
                content: Column(
                  children: [
                    TextField(
                      controller: _deviceNameController,
                      decoration: const InputDecoration(
                        labelText: "Nombre del Equipo",
                        prefixIcon: Icon(Icons.devices_other),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _customerNameController,
                      decoration: const InputDecoration(
                        labelText: "Nombre del Cliente",
                        prefixIcon: Icon(Icons.person_outline),
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ],
                ),
              ),
              Step(
                title: const Text("Estado de la Reparación"),
                isActive: _currentStep >= 1,
                state:
                    _currentStep > 1 ? StepState.complete : StepState.indexed,
                content: DropdownButtonFormField<String>(
                  initialValue: _selectedStatus,
                  decoration: const InputDecoration(
                    labelText: "Estado Inicial",
                    prefixIcon: Icon(Icons.info_outline),
                    border: OutlineInputBorder(),
                  ),
                  items: <String>[
                    'pending',
                    'in_progress',
                    'completed',
                    'cancelled'
                  ].map<DropdownMenuItem<String>>((String value) {
                    return DropdownMenuItem<String>(
                      value: value,
                      child: Text(value.replaceAll('_', ' ').toUpperCase()),
                    );
                  }).toList(),
                  onChanged: (String? newValue) {
                    if (newValue != null) {
                      setState(() => _selectedStatus = newValue);
                    }
                  },
                ),
              ),
              Step(
                title: const Text("Evidencia (Fotos)"),
                isActive: _currentStep >= 2,
                content: Column(
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: _uploadedImages
                          .map((url) => Stack(
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(8),
                                    child: Image.network(url,
                                        width: 100,
                                        height: 100,
                                        fit: BoxFit.cover),
                                  ),
                                  Positioned(
                                      right: 0,
                                      child: GestureDetector(
                                        onTap: () => setState(
                                            () => _uploadedImages.remove(url)),
                                        child: Container(
                                          color: Colors.black54,
                                          child: const Icon(Icons.close,
                                              color: Colors.white, size: 20),
                                        ),
                                      ))
                                ],
                              ))
                          .toList(),
                    ),
                    const SizedBox(height: 16),
                    OutlinedButton.icon(
                      onPressed: _isUploading ? null : _handleImageUpload,
                      icon: _isUploading
                          ? const SizedBox(
                              width: 16,
                              height: 16,
                              child: CircularProgressIndicator(strokeWidth: 2))
                          : const Icon(Icons.add_a_photo),
                      label: const Text("Agregar Foto"),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
