import 'package:material_ui/material_ui.dart';
import 'package:repsystem/theme.dart';

class WorkflowWorkDoneStep extends StatefulWidget {
  final Function(Map<String, dynamic>) onNext;
  final VoidCallback onBack;
  final Map<String, dynamic> initialData;

  const WorkflowWorkDoneStep(
      {super.key,
      required this.onNext,
      required this.onBack,
      required this.initialData});

  @override
  State<WorkflowWorkDoneStep> createState() => _WorkflowWorkDoneStepState();
}

class _WorkflowWorkDoneStepState extends State<WorkflowWorkDoneStep> {
  final _workController = TextEditingController();
  final _partsController = TextEditingController();
  final _hoursController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _workController.text = widget.initialData['workDone'] ?? '';
    _partsController.text = widget.initialData['partsUsed'] ?? '';
    _hoursController.text = widget.initialData['laborHours'] ?? '';
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("STEP 2: REPAIR EXECUTION",
              style: TextStyle(
                  fontWeight: FontWeight.bold, color: AppColors.googleBlue)),
          const SizedBox(height: 24),
          TextFormField(
            controller: _workController,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: "Work Performed",
              hintText: "Describe the technical actions taken...",
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                flex: 2,
                child: TextFormField(
                  controller: _partsController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: "Parts / Components Replaced",
                    hintText: "E.g. 500GB SSD, Thermal Paste...",
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                flex: 1,
                child: TextFormField(
                  controller: _hoursController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: "Labor Hours",
                    prefixIcon: Icon(Icons.timer_outlined),
                    border: OutlineInputBorder(),
                  ),
                ),
              ),
            ],
          ),
          const Spacer(),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TextButton(
                onPressed: widget.onBack,
                child: const Text("BACK"),
              ),
              FilledButton.icon(
                onPressed: () {
                  widget.onNext({
                    'workDone': _workController.text,
                    'partsUsed': _partsController.text,
                    'laborHours': _hoursController.text,
                  });
                },
                icon: const Icon(Icons.arrow_forward),
                label: const Text("NEXT STEP"),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.googleBlue,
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
