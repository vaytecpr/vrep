import 'package:material_ui/material_ui.dart';
import 'package:repsystem/theme.dart';

class DeviceDetailsForm extends StatefulWidget {
  final Function(Map<String, dynamic>)? onNext;
  final VoidCallback? onBack;
  final List<Map<String, dynamic>>? initialDevices;

  const DeviceDetailsForm({
    super.key,
    this.onNext,
    this.onBack,
    this.initialDevices,
  });

  @override
  State<DeviceDetailsForm> createState() => _DeviceDetailsFormState();
}

class _DeviceDetailsFormState extends State<DeviceDetailsForm> {
  final _brandController = TextEditingController();
  final _modelController = TextEditingController();
  final _serialController = TextEditingController();
  final _passwordController = TextEditingController();
  final _problemController = TextEditingController();
  final _otherDeviceTypeController = TextEditingController();
  final _otherBrandController = TextEditingController();

  String _deviceType = "Laptop";
  String? _selectedBrand;
  Map<String, dynamic>? _selectedExistingDevice;

  void _populateFromDevice(Map<String, dynamic> device) {
    setState(() {
      final type = device['deviceType'] ?? 'Laptop';
      final brand = device['brand'] ?? 'Other';

      // Determinar si el tipo es uno de los predefinidos o "Other"
      if (["Laptop", "Desktop", "Tablet", "Phone", "Console"].contains(type)) {
        _deviceType = type;
      } else {
        _deviceType = "Other";
        _otherDeviceTypeController.text = type;
      }

      // Determinar si la marca es una de las predefinidas para ese tipo
      final availableBrands = _brandsByDevice[_deviceType] ?? ["Other"];
      if (availableBrands.contains(brand)) {
        _selectedBrand = brand;
      } else {
        _selectedBrand = "Other";
        _otherBrandController.text = brand;
      }

      _modelController.text = device['model'] ?? '';
      _serialController.text = device['serialNumber'] ?? '';
      _passwordController.text = device['password'] ?? '';
      _hasPassword = _passwordController.text.isNotEmpty;
    });
  }

  // Mapa de marcas por tipo de dispositivo
  final Map<String, List<String>> _brandsByDevice = {
    "Laptop": ["Apple", "Dell", "HP", "Lenovo", "Asus", "Acer", "MSI", "Other"],
    "Desktop": ["Custom PC", "Dell", "HP", "Lenovo", "Apple", "Acer", "Other"],
    "Tablet": [
      "Apple",
      "Samsung",
      "Amazon Fire",
      "Lenovo",
      "Microsoft",
      "Other"
    ],
    "Phone": [
      "Apple",
      "Samsung",
      "Google Pixel",
      "Motorola",
      "Xiaomi",
      "Other"
    ],
    "Console": ["Sony", "Microsoft", "Nintendo", "Other"],
    "Other": ["Other"]
  };

  bool _hasPassword = false;

