import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:repsystem/mysql_direct_service.dart';

class WorkflowSoftwareInstallationStep extends StatefulWidget {
  final Function(Map<String, dynamic>) onNext;
  final VoidCallback onBack;
  final Map<String, dynamic> initialData;
  final String serviceName;

  const WorkflowSoftwareInstallationStep({
    super.key,
    required this.onNext,
    required this.onBack,
    required this.initialData,
    required this.serviceName,
  });

  @override
  State<WorkflowSoftwareInstallationStep> createState() =>
      _WorkflowSoftwareInstallationStepState();
}

class _WorkflowSoftwareInstallationStepState
    extends State<WorkflowSoftwareInstallationStep> {
  late String _selectedSoftware;
  late TextEditingController _versionController;
  late TextEditingController _licenseController;
  late TextEditingController _notesController;
  late TextEditingController _otherSoftwareController;

  List<String> _softwareOptions = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSoftwareOptions();
  }

  Future<void> _loadSoftwareOptions() async {
    try {
      final res = await MySQLDirectService().query(
          "SELECT setting_value FROM app_settings WHERE setting_key = 'software_installation_options' LIMIT 1");
      if (mounted) {
        List<String> options;
        if (res.isNotEmpty && res.first['setting_value'] != null) {
          options = List<String>.from(jsonDecode(res.first['setting_value']));
        } else {
          options = [
            "Microsoft Office 2021",
            "Microsoft Office 365",
            "Google Chrome",
            "Adobe Acrobat Reader",
            "VLC Media Player",
            "WinRAR / 7-Zip",
            "Antivirus Basic",
            "Drivers Update",
            "Other"
          ];
        }

        final data = widget.initialData['details_${widget.serviceName}'] ?? {};
        final savedSoftware = data['software']?.toString() ?? '';
        if (savedSoftware.isNotEmpty && !options.contains(savedSoftware)) {
          options.insert(0, savedSoftware);
        }

        setState(() {
          _softwareOptions = options;
          _selectedSoftware =
              savedSoftware.isNotEmpty ? savedSoftware : options.first;
          _versionController =
              TextEditingController(text: data['version'] ?? '');
          _licenseController =
              TextEditingController(text: data['license_key'] ?? '');
          _notesController =
              TextEditingController(text: data['raw_notes'] ?? '');
          _otherSoftwareController =
              TextEditingController(text: data['other_software'] ?? '');
          _isLoading = false;
        });

        _versionController.addListener(_syncData);
        _licenseController.addListener(_syncData);
        _notesController.addListener(_syncData);
        _otherSoftwareController.addListener(_syncData);
      }
    } catch (e) {
      debugPrint("Error loading software options: $e");
      if (mounted) _initFallback();
    }
  }

  void _initFallback() {
    final data = widget.initialData['details_${widget.serviceName}'] ?? {};
    _softwareOptions = [
      "Microsoft Office 2021",
      "Microsoft Office 365",
      "Google Chrome",
      "Adobe Acrobat Reader",
      "VLC Media Player",
      "WinRAR / 7-Zip",
      "Antivirus Basic",
      "Drivers Update",
      "Other"
    ];
    _selectedSoftware = data['software'] ?? _softwareOptions.first;
    _versionController = TextEditingController(text: data['version'] ?? '');
    _licenseController = TextEditingController(text: data['license_key'] ?? '');
    _notesController = TextEditingController(text: data['raw_notes'] ?? '');
    _otherSoftwareController =
        TextEditingController(text: data['other_software'] ?? '');
    _isLoading = false;

    _versionController.addListener(_syncData);
    _licenseController.addListener(_syncData);
    _notesController.addListener(_syncData);
    _otherSoftwareController.addListener(_syncData);
  }

  @override
  void dispose() {
    _versionController.dispose();
    _licenseController.dispose();
    _notesController.dispose();
    _otherSoftwareController.dispose();
    super.dispose();
  }

  void _syncData() {
    String summary = "Software: $_selectedSoftware";
    if (_versionController.text.isNotEmpty) {
      summary += "\nVersión: ${_versionController.text}";
    }
    if (_licenseController.text.isNotEmpty) {
      summary += "\nLicencia: ${_licenseController.text}";
    }
    if (_otherSoftwareController.text.isNotEmpty) {
      summary += "\nOtro software: ${_otherSoftwareController.text}";
    }
    if (_notesController.text.isNotEmpty) {
      summary += "\nNotas: ${_notesController.text}";
    }

    widget.initialData['details_${widget.serviceName}'] = {
      'software': _selectedSoftware,
      'version': _versionController.text.trim(),
      'license_key': _licenseController.text.trim(),
      'other_software': _otherSoftwareController.text.trim(),
      'notes': summary,
      'raw_notes': _notesController.text.trim(),
    };
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());

    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                flex: 2,
                child: DropdownButtonFormField<String>(
                  initialValue: _softwareOptions.contains(_selectedSoftware)
                      ? _selectedSoftware
                      : _softwareOptions.first,
                  decoration: const InputDecoration(
                    labelText: "Software a Instalar",
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.apps),
                  ),
                  items: _softwareOptions.map((String value) {
                    return DropdownMenuItem<String>(
                      value: value,
                      child: Text(value),
                    );
                  }).toList(),
                  onChanged: (newValue) {
                    setState(() {
                      _selectedSoftware = newValue!;
                      _syncData();
                    });
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _versionController,
                  decoration: const InputDecoration(
                    labelText: "Versión",
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.label_outline),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: TextField(
                  controller: _licenseController,
                  decoration: const InputDecoration(
                    labelText: "Clave de Licencia (opcional)",
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.vpn_key_outlined),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          TextField(
            controller: _otherSoftwareController,
            decoration: const InputDecoration(
              labelText: "Otro Software Instalado (separado por comas)",
              border: OutlineInputBorder(),
              prefixIcon: Icon(Icons.add_circle_outline),
              hintText: "Ej: AutoCAD, Photoshop, Steam...",
            ),
          ),
          const SizedBox(height: 24),
          TextField(
            controller: _notesController,
            maxLines: 4,
            decoration: const InputDecoration(
              labelText: "Notas de Instalación",
              border: OutlineInputBorder(),
            ),
          ),
        ],
      ),
    );
  }
}
