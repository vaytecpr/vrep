import 'package:material_ui/material_ui.dart';
import 'package:repsystem/theme.dart';
import 'package:repsystem/mysql_direct_service.dart';
import 'package:repsystem/auth_service.dart';

class RepairUpdateModal extends StatefulWidget {
  final String orderId;
  final String deviceName;

  const RepairUpdateModal({
    super.key,
    required this.orderId,
    required this.deviceName,
  });

  @override
  State<RepairUpdateModal> createState() => _RepairUpdateModalState();
}

class _RepairUpdateModalState extends State<RepairUpdateModal> {
  final _formKey = GlobalKey<FormState>();
  String _repairType = 'Hardware';
  String _status = 'completed';
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _resultController = TextEditingController();
  bool _isLoading = false;

  final List<String> _repairTypes = [
    'Hardware',
    'Software',
    'Maintenance',
    'Cleaning',
    'Upgrade'
  ];
  final List<Map<String, String>> _statusOptions = [
    {'value': 'in_progress', 'label': 'In Progress'},
    {'value': 'completed', 'label': 'Completed'},
    {'value': 'on_hold', 'label': 'On Hold (Pending Parts)'},
    {'value': 'cancelled', 'label': 'Cancelled'},
  ];

  Future<void> _saveRepair() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      // Mapeo de estados para la tabla 'repairs' según el ENUM del esquema
      String repairStatus;
      if (_status == 'completed') {
        repairStatus = 'completed';
        // ignore: curly_braces_in_flow_control_structures
      } else if (_status == 'on_hold')
        // ignore: curly_braces_in_flow_control_structures
        repairStatus = 'pending_parts';
      // ignore: curly_braces_in_flow_control_structures
      else if (_status == 'cancelled')
        // ignore: curly_braces_in_flow_control_structures
        repairStatus = 'failed';
      // ignore: curly_braces_in_flow_control_structures
      else
        // ignore: curly_braces_in_flow_control_structures
        repairStatus = 'partial';

      // 1. Insertar en el historial de reparaciones
      await MySQLDirectService().execute(
          "INSERT INTO repairs (orderId, technicianId, repairType, description, repairStatus, result, repairDate) "
          "VALUES (:oId, :tId, :type, :desc, :stat, :res, NOW())",
          {
            'oId': widget.orderId,
            'tId': AuthService().currentUser?.userId ?? "admin",
            'type': _repairType,
            'desc': _descriptionController.text,
            'stat': repairStatus,
            'res': _resultController.text,
          });

      // 2. Actualizar el estado de la orden principal
      await MySQLDirectService().execute(
          "UPDATE orders SET status = :stat, updatedAt = NOW() WHERE orderId = :oId",
          {'stat': _status, 'oId': widget.orderId});

      if (!mounted) return;
      Navigator.pop(context, true);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Repair details updated successfully")),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error saving details: $e")),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Container(
        width: 500,
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text("Technical Report",
                            style: TextStyle(
                                fontSize: 20, fontWeight: FontWeight.bold)),
                        Text(widget.deviceName,
                            style: const TextStyle(
                                color: AppColors.textSecondary, fontSize: 14)),
                      ],
                    ),
                  ),
                  IconButton(
                      onPressed: () => Navigator.pop(context),
                      icon: const Icon(Icons.close)),
                ],
              ),
              const Divider(height: 32),
              Row(
                children: [
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _repairType,
                      decoration: const InputDecoration(
                          labelText: "Repair Category",
                          border: OutlineInputBorder()),
                      items: _repairTypes
                          .map(
                              (t) => DropdownMenuItem(value: t, child: Text(t)))
                          .toList(),
                      onChanged: (v) => setState(() => _repairType = v!),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: DropdownButtonFormField<String>(
                      initialValue: _status,
                      decoration: const InputDecoration(
                          labelText: "Current Status",
                          border: OutlineInputBorder()),
                      items: _statusOptions
                          .map((s) => DropdownMenuItem(
                              value: s['value'], child: Text(s['label']!)))
                          .toList(),
                      onChanged: (v) => setState(() => _status = v!),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _descriptionController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: "Work Performed / Observations",
                  hintText: "Describe exactly what was fixed or diagnosed...",
                  border: OutlineInputBorder(),
                  alignLabelWithHint: true,
                ),
                validator: (v) =>
                    v!.isEmpty ? "Please describe the work done" : null,
              ),
              const SizedBox(height: 20),
              TextFormField(
                controller: _resultController,
                decoration: const InputDecoration(
                  labelText: "Final Result / Notes for Client",
                  hintText: "E.g. Component replaced, OS reinstalled...",
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 32),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: _isLoading ? null : () => Navigator.pop(context),
                    child: const Text("Cancel"),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    height: 45,
                    child: FilledButton.icon(
                      onPressed: _isLoading ? null : _saveRepair,
                      icon: _isLoading
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white))
                          : const Icon(Icons.save_outlined),
                      label: const Text("SAVE REPORT"),
                      style: FilledButton.styleFrom(
                          backgroundColor: AppColors.googleBlue),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
