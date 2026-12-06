import 'package:material_ui/material_ui.dart';
import 'package:repsystem/theme.dart';

class WorkflowPostOpStep extends StatefulWidget {
  final Function(Map<String, dynamic>) onNext;
  final VoidCallback onBack;
  final Map<String, dynamic> initialData;

  const WorkflowPostOpStep({
    super.key,
    required this.onNext,
    required this.onBack,
    required this.initialData,
  });

  @override
  State<WorkflowPostOpStep> createState() => _WorkflowPostOpStepState();
}

class _WorkflowPostOpStepState extends State<WorkflowPostOpStep> {
  final List<String> _procedures = [
    "Client's original issue resolved",
    "Tested internet connection a minimum of three times",
    "Rebooted a minimum of three times",
    "Verified device is functional in Device Manager",
    "Verified sound device is functional",
    "Verified video device is functional",
    "Removed our tools",
    "Removed all media from the devices",
    "Data imported into proper location",
    "Client data removed from any external device",
    "Validate the Repair",
    "Device Appearance",
    "Accessory Information",
  ];

  final Map<String, bool> _completed = {};
  final TextEditingController _otherProcedureController =
      TextEditingController();

  @override
  void initState() {
    super.initState();
    for (var proc in _procedures) {
      _completed[proc] = false;
    }

    if (widget.initialData['postOpResults'] != null) {
      final Map<String, dynamic> savedData =
          Map<String, dynamic>.from(widget.initialData['postOpResults']);
      final results = savedData['results'] as Map? ?? {};
      results.forEach((key, value) {
        if (_completed.containsKey(key)) {
          _completed[key] = value['completed'] ?? false;
        }
      });
      _otherProcedureController.text = savedData['otherProcedure'] ?? '';
      _otherCompleted = savedData['otherCompleted'] ?? false;
    }
  }

  bool _otherCompleted = false;

  @override
  void dispose() {
    _otherProcedureController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "POST OP - QUALITY CHECK",
            style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 18,
                color: AppColors.googleBlue),
          ),
          const SizedBox(height: 24),

          // Table Header
          Container(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
            decoration: const BoxDecoration(
              color: AppColors.surfaceGrey,
              border: Border(bottom: BorderSide(color: Colors.grey, width: 2)),
            ),
            child: const Row(
              children: [
                SizedBox(
                    width: 40,
                    child: Text("Done",
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 12))),
                Expanded(
                    child: Text("Procedure",
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 12))),
              ],
            ),
          ),

          Expanded(
            child: ListView(
              children: [
                ..._procedures.map((proc) => _buildProcedureRow(proc)),
                _buildOtherRow(),
              ],
            ),
          ),

          const SizedBox(height: 20),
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
                  final results = <String, dynamic>{};
                  _completed.forEach((key, value) {
                    results[key] = {
                      'completed': value,
                    };
                  });

                  widget.onNext({
                    'postOpResults': {
                      'results': results,
                      'otherProcedure': _otherProcedureController.text,
                      'otherCompleted': _otherCompleted,
                    }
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

  Widget _buildProcedureRow(String proc) {
    return Container(
      decoration: BoxDecoration(
        border: Border(
            bottom: BorderSide(color: Colors.grey.withValues(alpha: 0.5))),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 40,
            child: Checkbox(
              value: _completed[proc],
              onChanged: (val) =>
                  setState(() => _completed[proc] = val ?? false),
              activeColor: AppColors.googleBlue,
            ),
          ),
          Expanded(
            child: Text(proc, style: const TextStyle(fontSize: 13)),
          ),
        ],
      ),
    );
  }

  Widget _buildOtherRow() {
    return Container(
      decoration: BoxDecoration(
        border: Border(
            bottom: BorderSide(color: Colors.grey.withValues(alpha: 0.5))),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 40,
            child: Checkbox(
              value: _otherCompleted,
              onChanged: (val) =>
                  setState(() => _otherCompleted = val ?? false),
              activeColor: AppColors.googleBlue,
            ),
          ),
          Expanded(
            child: Row(
              children: [
                const Text("Other: ", style: TextStyle(fontSize: 13)),
                Expanded(
                  child: TextField(
                    controller: _otherProcedureController,
                    decoration: const InputDecoration(
                      isDense: true,
                      contentPadding:
                          EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                    ),
                    style: const TextStyle(fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
