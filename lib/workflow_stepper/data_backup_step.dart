import 'package:material_ui/material_ui.dart';
import 'package:repsystem/theme.dart';

class WorkflowDataBackupStep extends StatefulWidget {
  final Function(Map<String, dynamic>) onNext;
  final VoidCallback onBack;
  final Map<String, dynamic> initialData;
  final String serviceName;

  const WorkflowDataBackupStep({
    super.key,
    required this.onNext,
    required this.onBack,
    required this.initialData,
    required this.serviceName,
  });

  @override
  State<WorkflowDataBackupStep> createState() => _WorkflowDataBackupStepState();
}

class _WorkflowDataBackupStepState extends State<WorkflowDataBackupStep> {
  late TextEditingController _sizeController;
  late TextEditingController _mediaController;
  late TextEditingController _notesController;
  String _status = 'Pending';

  @override
  void initState() {
    super.initState();
    final data = widget.initialData['details_${widget.serviceName}'] ?? {};
    _sizeController = TextEditingController(text: data['backup_size'] ?? '');
    _mediaController = TextEditingController(text: data['target_media'] ?? '');
    _notesController = TextEditingController(text: data['raw_notes'] ?? '');
    _status = data['status'] ?? 'Pending';

    // Sincronizar cambios en tiempo real
    _sizeController.addListener(_syncData);
    _mediaController.addListener(_syncData);
    _notesController.addListener(_syncData);
  }

  @override
  void dispose() {
    _sizeController.dispose();
    _mediaController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _syncData() {
    // Construimos un resumen textual para el reporte técnico final
    String summary = "Estado: $_status";
    if (_sizeController.text.isNotEmpty) {
      summary += "\nTamaño: ${_sizeController.text}";
    }
    if (_mediaController.text.isNotEmpty) {
      summary += "\nDestino: ${_mediaController.text}";
    }
    if (_notesController.text.isNotEmpty) {
      summary += "\nNotas: ${_notesController.text}";
    }

    widget.initialData['details_${widget.serviceName}'] = {
      'status': _status,
      'backup_size': _sizeController.text.trim(),
      'target_media': _mediaController.text.trim(),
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
          const Text("Respaldo de Datos",
              style: TextStyle(
                  fontWeight: FontWeight.bold, color: AppColors.googleBlue)),
          const SizedBox(height: 16),
          const Text("Progreso del Respaldo:",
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
                    value: 'In Progress',
                    label: Text('En Proceso'),
                    icon: Icon(Icons.sync, size: 16)),
                ButtonSegment(
                    value: 'Completed',
                    label: Text('Completado'),
                    icon: Icon(Icons.check_circle_outline, size: 16)),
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
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _sizeController,
                  decoration: const InputDecoration(
                      labelText: "Tamaño (GB/TB)",
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.storage_outlined)),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: TextField(
                  controller: _mediaController,
                  decoration: const InputDecoration(
                      labelText: "Disco/Nube de Destino",
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.save_alt_outlined)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          TextField(
            controller: _notesController,
            maxLines: 4,
            decoration: const InputDecoration(
                labelText: "Observaciones Adicionales",
                border: OutlineInputBorder()),
          ),
        ],
      ),
    );
  }
}
