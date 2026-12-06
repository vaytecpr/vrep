import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:repsystem/mysql_direct_service.dart';
import 'package:repsystem/neworderstepper/phone_formatter.dart';
import 'package:repsystem/localization_service.dart';

class AddClientModal extends StatefulWidget {
  final Map<String, dynamic>? client;
  const AddClientModal({super.key, this.client});

  @override
  State<AddClientModal> createState() => _AddClientModalState();
}

class _AddClientModalState extends State<AddClientModal>
    with SingleTickerProviderStateMixin {
  final _formKey = GlobalKey<FormState>();
  late TabController _tabController;
  int _selectedPhoneType = 2; // Default to Cell Phone

  final _idController = TextEditingController();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final List<TextEditingController> _phoneControllers =
      List.generate(4, (_) => TextEditingController());
  final _alternatePhoneController = TextEditingController();
  final _emailController = TextEditingController();
  final _addressController = TextEditingController();
  final _cityController = TextEditingController();
  final _stateController = TextEditingController();
  final _zipCodeController = TextEditingController();

  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    if (widget.client != null) {
      _idController.text = widget.client!['clientId'] ?? '';
      _firstNameController.text = widget.client!['firstName'] ?? '';
      _lastNameController.text = widget.client!['lastName'] ?? '';
      _phoneControllers[_selectedPhoneType].text =
          widget.client!['primaryPhone'] ?? '';
      _alternatePhoneController.text = widget.client!['alternatePhone'] ?? '';
      _emailController.text = widget.client!['email'] ?? '';
      _addressController.text = widget.client!['address'] ?? '';
      _cityController.text = widget.client!['city'] ?? '';
      _stateController.text = widget.client!['state'] ?? '';
      _zipCodeController.text = widget.client!['zipCode'] ?? '';
    } else {
      _generateNextClientId();
    }
  }

  Future<void> _generateNextClientId() async {
    try {
      final result = await MySQLDirectService().query(
          "SELECT clientId FROM clients WHERE clientId LIKE 'VTC-%' ORDER BY clientId DESC LIMIT 1");

      int nextNumber = 1;
      if (result.isNotEmpty) {
        final lastId = result.first['clientId'] as String;
        final numberStr = lastId.replaceAll(RegExp(r'VTC-?'), '');
        if (numberStr.isNotEmpty && int.tryParse(numberStr) != null) {
          nextNumber = int.parse(numberStr) + 1;
        }
      }

      final newId = 'VTC-${nextNumber.toString().padLeft(3, '0')}';

      if (mounted) {
        setState(() {
          _idController.text = newId;
        });
      }
    } catch (e) {
      debugPrint("Error generating client ID: $e");
      if (mounted) {
        setState(() {
          _idController.text =
              'VTC-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';
        });
      }
    }
  }

  Future<void> _saveClient() async {
    if (_firstNameController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('First Name is required')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final Map<String, dynamic> params = {
        'id': _idController.text.trim(),
        'fName': _firstNameController.text.trim(),
        'lName': _lastNameController.text.trim(),
        'pPhone': _phoneControllers[_selectedPhoneType].text.trim(),
        'aPhone': _alternatePhoneController.text.trim(),
        'email': _emailController.text.trim(),
        'addr': _addressController.text.trim(),
        'city': _cityController.text.trim(),
        'state': _stateController.text.trim(),
        'zip': _zipCodeController.text.trim(),
      };

      if (widget.client == null) {
        await MySQLDirectService().execute(
          "INSERT INTO clients (clientId, firstName, lastName, primaryPhone, alternatePhone, email, addressc, city, statec, zipCode, createdAt) "
          "VALUES (:id, :fName, :lName, :pPhone, :aPhone, :email, :addr, :city, :state, :zip, NOW())",
          params,
        );
      } else {
        await MySQLDirectService().execute(
          "UPDATE clients SET firstName = :fName, lastName = :lName, primaryPhone = :pPhone, alternatePhone = :aPhone, "
          "email = :email, addressc = :addr, city = :city, statec = :state, zipCode = :zip, updatedAt = NOW() "
          "WHERE clientId = :id",
          params,
        );
      }

      if (!mounted) return;
      Navigator.pop(context, true);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content: Text(widget.client == null
                ? context.tr('common.save')
                : context.tr('common.save_changes'))),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isSaving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error saving client: $e')),
      );
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _idController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    for (var c in _phoneControllers) {
      c.dispose();
    }
    _alternatePhoneController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _zipCodeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final bool isMobile = size.width < 750;
    final bool isFormValid = _firstNameController.text.trim().isNotEmpty;

    final String clientFullName = widget.client != null
        ? "${widget.client!['firstName']} ${widget.client!['lastName']}"
        : (isFormValid
            ? "${_firstNameController.text} ${_lastNameController.text}"
            : context.tr('clients.add_edit.title_new'));

    final String initials = _firstNameController.text.isNotEmpty
        ? _firstNameController.text[0].toUpperCase()
        : (widget.client != null
            ? widget.client!['firstName'][0].toUpperCase()
            : "?");

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: ConstrainedBox(
        constraints:
            BoxConstraints(maxWidth: 800, maxHeight: size.height * 0.9),
        child: Container(
          color: colorScheme.surface,
          child: Column(
            children: [
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: colorScheme.surface,
                  border: Border(bottom: BorderSide(color: theme.dividerColor)),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor:
                          colorScheme.primary.withValues(alpha: 0.1),
                      child: Text(
                        initials,
                        style: TextStyle(
                            fontSize: 20,
                            color: colorScheme.primary,
                            fontWeight: FontWeight.bold),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            clientFullName.toUpperCase(),
                            style: textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 2),
                          Text(
                              "${context.tr('clients.id')}: ${_idController.text}",
                              style: textTheme.labelSmall?.copyWith(
                                  color: colorScheme.onSurfaceVariant)),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.close),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              Container(
                color: colorScheme.surface,
                child: TabBar(
                  controller: _tabController,
                  labelColor: colorScheme.primary,
                  unselectedLabelColor: colorScheme.onSurfaceVariant,
                  indicatorColor: colorScheme.primary,
                  indicatorWeight: 3,
                  tabs: [
                    Tab(text: context.tr('clients.add_edit.main_contact')),
                    Tab(text: context.tr('clients.add_edit.alt_contact')),
                  ],
                ),
              ),
              Expanded(
                child: TabBarView(
                  controller: _tabController,
                  children: [
                    Form(
                      key: _formKey,
                      child: _buildFormContent(isMobile),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        children: [
                          _sectionHeader(
                              4,
                              context.tr('clients.add_edit.alt_contact'),
                              context.tr('clients.add_edit.alt_phone_desc')),
                          const SizedBox(height: 16),
                          _buildTextField(
                            context.tr('clients.profile.alt_phone'),
                            _alternatePhoneController,
                            keyboardType: TextInputType.phone,
                            inputFormatters: [PhoneInputFormatter()],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                decoration: BoxDecoration(
                  color: colorScheme.surface,
                  border: Border(top: BorderSide(color: theme.dividerColor)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(context.tr('common.cancel'),
                          style: TextStyle(
                              color: colorScheme.secondary,
                              fontWeight: FontWeight.bold)),
                    ),
                    FilledButton(
                      onPressed:
                          (isFormValid && !_isSaving) ? _saveClient : null,
                      style: FilledButton.styleFrom(
                        backgroundColor: colorScheme.primary,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 40, vertical: 16),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8)),
                      ),
                      child: _isSaving
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(
                                  strokeWidth: 2, color: Colors.white))
                          : Text(widget.client == null
                              ? context.tr('clients.add_edit.register_btn')
                              : context.tr('clients.add_edit.update_btn')),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFormContent(bool isMobile) {
    final personalDetails = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader(1, context.tr('clients.add_edit.name_addr'),
            "${context.tr('clients.id')}: ${_idController.text}"),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
                child: _buildTextField(
                    context.tr('clients.add_edit.first_name'),
                    _firstNameController,
                    onChanged: (_) => setState(() {}))),
            const SizedBox(width: 16),
            Expanded(
                child: _buildTextField(context.tr('clients.add_edit.last_name'),
                    _lastNameController)),
          ],
        ),
        const SizedBox(height: 16),
        _buildTextField(context.tr('clients.address'), _addressController),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
                flex: 3,
                child: _buildTextField(
                    context.tr('clients.add_edit.city'), _cityController)),
            const SizedBox(width: 12),
            Expanded(
                flex: 1,
                child: _buildTextField(
                    context.tr('clients.add_edit.state'), _stateController)),
            const SizedBox(width: 12),
            Expanded(
                flex: 2,
                child: _buildTextField(
                  context.tr('clients.add_edit.zip'),
                  _zipCodeController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                )),
          ],
        ),
        const SizedBox(height: 24),
        _sectionHeader(2, context.tr('clients.add_edit.email_sec'),
            context.tr('clients.add_edit.email_desc')),
        const SizedBox(height: 16),
        _buildTextField(context.tr('clients.email'), _emailController,
            keyboardType: TextInputType.emailAddress),
      ],
    );

    final phoneDetails = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader(3, context.tr('clients.add_edit.phone_sec'),
            context.tr('clients.add_edit.phone_desc')),
        const SizedBox(height: 16),
        RadioGroup<int>(
          groupValue: _selectedPhoneType,
          onChanged: (v) => setState(() => _selectedPhoneType = v!),
          child: Column(
            children: [
              _phoneOption(0, context.tr('clients.add_edit.phone_home')),
              _phoneOption(1, context.tr('clients.add_edit.phone_work')),
              _phoneOption(2, context.tr('clients.add_edit.phone_cell')),
              _phoneOption(3, context.tr('clients.add_edit.phone_other')),
            ],
          ),
        ),
      ],
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: isMobile
          ? Column(children: [
              personalDetails,
              const SizedBox(height: 32),
              const Divider(),
              const SizedBox(height: 32),
              phoneDetails
            ])
          : IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(flex: 6, child: personalDetails),
                  const VerticalDivider(width: 48, thickness: 1),
                  Expanded(flex: 4, child: phoneDetails),
                ],
              ),
            ),
    );
  }

  Widget _sectionHeader(int number, String title, String subtitle) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            CircleAvatar(
                radius: 12,
                backgroundColor: colorScheme.primary,
                child: Text("$number",
                    style: TextStyle(
                        fontSize: 12,
                        color: colorScheme.onPrimary,
                        fontWeight: FontWeight.bold))),
            const SizedBox(width: 12),
            Text(title,
                style: textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.bold)),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(left: 36, bottom: 8),
          child: Text(subtitle,
              style: textTheme.bodySmall
                  ?.copyWith(color: colorScheme.onSurfaceVariant)),
        ),
      ],
    );
  }

  Widget _phoneOption(int index, String label) {
    bool isSelected = _selectedPhoneType == index;
    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        children: [
          InkWell(
            onTap: () => setState(() => _selectedPhoneType = index),
            child: Row(
              children: [
                Radio<int>(
                  value: index,
                  activeColor: colorScheme.primary,
                ),
                Text(label, style: const TextStyle(fontSize: 14)),
              ],
            ),
          ),
          if (isSelected)
            Padding(
              padding: const EdgeInsets.only(left: 48),
              child: _buildTextField(
                  context.tr('clients.add_edit.phone_number'),
                  _phoneControllers[index],
                  keyboardType: TextInputType.phone,
                  inputFormatters: [PhoneInputFormatter()]),
            ),
        ],
      ),
    );
  }

  Widget _buildTextField(
    String label,
    TextEditingController controller, {
    IconData? icon,
    ValueChanged<String>? onChanged,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    bool readOnly = false,
  }) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return TextFormField(
      controller: controller,
      onChanged: onChanged,
      validator: validator,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      readOnly: readOnly,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: icon != null
            ? Icon(icon, size: 20, color: colorScheme.primary)
            : null,
        border: OutlineInputBorder(
            borderSide: BorderSide(color: theme.dividerColor)),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
      ),
    );
  }
}
