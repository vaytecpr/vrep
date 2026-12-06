import 'package:material_ui/material_ui.dart';
import 'package:repsystem/theme.dart';

class WorkflowDiagnosisStep extends StatefulWidget {
  final Function(Map<String, dynamic>) onNext;
  final VoidCallback onBack;
  final Map<String, dynamic> initialData;

  const WorkflowDiagnosisStep({
    super.key,
    required this.onNext,
    required this.onBack,
    required this.initialData,
  });

  @override
  State<WorkflowDiagnosisStep> createState() => _WorkflowDiagnosisStepState();
}

class _WorkflowDiagnosisStepState extends State<WorkflowDiagnosisStep> {
  final _formKey = GlobalKey<FormState>();
  String _repairType = 'Hardware';
  final _notesController = TextEditingController();
  late List<String> _selectedServices;

  final List<String> _repairTypes = [
    'Hardware',
    'Software',
    'Maintenance',
    'Cleaning',
    'Upgrade'
  ];

  @override
  void initState() {
    super.initState();
    _repairType = widget.initialData['repairType'] ?? 'Hardware';
    _notesController.text = widget.initialData['diagnosisNotes'] ?? '';

    // Obtenemos solo los servicios marcados como true
    final Map<String, bool> servicesMap =
        Map<String, bool>.from(widget.initialData['selectedServices'] ?? {});
    _selectedServices =
        servicesMap.entries.where((e) => e.value).map((e) => e.key).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("STEP 2: TECHNICAL DIAGNOSIS",
                style: TextStyle(
                    fontWeight: FontWeight.bold, color: AppColors.googleBlue)),
            const SizedBox(height: 24),
            if (_selectedServices.isNotEmpty) ...[
              const Text("Planned Services:",
                  style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                      color: AppColors.textSecondary)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _selectedServices
                    .map((s) => Chip(
                          label: Text(s,
                              style: const TextStyle(
                                  fontSize: 12,
                                  color: AppColors.googleBlue,
                                  fontWeight: FontWeight.bold)),
                          backgroundColor:
                              AppColors.googleBlue.withValues(alpha: 0.5),
                          side: const BorderSide(
                              color: AppColors.googleBlue, width: 0.5),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20)),
                        ))
                    .toList(),
              ),
              const SizedBox(height: 24),
            ],
            DropdownButtonFormField<String>(
              initialValue: _repairType,
              decoration: const InputDecoration(
                labelText: "Repair Category",
                border: OutlineInputBorder(),
              ),
              items: _repairTypes
                  .map((t) => DropdownMenuItem(value: t, child: Text(t)))
                  .toList(),
              onChanged: (v) => setState(() => _repairType = v ?? 'Hardware'),
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _notesController,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: "Diagnosis Details",
                hintText: "Enter the findings after technical inspection...",
                border: OutlineInputBorder(),
              ),
              validator: (v) => (v == null || v.isEmpty)
                  ? "Please provide diagnosis details"
                  : null,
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
                    if (_formKey.currentState!.validate()) {
                      widget.onNext({
                        'repairType': _repairType,
                        'diagnosisNotes': _notesController.text,
                      });
                    }
                  },
                  icon: const Icon(Icons.arrow_forward),
                  label: const Text("NEXT STEP"),
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.googleBlue,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24, vertical: 12),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
