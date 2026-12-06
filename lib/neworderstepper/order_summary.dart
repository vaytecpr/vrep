import 'package:material_ui/material_ui.dart';
import 'package:repsystem/theme.dart';

class OrderSummaryForm extends StatelessWidget {
  final Map<String, dynamic> data;
  final VoidCallback onBack;
  final VoidCallback onFinish;

  const OrderSummaryForm({
    super.key,
    required this.data,
    required this.onBack,
    required this.onFinish,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 800,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.5),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(24, 16, 16, 16),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.borderGrey)),
            ),
            child: const Row(
              children: [
                Icon(Icons.assignment_turned_in_outlined,
                    color: AppColors.googleBlue),
                SizedBox(width: 12),
                Text(
                  'ORDER SUMMARY & CONFIRMATION',
                  style: TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.bold,
                      fontSize: 18),
                ),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  _buildSummarySection(
                    "Client Information",
                    Icons.person_outline,
                    {
                      "Name": "${data['firstName']} ${data['lastName']}",
                      "Phone": data['phoneNumber'] ?? "N/A",
                      "Email": data['email']?.isEmpty ?? true
                          ? "N/A"
                          : data['email'],
                      "Address":
                          "${data['address1']}, ${data['city']}, ${data['state']}",
                    },
                  ),
                  const SizedBox(height: 20),
                  _buildSummarySection(
                    "Device Information",
                    Icons.devices_outlined,
                    {
                      "Type": data['deviceType'],
                      "Brand/Model": "${data['brand']} ${data['model']}",
                      "Serial": data['serial']?.isEmpty ?? true
                          ? "N/A"
                          : data['serial'],
                      "Password": data['password']?.isEmpty ?? true
                          ? "None"
                          : data['password'],
                    },
                  ),
                  const SizedBox(height: 20),
                  _buildSummarySection(
                    "Service Details",
                    Icons.build_circle_outlined,
                    {
                      "Service Type": data['serviceType'],
                      "Accessories": data['accessories']?.isEmpty ?? true
                          ? "None"
                          : data['accessories'],
                      "Physical Condition":
                          data['deviceCondition']?.isEmpty ?? true
                              ? "Good"
                              : data['deviceCondition'],
                      "Problem Symptoms": data['problem'],
                    },
                  ),
                ],
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: AppColors.borderGrey)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton(
                  onPressed: onBack,
                  child: const Text("BACK",
                      style: TextStyle(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.bold)),
                ),
                FilledButton.icon(
                  onPressed: onFinish,
                  icon: const Icon(Icons.check_circle, size: 18),
                  label: const Text("CREATE ORDER"),
                  style: FilledButton.styleFrom(
                    backgroundColor: Colors.green[700],
                    padding: const EdgeInsets.symmetric(
                        horizontal: 40, vertical: 16),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummarySection(
      String title, IconData icon, Map<String, String> fields) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceGrey,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.borderGrey),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: AppColors.googleBlue),
              const SizedBox(width: 10),
              Text(title,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: AppColors.googleBlue)),
            ],
          ),
          const Divider(height: 24),
          ...fields.entries.map((e) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                        width: 130,
                        child: Text("${e.key}:",
                            style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                color: AppColors.textSecondary,
                                fontSize: 13))),
                    Expanded(
                        child: Text(e.value,
                            style: const TextStyle(
                                color: AppColors.textPrimary, fontSize: 13))),
                  ],
                ),
              )),
        ],
      ),
    );
  }
}
