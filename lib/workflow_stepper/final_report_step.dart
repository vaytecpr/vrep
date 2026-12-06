import 'package:material_ui/material_ui.dart';
import 'package:repsystem/theme.dart';

class WorkflowFinalReportStep extends StatefulWidget {
  final VoidCallback onFinish;
  final VoidCallback onBack;
  final Map<String, dynamic> data;
  final int stepIndex;
  final int totalSteps;
  final VoidCallback? onChanged;
  final Function(Map<String, dynamic>)? onSaveAndExit;

  const WorkflowFinalReportStep({
    super.key,
    required this.onFinish,
    required this.onBack,
    required this.data,
    this.stepIndex = 1,
    this.totalSteps = 1,
    this.onChanged,
    this.onSaveAndExit,
  });

  @override
  State<WorkflowFinalReportStep> createState() =>
      _WorkflowFinalReportStepState();
}

class _WorkflowFinalReportStepState extends State<WorkflowFinalReportStep> {
  String _finalStatus = 'completed';
  final _resultController = TextEditingController();

  @override
  void initState() {
    super.initState();
    final String status = widget.data['finalStatus'] ?? 'completed';
    // Validamos que el status exista en las opciones del dropdown para evitar errores
    const validOptions = ['completed', 'on_hold', 'cancelled'];
    _finalStatus = validOptions.contains(status) ? status : 'completed';

    _resultController.text = widget.data['finalResult'] ?? '';
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("STEP ${widget.stepIndex} OF ${widget.totalSteps}: FINAL REPORT",
              style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  color: AppColors.googleBlue,
                  letterSpacing: 0.5)),
          const SizedBox(height: 8),
          const Text(
            "Review findings and provide a summary of the technical outcome for the client.",
            style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
          ),
          const SizedBox(height: 24),
          DropdownButtonFormField<String>(
            initialValue: _finalStatus,
            decoration: const InputDecoration(
              labelText: "Final Order Status",
              border: OutlineInputBorder(),
            ),
            items: [
              {'value': 'completed', 'label': 'Completed'},
              {'value': 'on_hold', 'label': 'On Hold (Pending Parts)'},
              {'value': 'cancelled', 'label': 'Cancelled'},
            ]
                .map((s) => DropdownMenuItem(
                    value: s['value'], child: Text(s['label']!)))
                .toList(),
            onChanged: (v) {
              setState(() => _finalStatus = v!);
              widget.onChanged?.call();
            },
          ),
          const SizedBox(height: 20),
          TextFormField(
            controller: _resultController,
            maxLines: 4,
            maxLength: 500,
            onChanged: (v) => widget.onChanged?.call(),
            decoration: const InputDecoration(
              labelText: "Final Result / Notes for Client",
              hintText: "Summary of the repair outcome...",
              border: OutlineInputBorder(),
              alignLabelWithHint: true,
            ),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surfaceGrey,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.borderGrey),
            ),
            child: const Row(
              children: [
                Icon(Icons.info_outline, color: AppColors.googleBlue),
                SizedBox(width: 12),
                Expanded(
                  child: Text(
                    "Review all information before finishing. This will update the order status and save the technical record.",
                    style:
                        TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  TextButton(
                    onPressed: widget.onBack,
                    child: const Text("BACK"),
                  ),
                  const SizedBox(width: 12),
                  OutlinedButton.icon(
                    onPressed: () {
                      if (widget.onSaveAndExit != null) {
                        widget.onSaveAndExit!({
                          'finalStatus': _finalStatus,
                          'finalResult': _resultController.text,
                        });
                      } else {
                        Navigator.pop(context);
                      }
                    },
                    icon: const Icon(Icons.save_outlined, size: 18),
                    label: const Text("GUARDAR Y SALIR"),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.textSecondary,
                      side: BorderSide(
                          color: AppColors.borderGrey.withValues(alpha: 0.5)),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12)),
                    ),
                  ),
                ],
              ),
              FilledButton.icon(
                onPressed: () {
                  widget.data['finalStatus'] = _finalStatus;
                  widget.data['finalResult'] = _resultController.text;
                  widget.onFinish();
                },
                icon: const Icon(Icons.check_circle_outline),
                label: const Text("FINISH WORKFLOW"),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.green,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