  @override
  void dispose() {
    _brandController.dispose();
    _modelController.dispose();
    _serialController.dispose();
    _passwordController.dispose();
    _problemController.dispose();
    _otherDeviceTypeController.dispose();
    _otherBrandController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      alignment: Alignment.topCenter,
      child: Container(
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
                  Text(
                    'DEVICE INFORMATION & ISSUE',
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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (widget.initialDevices != null &&
                        widget.initialDevices!.isNotEmpty) ...[
                      _sectionHeader(0, "Existing Devices",
                          "Select a previously registered device"),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<Map<String, dynamic>>(
                        initialValue: _selectedExistingDevice,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: "Select from client's inventory",
                          border: OutlineInputBorder(),
                          prefixIcon: Icon(Icons.inventory_2_outlined),
                        ),
                        items: widget.initialDevices!.map((device) {
                          return DropdownMenuItem<Map<String, dynamic>>(
                            value: device,
                            child: Text(
                                "${device['deviceType']} - ${device['brand']} ${device['model']} (${device['serialNumber']})"),
                          );
                        }).toList(),
                        onChanged: (Map<String, dynamic>? device) {
                          if (device != null) {
                            setState(() => _selectedExistingDevice = device);
                            _populateFromDevice(device);
                          }
                        },
                      ),
                      const SizedBox(height: 32),
                    ],
                    _sectionHeader(1, "Hardware Information",
                        "Details about the equipment being serviced"),
                    const SizedBox(height: 16),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Column(
                            children: [
                              DropdownButtonFormField<String>(
                                initialValue: _deviceType,
                                decoration: const InputDecoration(
                                    labelText: "Category",
                                    border: OutlineInputBorder(),
                                    contentPadding: EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 12),
                                    floatingLabelBehavior:
                                        FloatingLabelBehavior.auto),
                                items: [
                                  "Laptop",
                                  "Desktop",
                                  "Tablet",
                                  "Phone",
                                  "Console",
                                  "Other"
                                ]
                                    .map((s) => DropdownMenuItem(
                                        value: s, child: Text(s)))
                                    .toList(),
                                onChanged: (String? v) {
                                  if (v != null) {
                                    setState(() {
                                      _deviceType = v;
                                      _selectedBrand =
                                          null; // Reinicia la marca al cambiar el tipo
                                      _otherBrandController.clear();
                                    });
                                  }
                                },
                              ),
                              if (_deviceType == "Other") ...[
                                const SizedBox(height: 16),
                                _buildTextField("Specify Device Type",
                                    controller: _otherDeviceTypeController),
                              ],
                            ],
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            children: [
                              DropdownButtonFormField<String>(
                                initialValue: _selectedBrand,
                                decoration: const InputDecoration(
                                    labelText: "Brand",
                                    border: OutlineInputBorder(),
                                    contentPadding: EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 12),
                                    floatingLabelBehavior:
                                        FloatingLabelBehavior.auto),
                                items:
                                    (_brandsByDevice[_deviceType] ?? ["Other"])
                                        .map((s) => DropdownMenuItem(
                                            value: s, child: Text(s)))
                                        .toList(),
                                onChanged: (String? v) {
                                  setState(() => _selectedBrand = v);
                                },
                              ),
                              if (_selectedBrand == "Other") ...[
                                const SizedBox(height: 16),
                                _buildTextField("Specify Brand",
                                    controller: _otherBrandController),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                            child: _buildTextField("Model",
                                controller: _modelController)),
                        const SizedBox(width: 16),
                        Expanded(
                            child: _buildTextField("Serial Number / IMEI",
                                controller: _serialController)),
                      ],
                    ),
                    const SizedBox(height: 32),
                    _sectionHeader(2, "Security Information",
                        "Device access for technicians"),
                    const SizedBox(height: 16),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _checkboxItem("Device has Password", _hasPassword,
                                  (v) => setState(() => _hasPassword = v!)),
                              if (_hasPassword) ...[
                                const SizedBox(height: 12),
                                _buildTextField("Password / Pattern",
                                    controller: _passwordController),
                              ],
                            ],
                          ),
                        ),
                        const Spacer(),
                      ],
                    ),
                    const SizedBox(height: 32),
                    _sectionHeader(3, "Fault Description",
                        "What is the problem reported by the client?"),
                    const SizedBox(height: 16),
                    _buildTextField(
                      "Problem Symptoms",
                      controller: _problemController,
                      maxLines: 4,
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
                    onPressed: widget.onBack,
                    child: const Text("BACK",
                        style: TextStyle(
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.bold)),
                  ),
                  FilledButton(
                    onPressed: () {
                      if (widget.onNext != null) {
                        widget.onNext!({
                          'deviceType': _deviceType == "Other"
                              ? _otherDeviceTypeController.text
                              : _deviceType,
                          'brand': _selectedBrand == "Other"
                              ? _otherBrandController.text
                              : (_selectedBrand ?? 'N/A'),
                          'model': _modelController.text,
                          'serial': _serialController.text,
                          'password':
                              _hasPassword ? _passwordController.text : '',
                          'problem': _problemController.text,
                        });
                      }
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFFEF6C00),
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
        labelStyle: const TextStyle(fontSize: 13),
      ),
      style: const TextStyle(fontSize: 14),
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
