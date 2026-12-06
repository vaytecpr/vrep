import 'package:material_ui/material_ui.dart';
import 'package:repsystem/theme.dart';

class WorkflowSignatureStep extends StatefulWidget {
  final Function(Map<String, dynamic>) onNext;
  final VoidCallback onBack;
  final Map<String, dynamic> initialData;

  const WorkflowSignatureStep({
    super.key,
    required this.onNext,
    required this.onBack,
    required this.initialData,
  });

  @override
  State<WorkflowSignatureStep> createState() => _WorkflowSignatureStepState();
}

class _WorkflowSignatureStepState extends State<WorkflowSignatureStep> {
  bool _termsAccepted = false;

  @override
  void initState() {
    super.initState();
    _termsAccepted = widget.initialData['termsAccepted'] ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.history_edu, color: AppColors.googleBlue, size: 28),
              SizedBox(width: 12),
              Text(
                "Customer Authorization",
                style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            "Review terms and conditions with the customer before proceeding. A digital signature is required for retail walk-ins to authorize the repair process.",
            style: TextStyle(color: AppColors.textSecondary, fontSize: 14),
          ),
          const SizedBox(height: 32),
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                border: Border.all(color: AppColors.borderGrey),
                borderRadius: BorderRadius.circular(12),
                color: Colors.grey[50],
              ),
              child: const Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.draw_outlined,
                        size: 64, color: AppColors.borderGrey),
                    SizedBox(height: 16),
                    Text("Digital Signature Pad Area",
                        style: TextStyle(
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.bold)),
                    Text("(Waiting for customer input...)",
                        style: TextStyle(fontSize: 12, color: Colors.grey)),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          CheckboxListTile(
            title: const Text(
                "Customer has read and accepts the repair terms, privacy policy, and diagnostic fees."),
            value: _termsAccepted,
            onChanged: (val) => setState(() => _termsAccepted = val ?? false),
            controlAffinity: ListTileControlAffinity.leading,
            activeColor: AppColors.googleBlue,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
          const SizedBox(height: 24),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TextButton(onPressed: widget.onBack, child: const Text("BACK")),
              FilledButton(
                onPressed: _termsAccepted
                    ? () => widget.onNext({
                          'termsAccepted': true,
                          'signedAt': DateTime.now().toIso8601String()
                        })
                    : null,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.googleBlue,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                ),
                child: const Text("CONFIRM SIGNATURE"),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
