import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:repsystem/theme.dart';
import 'package:repsystem/neworderstepper/phone_formatter.dart';

class ContactPreferencesForm extends StatefulWidget {
  final Function(Map<String, dynamic>)? onNext;
  final Function(Map<String, dynamic>)? onChanged;
  final VoidCallback? onCancel;
  final Map<String, dynamic>? initialData;

  const ContactPreferencesForm(
      {super.key,
      this.onNext,
      this.onChanged,
      this.onCancel,
      this.initialData});

  @override
  State<ContactPreferencesForm> createState() => _ContactPreferencesFormState();
}

class _ContactPreferencesFormState extends State<ContactPreferencesForm>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  int _selectedPhoneType = 0; // 0: Home, 1: Work, 2: Cell, 3: Other

  // Controladores de texto para capturar los datos
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _address1Controller = TextEditingController();
  final _address2Controller = TextEditingController();
  final _cityController = TextEditingController();
  final _stateController = TextEditingController();
  final _zipCodeController = TextEditingController();
  final _emailController = TextEditingController();
  final List<TextEditingController> _phoneControllers =
      List.generate(4, (_) => TextEditingController());
  final List<TextEditingController> _extControllers =
      List.generate(4, (_) => TextEditingController());

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);

    if (widget.initialData != null) {
      _firstNameController.text =
          widget.initialData!['firstName']?.toString() ?? '';
      _lastNameController.text =
          widget.initialData!['lastName']?.toString() ?? '';
      _address1Controller.text =
          widget.initialData!['address1']?.toString() ?? '';
      _cityController.text = widget.initialData!['city']?.toString() ?? '';
      _stateController.text = widget.initialData!['state']?.toString() ?? '';
      _zipCodeController.text =
          widget.initialData!['zipCode']?.toString() ?? '';
      _emailController.text = widget.initialData!['email']?.toString() ?? '';
      _phoneControllers[_selectedPhoneType].text =
          widget.initialData!['phoneNumber']?.toString() ?? '';
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _address1Controller.dispose();
    _address2Controller.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _zipCodeController.dispose();
    _emailController.dispose();
    for (var controller in _phoneControllers) {
      controller.dispose();
    }
    for (var controller in _extControllers) {
      controller.dispose();
    }
    super.dispose();
  }

  /// Notifica al widget padre sobre los cambios actuales para actualizar el resumen
  void _notifyParent() {
    if (widget.onChanged != null) {
      widget.onChanged!({
        'firstName': _firstNameController.text,
        'lastName': _lastNameController.text,
        'address1': _address1Controller.text,
        'address2': _address2Controller.text,
        'city': _cityController.text,
        'state': _stateController.text,
        'zipCode': _zipCodeController.text,
        'email': _emailController.text,
        'phoneNumber': _phoneControllers[_selectedPhoneType].text,
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final bool isMobile = size.width < 750;

    return Container(
      width: isMobile ? size.width * 0.95 : 800,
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
          // Cabecera estilizada
          Container(
            padding: const EdgeInsets.fromLTRB(24, 16, 16, 16),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.borderGrey)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'CONTACT PREFERENCES',
                  style: TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.bold,
                      fontSize: 18),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: AppColors.textSecondary),
                  onPressed: widget.onCancel,
                ),
              ],
            ),
          ),

          // Tabs reales de la aplicación
          TabBar(
            controller: _tabController,
            labelColor: AppColors.googleBlue,
            unselectedLabelColor: AppColors.textSecondary,
            indicatorColor: AppColors.googleBlue,
            indicatorWeight: 3,
            tabs: const [
              Tab(text: "MAIN CONTACT"),
              Tab(text: "ALTERNATE CONTACT"),
            ],
          ),

          // Contenido principal scrolleable
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildFormContent(),
                const Center(child: Text("No alternate contact configured")),
              ],
            ),
          ),

          // Botones de acción inferiores
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: AppColors.borderGrey)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton(
                  onPressed: widget.onCancel,
                  child: const Text("CANCEL",
                      style: TextStyle(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.bold)),
                ),
                FilledButton(
                  onPressed: () {
                    if (widget.onNext != null) {
                      // Capturamos todos los datos en un mapa para el siguiente paso
                      final data = {
                        'firstName': _firstNameController.text,
                        'lastName': _lastNameController.text,
                        'address1': _address1Controller.text,
                        'address2': _address2Controller.text,
                        'city': _cityController.text,
                        'state': _stateController.text,
                        'zipCode': _zipCodeController.text,
                        'email': _emailController.text,
                        'phoneType': _selectedPhoneType,
                        'phoneNumber':
                            _phoneControllers[_selectedPhoneType].text,
                        'extension': _extControllers[_selectedPhoneType].text,
                      };
                      widget.onNext!(data);
                    }
                  },
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(
                        0xFFEF6C00), // Naranja temático para órdenes
                    padding: const EdgeInsets.symmetric(
                        horizontal: 40, vertical: 16),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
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

  Widget _buildFormContent() {
    final bool isMobile = MediaQuery.of(context).size.width < 750;

    final personalDetails = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader(
            1, "Name and Address", "Verify client contact information"),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
                child: _buildTextField("First Name",
                    controller: _firstNameController,
                    onChanged: (_) => _notifyParent())),
            const SizedBox(width: 16),
            Expanded(
                child: _buildTextField("Last Name",
                    controller: _lastNameController,
                    onChanged: (_) => _notifyParent())),
          ],
        ),
        const SizedBox(height: 16),
        _buildTextField("Address 1",
            controller: _address1Controller, onChanged: (_) => _notifyParent()),
        const SizedBox(height: 16),
        _buildTextField("Address 2",
            controller: _address2Controller, onChanged: (_) => _notifyParent()),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
                flex: 3,
                child: _buildTextField("City",
                    controller: _cityController,
                    onChanged: (_) => _notifyParent())),
            const SizedBox(width: 12),
            Expanded(
                flex: 1,
                child: _buildTextField("State",
                    controller: _stateController,
                    onChanged: (_) => _notifyParent())),
            const SizedBox(width: 12),
            Expanded(
                flex: 2,
                child: _buildTextField(
                  "Zip Code",
                  controller: _zipCodeController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  onChanged: (_) => _notifyParent(),
                )),
          ],
        ),
        const SizedBox(height: 24),
        _sectionHeader(
            2, "Email Address", "Required for service status updates"),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
                child: _buildTextField(
              "Email",
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              onChanged: (_) => _notifyParent(),
            )),
            const SizedBox(width: 12),
            Row(
              children: [
                Checkbox(
                    value: false,
                    onChanged: (v) {},
                    activeColor: AppColors.googleBlue),
                const Text("Opt Out", style: TextStyle(fontSize: 12)),
              ],
            ),
          ],
        ),
      ],
    );

    final phoneDetails = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _sectionHeader(3, "Phone Number", "Select the primary contact phone"),
        const SizedBox(height: 16),
        RadioGroup<int>(
          groupValue: _selectedPhoneType,
          onChanged: (int? v) {
            if (v != null) {
              setState(() => _selectedPhoneType = v);
              _notifyParent();
            }
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _phoneOption(0, "Home Phone"),
              _phoneOption(1, "Work Phone", hasExt: true),
              _phoneOption(2, "Cell Phone"),
              _phoneOption(3, "Other"),
            ],
          ),
        ),
        const SizedBox(height: 24),
        const Text("Best time to reach you",
            style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: AppColors.textSecondary)),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: "Anytime",
          decoration: const InputDecoration(
              border: OutlineInputBorder(),
              contentPadding: EdgeInsets.symmetric(horizontal: 12)),
          items: ["Anytime", "Morning", "Afternoon", "Evening"]
              .map((s) => DropdownMenuItem(value: s, child: Text(s)))
              .toList(),
          onChanged: (v) {},
        ),
      ],
    );

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: isMobile
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                personalDetails,
                const SizedBox(height: 32),
                const Divider(),
                const SizedBox(height: 32),
                phoneDetails,
              ],
            )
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
                  fontSize: 12, color: AppColors.textSecondary)),
        ),
      ],
    );
  }

  Widget _buildTextField(
    String label, {
    TextEditingController? controller,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    void Function(String)? onChanged,
  }) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      inputFormatters: inputFormatters,
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        floatingLabelBehavior: FloatingLabelBehavior.auto,
        labelStyle: const TextStyle(fontSize: 13),
      ),
      style: const TextStyle(fontSize: 14),
    );
  }

  Widget _phoneOption(int index, String label, {bool hasExt = false}) {
    bool isSelected = _selectedPhoneType == index;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          InkWell(
            borderRadius: BorderRadius.circular(4),
            child: Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
              child: Row(
                children: [
                  Radio<int>(
                    value: index,
                    activeColor: AppColors.googleBlue,
                  ),
                  Text(label,
                      style: const TextStyle(
                          fontSize: 14, color: AppColors.textPrimary)),
                ],
              ),
            ),
          ),
          if (isSelected)
            Padding(
              padding: const EdgeInsets.only(left: 40, top: 4),
              child: Row(
                children: [
                  Expanded(
                      child: _buildTextField(
                    "Number",
                    controller: _phoneControllers[index],
                    keyboardType: TextInputType.phone,
                    inputFormatters: [PhoneInputFormatter()],
                    onChanged: (_) => _notifyParent(),
                  )),
                  if (hasExt) ...[
                    const SizedBox(width: 8),
                    const Text("EXT",
                        style: TextStyle(
                            fontSize: 10, fontWeight: FontWeight.bold)),
                    const SizedBox(width: 8),
                    SizedBox(
                        width: 60,
                        child: _buildTextField(
                          "",
                          controller: _extControllers[index],
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly
                          ],
                        )),
                  ],
                ],
              ),
            ),
        ],
      ),
    );
  }
}
