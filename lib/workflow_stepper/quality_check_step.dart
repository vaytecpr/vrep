import 'package:material_ui/material_ui.dart';
import 'package:repsystem/theme.dart';

class WorkflowQualityCheckStep extends StatefulWidget {
  final Function(Map<String, dynamic>) onNext;
  final VoidCallback onBack;
  final Map<String, dynamic> initialData;

  const WorkflowQualityCheckStep({
    super.key,
    required this.onNext,
    required this.onBack,
    required this.initialData,
  });

  @override
  State<WorkflowQualityCheckStep> createState() =>
      _WorkflowQualityCheckStepState();
}

class _WorkflowQualityCheckStepState extends State<WorkflowQualityCheckStep> {
  final Map<String, bool> _checklist = {
    'Boots correctly': false,
    'Ports tested (USB, HDMI, etc.)': false,
    'Screen/Display checked': false,
    'Keyboard/Touchpad verified': false,
    'Battery/Charging tested': false,
    'Wi-Fi/Bluetooth connectivity': false,
    'Exterior cleaned': false,
  };

  @override
  void initState() {
    super.initState();
    if (widget.initialData['qcResults'] != null) {
      final Map<String, dynamic> savedQC = widget.initialData['qcResults'];
      savedQC.forEach((key, value) {
        if (_checklist.containsKey(key)) {
          _checklist[key] = value as bool;
        }
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("STEP 3: QUALITY CONTROL",
              style: TextStyle(
                  fontWeight: FontWeight.bold, color: AppColors.googleBlue)),
          const SizedBox(height: 24),
          Expanded(
            child: ListView(
              children: _checklist.keys.map((String key) {
                return CheckboxListTile(
                  title: Text(key),
                  value: _checklist[key],
                  activeColor: AppColors.googleBlue,
                  onChanged: (bool? value) {
                    setState(() {
                      _checklist[key] = value!;
                    });
                  },
                );
              }).toList(),
            ),
          ),
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TextButton(
                onPressed: widget.onBack,
                child: const Text("BACK"),
              ),
              FilledButton.icon(
                onPressed: () {
                  widget.onNext({'qcResults': _checklist});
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
