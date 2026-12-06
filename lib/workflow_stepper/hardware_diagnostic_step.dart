import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:repsystem/mysql_direct_service.dart';

class WorkflowHardwareDiagnosticStep extends StatefulWidget {
  final Function(Map<String, dynamic>) onNext;
  final VoidCallback onBack;
  final Map<String, dynamic> initialData;
  final String serviceName;

  const WorkflowHardwareDiagnosticStep({
    super.key,
    required this.onNext,
    required this.onBack,
    required this.initialData,
    required this.serviceName,
  });

  @override
  State<WorkflowHardwareDiagnosticStep> createState() =>
      _WorkflowHardwareDiagnosticStepState();
}

class _WorkflowHardwareDiagnosticStepState
    extends State<WorkflowHardwareDiagnosticStep> {
  late String _selectedComponent;
  String _status = 'Pending';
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
          "SELECT setting_value FROM app_settings WHERE setting_key = 'hardware_diagnostic_components' LIMIT 1");
      if (mounted) {
        List<String> options;
        if (res.isNotEmpty && res.first['setting_value'] != null) {
          options = List<String>.from(jsonDecode(res.first['setting_value']));
        } else {
          options = [
            "Pantalla / LCD",
            "Batería",
            "Puerto de Carga",
            "Teclado",
            "Trackpad",
            "Altavoces",
            "Cámara",
            "Disco Duro / SSD",
            "Memoria RAM",
            "Placa Base",
            "Wifi / Bluetooth",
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
          _status = data['status'] ?? 'Pending';
          _notesController =
              TextEditingController(text: data['raw_notes'] ?? '');
          _isLoading = false;
        });

        _notesController.addListener(_syncData);
      }
    } catch (e) {
      debugPrint("Error loading diagnostic components: $e");
      if (mounted) _initFallback();
    }
  }

  void _initFallback() {
    final data = widget.initialData['details_${widget.serviceName}'] ?? {};
    _componentOptions = [
      "Pantalla / LCD",
      "Batería",
      "Puerto de Carga",
      "Teclado",
      "Trackpad",
      "Altavoces",
      "Cámara",
      "Disco Duro / SSD",
      "Memoria RAM",
      "Placa Base",
      "Wifi / Bluetooth",
      "Other"
    ];
    _selectedComponent = data['component'] ?? _componentOptions.first;
    _status = data['status'] ?? 'Pending';
    _notesController = TextEditingController(text: data['raw_notes'] ?? '');
    _isLoading = false;

    _notesController.addListener(_syncData);
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  void _syncData() {
    String summary = "Resultado: $_status";
    summary += "\nComponente: $_selectedComponent";
    if (_notesController.text.isNotEmpty) {
      summary += "\nNotas: ${_notesController.text}";
    }

    widget.initialData['details_${widget.serviceName}'] = {
      'status': _status,
      'component': _selectedComponent,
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
          const Text("Diagnóstico de Hardware",
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
          const SizedBox(height: 8),
          const Text("Selecciona el componente y marca su estado.",
              style: TextStyle(color: Colors.grey, fontSize: 13)),
          const SizedBox(height: 24),
          DropdownButtonFormField<String>(
            initialValue: _componentOptions.contains(_selectedComponent)
                ? _selectedComponent
                : _componentOptions.first,
            decoration: const InputDecoration(
              labelText: "Componente / Módulo Analizado",
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.settings_input_component),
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
          const SizedBox(height: 24),
          const Text("Estado del Test:",
              style: TextStyle(fontSize: 12, color: Colors.grey)),
          const SizedBox(height: 8),
          Center(
            child: SegmentedButton<String>(
              segments: const [
                ButtonSegment(
                    value: 'Pending',
                    label: Text('Pendiente'),
                    icon: Icon(Icons.hourglass_empty, size: 16)),
                ButtonSegment(
                    value: 'Passed',
                    label: Text('Aprobado'),
                    icon: Icon(Icons.check_circle_outline, size: 16)),
                ButtonSegment(
                    value: 'Failed',
                    label: Text('Fallido'),
                    icon: Icon(Icons.error_outline, size: 16)),
              ],
              selected: {_status},
              onSelectionChanged: (Set<String> newSelection) {
                setState(() {
                  _status = newSelection.first;
                  _syncData();
                });
              },
            ),
          ),
          const SizedBox(height: 24),
          TextField(
            controller: _notesController,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: "Hallazgos y Observaciones",
              border: OutlineInputBorder(),
              hintText: "Describe detalladamente el estado del componente...",
            ),
          ),
        ],
      ),
    );
  }
}
