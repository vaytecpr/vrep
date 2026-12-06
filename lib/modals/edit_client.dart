import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:repsystem/mysql_direct_service.dart';
import 'package:repsystem/theme.dart';
import 'package:repsystem/neworderstepper/phone_formatter.dart';

class EditClientModal extends StatefulWidget {
  final String clientId;
  final Map<String, dynamic> initialData;

  const EditClientModal({
    super.key,
    required this.clientId,
    required this.initialData,
  });

  @override
  State<EditClientModal> createState() => _EditClientModalState();
}

class _EditClientModalState extends State<EditClientModal> {
  late TextEditingController _firstNameController;
  late TextEditingController _lastNameController;
  late TextEditingController _phoneController;
  late TextEditingController _alternatePhoneController;
  late TextEditingController _addressController;
  late TextEditingController _cityController;
  late TextEditingController _stateController;
  late TextEditingController _zipCodeController;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _firstNameController =
        TextEditingController(text: widget.initialData['firstName'] ?? '');
    _lastNameController =
        TextEditingController(text: widget.initialData['lastName'] ?? '');
    _phoneController =
        TextEditingController(text: widget.initialData['primaryPhone'] ?? '');
    _alternatePhoneController =
        TextEditingController(text: widget.initialData['alternatePhone'] ?? '');
    _addressController =
        TextEditingController(text: widget.initialData['address'] ?? '');
    _cityController =
        TextEditingController(text: widget.initialData['city'] ?? '');
    _stateController =
        TextEditingController(text: widget.initialData['state'] ?? '');
    _zipCodeController =
        TextEditingController(text: widget.initialData['zipCode'] ?? '');
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _phoneController.dispose();
    _alternatePhoneController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _zipCodeController.dispose();
    super.dispose();
  }

  Future<void> _updateClient() async {
    if (_firstNameController.text.trim().isEmpty) return;

    setState(() => _isSaving = true);
    try {
      await MySQLDirectService().execute(
        "UPDATE clients SET firstName = :firstName, lastName = :lastName, primaryPhone = :primaryPhone, alternatePhone = :alternatePhone, address = :address, city = :city, state = :state, zipCode = :zipCode, updatedAt = NOW() WHERE clientId = :clientId",
        {
          'firstName': _firstNameController.text.trim(),
          'lastName': _lastNameController.text.trim(),
          'primaryPhone': _phoneController.text.trim(),
          'alternatePhone': _alternatePhoneController.text.trim(),
          'address': _addressController.text.trim(),
          'city': _cityController.text.trim(),
          'state': _stateController.text.trim(),
          'zipCode': _zipCodeController.text.trim(),
          'clientId': widget.clientId,
        },
      );

      if (!mounted) return;
      Navigator.pop(context, true); // Retornamos true para refrescar el perfil
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error updating client: $e')),
      );
    }
  }

  Future<void> _deleteClient() async {
    // Diálogo de confirmación de seguridad
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Delete Client"),
        content: const Text(
            "Are you sure you want to delete this client? This action cannot be undone and may affect related records."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text("Delete"),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    setState(() => _isSaving = true);
    try {
      await MySQLDirectService().execute(
        "DELETE FROM clients WHERE clientId = :clientId",
        {'clientId': widget.clientId},
      );

      if (!mounted) return;
      Navigator.pop(context,
          "deleted"); // Retornamos un string específico para identificar la eliminación
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error deleting client: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 550),
        child: SizedBox(
          width: screenWidth > 600 ? 550 : screenWidth * 0.95,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Header con línea divisora
              Container(
                padding: const EdgeInsets.fromLTRB(24, 20, 16, 20),
                decoration: const BoxDecoration(
                  border:
                      Border(bottom: BorderSide(color: AppColors.borderGrey)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      "Edit Client Details",
                      style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textPrimary),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close,
                          color: AppColors.textSecondary),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              Flexible(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                              child: _buildTextField(
                                  "First Name", _firstNameController)),
                          const SizedBox(width: 16),
                          Expanded(
                              child: _buildTextField(
                                  "Last Name", _lastNameController)),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: _buildTextField(
                              "Primary Phone",
                              _phoneController,
                              keyboardType: TextInputType.phone,
                              inputFormatters: [PhoneInputFormatter()],
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _buildTextField(
                              "Alternate Phone",
                              _alternatePhoneController,
                              keyboardType: TextInputType.phone,
                              inputFormatters: [PhoneInputFormatter()],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      _buildTextField("Address", _addressController),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                              flex: 2,
                              child: _buildTextField("City", _cityController)),
                          const SizedBox(width: 16),
                          Expanded(
                              child:
                                  _buildTextField("State", _stateController)),
                          const SizedBox(width: 16),
                          Expanded(
                            child: _buildTextField(
                              "Zip Code",
                              _zipCodeController,
                              keyboardType: TextInputType.number,
                              inputFormatters: [
                                FilteringTextInputFormatter.digitsOnly
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 30),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          if (!_isSaving)
                            TextButton.icon(
                              onPressed: _deleteClient,
                              icon: const Icon(Icons.delete_outline,
                                  color: Colors.red),
                              label: const Text("Delete Client",
                                  style: TextStyle(color: Colors.red)),
                            )
                          else
                            const SizedBox.shrink(),
                          Row(
                            children: [
                              TextButton(
                                onPressed: () => Navigator.pop(context),
                                child: const Text("Cancel",
                                    style: TextStyle(
                                        color: AppColors.textSecondary)),
                              ),
                              const SizedBox(width: 12),
                              _isSaving
                                  ? const CircularProgressIndicator()
                                  : FilledButton(
                                      onPressed: _updateClient,
                                      child: const Text("Update Information"),
                                    ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTextField(
    String label,
    TextEditingController controller, {
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      ),
    );
  }
}
