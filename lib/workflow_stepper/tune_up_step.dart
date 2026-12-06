import 'package:material_ui/material_ui.dart';
import 'package:repsystem/theme.dart';

class WorkflowTuneUpStep extends StatefulWidget {
  final Function(Map<String, dynamic>) onNext;
  final VoidCallback onBack;
  final Map<String, dynamic> initialData;
  final String serviceName;

  const WorkflowTuneUpStep({
    super.key,
    required this.onNext,
    required this.onBack,
    required this.initialData,
    required this.serviceName,
  });

  @override
  State<WorkflowTuneUpStep> createState() => _WorkflowTuneUpStepState();
}

class _WorkflowTuneUpStepState extends State<WorkflowTuneUpStep> {
  late TextEditingController _notesController;
  bool _cleaning = false;
  bool _thermalPaste = false;
  bool _fanService = false;
  bool _stressTest = false;

  @override
  void initState() {
    super.initState();
    final data = widget.initialData['details_${widget.serviceName}'] ?? {};
    _notesController = TextEditingController(text: data['raw_notes'] ?? '');
    _cleaning = data['cleaning'] ?? false;
    _thermalPaste = data['thermal_paste'] ?? false;
    _fanService = data['fan_service'] ?? false;
    _stressTest = data['stress_test'] ?? false;

    _notesController.addListener(_syncData);
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  void _syncData() {
    List<String> tasks = [];
    if (_cleaning) tasks.add("Physical Cleaning");
    if (_thermalPaste) tasks.add("Thermal Paste Applied");
    if (_fanService) tasks.add("Fans Serviced");
    if (_stressTest) tasks.add("Stress Test Passed");

    String summary =
        tasks.isNotEmpty ? "Tasks: ${tasks.join(', ')}" : "Tune up in progress";
    if (_notesController.text.isNotEmpty) {
      summary += "\nNotes: ${_notesController.text}";
    }

    widget.initialData['details_${widget.serviceName}'] = {
      'cleaning': _cleaning,
      'thermal_paste': _thermalPaste,
      'fan_service': _fanService,
      'stress_test': _stressTest,
      'notes': summary,
      'raw_notes': _notesController.text.trim(),
    };
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Mantenimiento Preventivo",
              style: TextStyle(
                  fontWeight: FontWeight.bold, color: AppColors.googleBlue)),
          const SizedBox(height: 16),
          Wrap(
            spacing: 20,
            children: [
              _buildCheck(
                  "Physical Cleaning",
                  _cleaning,
                  (v) => setState(() {
                        _cleaning = v!;
                        _syncData();
                      })),
              _buildCheck(
                  "New Thermal Paste",
                  _thermalPaste,
                  (v) => setState(() {
                        _thermalPaste = v!;
                        _syncData();
                      })),
              _buildCheck(
                  "Fans Maintenance",
                  _fanService,
                  (v) => setState(() {
                        _fanService = v!;
                        _syncData();
                      })),
              _buildCheck(
                  "System Stress Test",
                  _stressTest,
                  (v) => setState(() {
                        _stressTest = v!;
                        _syncData();
                      })),
            ],
          ),
          const SizedBox(height: 24),
          TextField(
            controller: _notesController,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: "Observaciones Técnicas",
              border: OutlineInputBorder(),
              hintText: "Ej: Se encontró mucho polvo en el disipador...",
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCheck(String title, bool val, ValueChanged<bool?> onChanged) {
    return SizedBox(
      width: 220,
      child: CheckboxListTile(
        title: Text(title, style: const TextStyle(fontSize: 13)),
        value: val,
        onChanged: onChanged,
        controlAffinity: ListTileControlAffinity.leading,
        contentPadding: EdgeInsets.zero,
        dense: true,
      ),
    );
  }
}
