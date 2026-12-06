import 'package:material_ui/material_ui.dart';
import 'package:repsystem/theme.dart';

class WorkflowServiceDetailStep extends StatefulWidget {
  final String serviceName;
  final Function(Map<String, dynamic>) onNext;
  final VoidCallback onBack;
  final Map<String, dynamic> initialData;

  const WorkflowServiceDetailStep({
    super.key,
    required this.serviceName,
    required this.onNext,
    required this.onBack,
    required this.initialData,
  });

  @override
  State<WorkflowServiceDetailStep> createState() =>
      _WorkflowServiceDetailStepState();
}

class _WorkflowServiceDetailStepState extends State<WorkflowServiceDetailStep> {
  final _notesController = TextEditingController();
  final _partsController = TextEditingController();

  @override
  void initState() {
    super.initState();
    // Recuperamos datos previos si existen para este servicio específico
    final serviceData =
        widget.initialData['details_${widget.serviceName}'] ?? {};
    _notesController.text = serviceData['notes'] ?? '';
    _partsController.text = serviceData['parts'] ?? '';
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.task_alt, color: AppColors.googleBlue),
              const SizedBox(width: 12),
              Text(
                "TASK: ${widget.serviceName.toUpperCase()}",
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                  color: AppColors.googleBlue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          const Text(
            "Provide details about the work performed for this specific service:",
            style: TextStyle(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 24),
          TextFormField(
            controller: _notesController,
            maxLines: 5,
            decoration: InputDecoration(
              labelText: "Technical Notes for ${widget.serviceName}",
              hintText: "What was done? Any issues found?",
              alignLabelWithHint: true,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 20),
          TextFormField(
            controller: _partsController,
            decoration: const InputDecoration(
              labelText: "Parts or materials used (optional)",
              hintText: "E.g., Alcohol, Thermal paste, Screws...",
              prefixIcon: Icon(Icons.extension_outlined),
              border: OutlineInputBorder(),
            ),
          ),
          const Spacer(),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TextButton(
                onPressed: widget.onBack,
                child: const Text("BACK",
                    style: TextStyle(color: AppColors.textSecondary)),
              ),
              FilledButton.icon(
                onPressed: () {
                  widget.onNext({
                    'details_${widget.serviceName}': {
                      'notes': _notesController.text,
                      'parts': _partsController.text,
                    }
                  });
                },
                icon: const Icon(Icons.arrow_forward),
                label: const Text("CONTINUE"),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.googleBlue,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
