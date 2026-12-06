import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:repsystem/mysql_direct_service.dart';

class WorkflowHardwareInstallationStep extends StatefulWidget {
  final Function(Map<String, dynamic>) onNext;
  final VoidCallback onBack;
  final Map<String, dynamic> initialData;
  final String serviceName;

  const WorkflowHardwareInstallationStep({
    super.key,
    required this.onNext,
    required this.onBack,
    required this.initialData,
    required this.serviceName,
  });

  @override
  State<WorkflowHardwareInstallationStep> createState() =>
      _WorkflowHardwareInstallationStepState();
}

class _WorkflowHardwareInstallationStepState
    extends State<WorkflowHardwareInstallationStep> {
  late String _selectedComponent;
  late TextEditingController _brandController;
  late TextEditingController _modelController;
  late TextEditingController _serialController;
  late TextEditingController _notesController;

  List<String> _componentOptions = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadComponents();
  }

  Future<void> _loadComponents() async {
    try {
      final res = await MySQLDirectService().query(
          "SELECT setting_value FROM app_settings WHERE setting_key = 'hardware_installation_components' LIMIT 1");
      if (mounted) {
        List<String> options;
        if (res.isNotEmpty && res.first['setting_value'] != null) {
          options = List<String>.from(jsonDecode(res.first['setting_value']));
        } else {
          options = [
            "Pantalla / LCD",
            "Batería",
            "Disco Duro / SSD",
            "Memoria RAM",
            "Teclado",
            "Ventilador / Cooler",
            "Cámara",
            "Altavoz",
            "Puerto de Carga",
            "Placa Base",
            "Tarjeta Gráfica",
            "Other"
          ];
        }

        final data = widget.initialData['details_${widget.serviceName}'] ?? {};
        final savedComponent = data['component']?.toString() ?? '';
        if (savedComponent.isNotEmpty && !options.contains(savedComponent)) {
          options.insert(0, savedComponent);
        }

        setState(() {
          _componentOptions = options;
          _selectedComponent =
              savedComponent.isNotEmpty ? savedComponent : options.first;
          _brandController = TextEditingController(text: data['brand'] ?? '');
          _modelController = TextEditingController(text: data['model'] ?? '');
          _serialController =
              TextEditingController(text: data['serial_number'] ?? '');
          _notesController =
              TextEditingController(text: data['raw_notes'] ?? '');
          _isLoading = false;
        });

        _brandController.addListener(_syncData);
        _modelController.addListener(_syncData);
        _serialController.addListener(_syncData);
        _notesController.addListener(_syncData);
      }
    } catch (e) {
      debugPrint("Error loading hardware components: $e");
      if (mounted) _initFallback();
    }
  }

  void _initFallback() {
    final data = widget.initialData['details_${widget.serviceName}'] ?? {};
    _componentOptions = [
      "Pantalla / LCD",
      "Batería",
      "Disco Duro / SSD",
      "Memoria RAM",
      "Teclado",
      "Ventilador / Cooler",
      "Cámara",
      "Altavoz",
      "Puerto de Carga",
      "Placa Base",
      "Tarjeta Gráfica",
      "Other"
    ];
    _selectedComponent = data['component'] ?? _componentOptions.first;
    _brandController = TextEditingController(text: data['brand'] ?? '');
    _modelController = TextEditingController(text: data['model'] ?? '');
    _serialController =
        TextEditingController(text: data['serial_number'] ?? '');
    _notesController = TextEditingController(text: data['raw_notes'] ?? '');
    _isLoading = false;

    _brandController.addListener(_syncData);
    _modelController.addListener(_syncData);
    _serialController.addListener(_syncData);
    _notesController.addListener(_syncData);
  }

  @override
  void dispose() {
    _brandController.dispose();
    _modelController.dispose();
    _serialController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _syncData() {
    String summary = "Componente: $_selectedComponent";
    if (_brandController.text.isNotEmpty) {
      summary += "\nMarca: ${_brandController.text}";
    }
    if (_modelController.text.isNotEmpty) {
      summary += "\nModelo: ${_modelController.text}";
    }
    if (_serialController.text.isNotEmpty) {
      summary += "\nS/N: ${_serialController.text}";
    }
    if (_notesController.text.isNotEmpty) {
      summary += "\nNotas: ${_notesController.text}";
    }

    widget.initialData['details_${widget.serviceName}'] = {
      'component': _selectedComponent,
      'brand': _brandController.text.trim(),
      'model': _modelController.text.trim(),
      'serial_number': _serialController.text.trim(),
      'notes': summary,
      'raw_notes': _notesController.text.trim(),
    };
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());

    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                flex: 2,
                child: DropdownButtonFormField<String>(
                  initialValue: _componentOptions.contains(_selectedComponent)
                      ? _selectedComponent
                      : _componentOptions.first,
                  decoration: const InputDecoration(
                    labelText: "Componente a Instalar",
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.memory_outlined),
                  ),
                  items: _componentOptions.map((String value) {
                    return DropdownMenuItem<String>(
                      value: value,
                      child: Text(value),
                    );
                  }).toList(),
                  onChanged: (newValue) {
                    setState(() {
                      _selectedComponent = newValue!;
                      _syncData();
                    });
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _brandController,
                  decoration: const InputDecoration(
                    labelText: "Marca de la Pieza",
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.branding_watermark_outlined),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: TextField(
                  controller: _modelController,
                  decoration: const InputDecoration(
                    labelText: "Modelo / Parte",
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.memory_outlined),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          TextField(
            controller: _serialController,
            decoration: const InputDecoration(
              labelText: "Número de Serie (S/N)",
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.pin),
            ),
          ),
          const SizedBox(height: 24),
          TextField(
            controller: _notesController,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: "Detalles de la Instalación / Notas",
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
    );
  }
}
