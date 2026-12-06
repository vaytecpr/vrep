import 'package:material_ui/material_ui.dart';
import 'package:repsystem/theme.dart';

class DataServiceForm extends StatefulWidget {
  final Function(Map<String, dynamic>) onNext;
  final VoidCallback onBack;

  const DataServiceForm(
      {super.key, required this.onNext, required this.onBack});

  @override
  State<DataServiceForm> createState() => _DataServiceFormState();
}

class _DataServiceFormState extends State<DataServiceForm> {
  final _notesController = TextEditingController();
  String _backupScope = "Full Backup (All Files)";
  String _targetMedia = "External Storage (HDD/SSD)";

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 800,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 20)],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: const BoxDecoration(
                border:
                    Border(bottom: BorderSide(color: AppColors.borderGrey))),
            child: const Row(
              children: [
                Icon(Icons.storage, color: AppColors.googleBlue),
                SizedBox(width: 12),
                Text('DATA BACKUP SPECIFICATIONS',
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              ],
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                      "Since a backup service is requested, please specify the scope and target."),
                  const SizedBox(height: 32),
                  _buildDropdown(
                      "Backup Scope",
                      _backupScope,
                      [
                        "Full Backup (All Files)",
                        "User Profile Only",
                        "Specific Folders (See Notes)"
                      ],
                      (v) => setState(() => _backupScope = v!)),
                  const SizedBox(height: 24),
                  _buildDropdown(
                      "Target Media",
                      _targetMedia,
                      [
                        "External Storage (HDD/SSD)",
                        "Cloud Storage",
                        "New Device Migration"
                      ],
                      (v) => setState(() => _targetMedia = v!)),
                  const SizedBox(height: 24),
                  TextField(
                    controller: _notesController,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      labelText: "Folders to prioritize or exclusion notes",
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Container(
            padding: const EdgeInsets.all(24),
            decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: AppColors.borderGrey))),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton(onPressed: widget.onBack, child: const Text("BACK")),
                FilledButton(
                  onPressed: () => widget.onNext({
                    'backupScope': _backupScope,
                    'targetMedia': _targetMedia,
                    'backupNotes': _notesController.text,
                  }),
                  style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFEF6C00)),
                  child: const Text("NEXT"),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDropdown(String label, String value, List<String> items,
      Function(String?) onChanged) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      decoration:
          InputDecoration(labelText: label, border: const OutlineInputBorder()),
      items:
          items.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
      onChanged: onChanged,
    );
  }
}
