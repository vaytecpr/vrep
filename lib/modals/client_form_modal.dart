import 'package:material_ui/material_ui.dart';
import 'package:repsystem/mysql_direct_service.dart';

class ClientFormModal extends StatefulWidget {
  final Map<String, dynamic>? client;
  const ClientFormModal({super.key, this.client});

  @override
  State<ClientFormModal> createState() => _ClientFormModalState();
}

class _ClientFormModalState extends State<ClientFormModal> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _firstNameController;
  late TextEditingController _lastNameController;
  late TextEditingController _emailController;
  late TextEditingController _phoneController;
  late TextEditingController _addressController;

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _firstNameController =
        TextEditingController(text: widget.client?['firstName'] ?? '');
    _lastNameController =
        TextEditingController(text: widget.client?['lastName'] ?? '');
    _emailController =
        TextEditingController(text: widget.client?['email'] ?? '');
    _phoneController =
        TextEditingController(text: widget.client?['primaryPhone'] ?? '');
    _addressController =
        TextEditingController(text: widget.client?['address'] ?? '');
  }

  Future<String> _generateClientId() async {
    final last = await MySQLDirectService().query(
        "SELECT clientId FROM clients WHERE clientId LIKE 'VTC-%' ORDER BY clientId DESC LIMIT 1");
    int nextNumber = 1;
    if (last.isNotEmpty) {
      final lastId = last.first['clientId']?.toString() ?? '';
      final numberStr = lastId.replaceAll(RegExp(r'VTC-?'), '');
      if (numberStr.isNotEmpty && int.tryParse(numberStr) != null) {
        nextNumber = int.parse(numberStr) + 1;
      }
    }
    return 'VTC-${nextNumber.toString().padLeft(3, '0')}';
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    try {
      if (widget.client == null) {
        final id = await _generateClientId();
        await MySQLDirectService().execute(
          "INSERT INTO clients (clientId, firstName, lastName, email, primaryPhone, addressc, createdAt) "
          "VALUES (:id, :fName, :lName, :email, :phone, :addr, NOW())",
          {
            'id': id,
            'fName': _firstNameController.text.trim(),
            'lName': _lastNameController.text.trim(),
            'email': _emailController.text.trim(),
            'phone': _phoneController.text.trim(),
            'addr': _addressController.text.trim(),
          },
        );
      } else {
        await MySQLDirectService().execute(
          "UPDATE clients SET firstName = :fName, lastName = :lName, email = :email, primaryPhone = :phone, addressc = :addr, updatedAt = NOW() WHERE clientId = :id",
          {
            'id': widget.client!['clientId'],
            'fName': _firstNameController.text.trim(),
            'lName': _lastNameController.text.trim(),
            'email': _emailController.text.trim(),
            'phone': _phoneController.text.trim(),
            'addr': _addressController.text.trim(),
          },
        );
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: 500,
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: BorderRadius.circular(16),
        ),
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.client == null ? "Nuevo Cliente" : "Editar Cliente",
                style: textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold, color: colorScheme.onSurface),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                      child: TextFormField(
                          controller: _firstNameController,
                          decoration:
                              const InputDecoration(labelText: "Nombre"),
                          validator: (v) => v!.isEmpty ? "Requerido" : null)),
                  const SizedBox(width: 16),
                  Expanded(
                      child: TextFormField(
                          controller: _lastNameController,
                          decoration:
                              const InputDecoration(labelText: "Apellido"),
                          validator: (v) => v!.isEmpty ? "Requerido" : null)),
                ],
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _phoneController,
                decoration: InputDecoration(
                    labelText: "Teléfono",
                    prefixIcon: Icon(Icons.phone, color: colorScheme.primary)),
                validator: (v) => v!.isEmpty ? "Requerido" : null,
              ),
              const SizedBox(height: 16),
              TextFormField(
                  controller: _emailController,
                  decoration: InputDecoration(
                      labelText: "Email",
                      prefixIcon:
                          Icon(Icons.email, color: colorScheme.primary))),
              const SizedBox(height: 16),
              TextFormField(
                  controller: _addressController,
                  decoration: InputDecoration(
                      labelText: "Dirección",
                      prefixIcon:
                          Icon(Icons.location_on, color: colorScheme.primary))),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text("Cancelar",
                        style: TextStyle(color: colorScheme.secondary)),
                  ),
                  const SizedBox(width: 12),
                  _isSaving
                      ? CircularProgressIndicator(color: colorScheme.primary)
                      : FilledButton(
                          onPressed: _save,
                          style: FilledButton.styleFrom(
                              backgroundColor: colorScheme.primary),
                          child: const Text("Guardar Cliente"),
                        ),
                ],
              )
            ],
          ),
        ),
      ),
    );
  }
}
