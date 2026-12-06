import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:repsystem/mysql_direct_service.dart';
import 'package:repsystem/theme.dart';

class WorkflowMicrosolderingStep extends StatefulWidget {
  final Function(Map<String, dynamic>) onNext;
  final VoidCallback onBack;
  final Map<String, dynamic> initialData;
  final String serviceName;

  const WorkflowMicrosolderingStep({
    super.key,
    required this.onNext,
    required this.onBack,
    required this.initialData,
    required this.serviceName,
  });

  @override
  State<WorkflowMicrosolderingStep> createState() =>
      _WorkflowMicrosolderingStepState();
}

class _WorkflowMicrosolderingStepState
    extends State<WorkflowMicrosolderingStep> {
  late String _selectedComponent;
  late TextEditingController _capacityController;
  late TextEditingController _quantityController;
  late TextEditingController _notesController;
  String _difficulty = 'Bajo';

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
          "SELECT setting_value FROM app_settings WHERE setting_key = 'microsoldering_components' LIMIT 1");
      if (mounted) {
        List<String> options;
        if (res.isNotEmpty && res.first['setting_value'] != null) {
          options = List<String>.from(jsonDecode(res.first['setting_value']));
        } else {
          options = [
            "IC de Carga",
            "IC de Touch",
            "PMIC (Power IC)",
            "Audio Codec",
            "Backlight IC",
            "Wifi/BT IC",
            "FPC Connector",
            "NAND Flash",
            "Baseband IC",
            "Capacitor / Resistor",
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
          _capacityController =
              TextEditingController(text: data['capacity'] ?? '');
          _quantityController =
              TextEditingController(text: data['quantity'] ?? '1');
          _notesController =
              TextEditingController(text: data['raw_notes'] ?? '');
          _difficulty = data['difficulty'] ?? 'Bajo';
          _isLoading = false;
        });

        _capacityController.addListener(_syncData);
        _quantityController.addListener(_syncData);
        _notesController.addListener(_syncData);
      }
    } catch (e) {
      debugPrint("Error loading microsoldering components: $e");
      if (mounted) {
        _initFallback();
      }
    }
  }

  void _initFallback() {
    final data = widget.initialData['details_${widget.serviceName}'] ?? {};
    _componentOptions = [
      "IC de Carga",
      "IC de Touch",
      "PMIC (Power IC)",
      "Audio Codec",
      "Backlight IC",
      "Wifi/BT IC",
      "FPC Connector",
      "NAND Flash",
      "Baseband IC",
      "Capacitor / Resistor",
      "Other"
    ];
    _selectedComponent = data['component'] ?? _componentOptions.first;
    _capacityController = TextEditingController(text: data['capacity'] ?? '');
    _quantityController = TextEditingController(text: data['quantity'] ?? '1');
    _notesController = TextEditingController(text: data['raw_notes'] ?? '');
    _difficulty = data['difficulty'] ?? 'Bajo';
    _isLoading = false;

    _capacityController.addListener(_syncData);
    _quantityController.addListener(_syncData);
    _notesController.addListener(_syncData);
  }

  @override
  void dispose() {
    _capacityController.dispose();
    _quantityController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _syncData() {
    String summary = "Dificultad: $_difficulty";
    summary += "\nComponente: $_selectedComponent";
    if (_capacityController.text.isNotEmpty) {
      summary += "\nCapacidad: ${_capacityController.text}";
    }
    if (_quantityController.text.isNotEmpty) {
      summary += "\nCantidad: ${_quantityController.text}";
    }
    if (_notesController.text.isNotEmpty) {
      summary += "\nNotas: ${_notesController.text}";
    }

    widget.initialData['details_${widget.serviceName}'] = {
      'difficulty': _difficulty,
      'component': _selectedComponent,
      'capacity': _capacityController.text.trim(),
      'quantity': _quantityController.text.trim(),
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
          const Text("Nivel de Dificultad",
              style: TextStyle(
                  fontWeight: FontWeight.bold, color: AppColors.googleBlue)),
          const SizedBox(height: 16),
          Center(
            child: SegmentedButton<String>(
              segments: const [
                ButtonSegment(
                    value: 'Bajo',
                    label: Text('Bajo'),
                    icon: Icon(Icons.speed, size: 16)),
                ButtonSegment(
                    value: 'Medio',
                    label: Text('Medio'),
                    icon: Icon(Icons.bolt, size: 16)),
                ButtonSegment(
                    value: 'Alto',
                    label: Text('Alto'),
                    icon: Icon(Icons.warning_amber_rounded, size: 16)),
              ],
              selected: {_difficulty},
              onSelectionChanged: (Set<String> newSelection) {
                setState(() {
                  _difficulty = newSelection.first;
                  _syncData();
                });
              },
            ),
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: DropdownButtonFormField<String>(
                  initialValue: _componentOptions.contains(_selectedComponent)
                      ? _selectedComponent
                      : _componentOptions.first,
                  decoration: const InputDecoration(
                    labelText: "Componente / IC Reparado",
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.developer_board),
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
              const SizedBox(width: 16),
              Expanded(
                flex: 1,
                child: TextField(
                  controller: _capacityController,
                  decoration: const InputDecoration(
                    labelText: "Capacidad",
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.storage),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                flex: 1,
                child: TextField(
                  controller: _quantityController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: "Cantidad",
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.numbers),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          TextField(
            controller: _notesController,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: "Observaciones Técnicas",
              border: OutlineInputBorder(),
              hintText: "Detalla el proceso realizado...",
            ),
          ),
        ],
      ),
    );
  }
}
