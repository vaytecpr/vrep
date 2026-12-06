import 'package:material_ui/material_ui.dart';
import 'package:repsystem/theme.dart';

class ServiceConditionsForm extends StatefulWidget {
  final Function(Map<String, dynamic>)? onNext;
  final VoidCallback? onBack;

  const ServiceConditionsForm({super.key, this.onNext, this.onBack});

  @override
  State<ServiceConditionsForm> createState() => _ServiceConditionsFormState();
}

class _ServiceConditionsFormState extends State<ServiceConditionsForm> {
  final _accessoriesController = TextEditingController();
  final _conditionController = TextEditingController();
  String _serviceType = "Repair";
  bool _dataBackup = false;

  @override
  void dispose() {
    _accessoriesController.dispose();
    _conditionController.dispose();
    super.dispose();
  }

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
              offset: const Offset(0, 10)),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(24, 16, 16, 16),
            decoration: const BoxDecoration(
                border:
                    Border(bottom: BorderSide(color: AppColors.borderGrey))),
            child: const Row(
              children: [
                Text('SERVICE & CONDITIONS',
                    style: TextStyle(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.bold,
                        fontSize: 18)),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _sectionHeader(
                      1, "Service Type", "What kind of work is required?"),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    initialValue: _serviceType,
                    decoration: const InputDecoration(
                        labelText: "Service Category",
                        border: OutlineInputBorder()),
                    items: [
                      "Repair",
                      "Maintenance",
                      "Upgrade",
                      "Parts / Replacement",
                      "Other"
                    ]
                        .map((s) => DropdownMenuItem(value: s, child: Text(s)))
                        .toList(),
                    onChanged: (v) => setState(() => _serviceType = v!),
                  ),
                  const SizedBox(height: 32),
                  _sectionHeader(2, "Device State",
                      "Physical conditions and included items"),
                  const SizedBox(height: 16),
                  _buildTextField("Included Accessories (Charger, Bag, etc.)",
                      controller: _accessoriesController),
                  const SizedBox(height: 16),
                  _buildTextField(
                      "Physical Condition (Scratches, Dents, Cracks)",
                      controller: _conditionController,
                      maxLines: 2),
                  const SizedBox(height: 32),
                  _sectionHeader(3, "Data Security",
                      "Has the client backed up their information?"),
                  const SizedBox(height: 16),
                  _checkboxItem("Client has backed up their data", _dataBackup,
                      (v) => setState(() => _dataBackup = v!)),
                ],
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: AppColors.borderGrey))),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton(
                    onPressed: widget.onBack,
                    child: const Text("BACK",
                        style: TextStyle(
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.bold))),
                FilledButton(
                  onPressed: () {
                    if (widget.onNext != null) {
                      widget.onNext!({
                        'serviceType': _serviceType,
                        'accessories': _accessoriesController.text,
                        'deviceCondition': _conditionController.text,
                        'dataBackup': _dataBackup,
                      });
                    }
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFEF6C00),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 40, vertical: 16),
                  ),
                  child: const Text("NEXT"),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionHeader(int number, String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            CircleAvatar(
                radius: 12,
                backgroundColor: AppColors.googleBlue,
                child: Text("$number",
                    style: const TextStyle(
                        fontSize: 12,
                        color: Colors.white,
                        fontWeight: FontWeight.bold))),
            const SizedBox(width: 12),
            Text(title,
                style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: AppColors.textPrimary)),
          ],
        ),
        Padding(
            padding: const EdgeInsets.only(left: 36, bottom: 8),
            child: Text(subtitle,
                style: const TextStyle(
                    fontSize: 12, color: AppColors.textSecondary))),
      ],
    );
  }

  Widget _buildTextField(String label,
      {TextEditingController? controller, int maxLines = 1}) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        floatingLabelBehavior: FloatingLabelBehavior.auto,
      ),
    );
  }

  Widget _checkboxItem(
      String label, bool value, void Function(bool?) onChanged) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: InkWell(
        onTap: () => onChanged(!value),
        borderRadius: BorderRadius.circular(8),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: value
                ? AppColors.googleBlue.withValues(alpha: 0.5)
                : Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: value ? AppColors.googleBlue : AppColors.borderGrey,
              width: 1.5,
            ),
          ),
          child: Row(
            children: [
              Icon(
                value ? Icons.check_box : Icons.check_box_outline_blank,
                color: value ? AppColors.googleBlue : AppColors.textSecondary,
                size: 20,
              ),
              const SizedBox(width: 10),
              Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: value ? FontWeight.bold : FontWeight.normal,
                  color: value ? AppColors.googleBlue : AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
