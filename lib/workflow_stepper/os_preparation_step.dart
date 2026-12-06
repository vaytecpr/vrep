import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:repsystem/mysql_direct_service.dart';

class WorkflowOSPreparationStep extends StatefulWidget {
  final Function(Map<String, dynamic>) onNext;
  final VoidCallback onBack;
  final Map<String, dynamic> initialData;
  final String serviceName;

  const WorkflowOSPreparationStep({
    super.key,
    required this.onNext,
    required this.onBack,
    required this.initialData,
    required this.serviceName,
  });

  @override
  State<WorkflowOSPreparationStep> createState() =>
      _WorkflowOSPreparationStepState();
}

class _WorkflowOSPreparationStepState extends State<WorkflowOSPreparationStep> {
  late String _selectedOS;
  late TextEditingController _serialController;
  late TextEditingController _notesController;

  bool _deleteTemp = false;
  bool _deleteOld = false;
  bool _installSP = false;
  bool _upgradePro = false;

  List<String> _osOptions = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadOSOptions();
  }

  Future<void> _loadOSOptions() async {
    try {
      final res = await MySQLDirectService().query(
          "SELECT setting_value FROM app_settings WHERE setting_key = 'os_install_options' LIMIT 1");
      if (mounted) {
        List<String> options;
        if (res.isNotEmpty && res.first['setting_value'] != null) {
          options = List<String>.from(jsonDecode(res.first['setting_value']));
        } else {
          options = [
            "Windows 10 Pro",
            "Windows 10 Home",
            "Windows 11 Pro",
            "Windows 11 Home",
            "macOS Sonoma",
            "macOS Ventura",
            "Linux Ubuntu",
            "Other"
          ];
        }

        final data = widget.initialData['details_${widget.serviceName}'] ?? {};
        final savedOS = data['os_version']?.toString() ?? '';
        if (savedOS.isNotEmpty && !options.contains(savedOS)) {
          options.insert(0, savedOS);
        }

        setState(() {
          _osOptions = options;
          _selectedOS = savedOS.isNotEmpty ? savedOS : options.first;
          _serialController =
              TextEditingController(text: data['serial_number'] ?? '');
          _notesController =
              TextEditingController(text: data['raw_notes'] ?? '');
          _deleteTemp = data['delete_temp'] ?? false;
          _deleteOld = data['delete_old'] ?? false;
          _installSP = data['install_sp'] ?? false;
          _upgradePro = data['upgrade_pro'] ?? false;
          _isLoading = false;
        });

        _serialController.addListener(_syncData);
        _notesController.addListener(_syncData);
      }
    } catch (e) {
      debugPrint("Error loading OS options: $e");
      if (mounted) _initFallback();
    }
  }

  void _initFallback() {
    final data = widget.initialData['details_${widget.serviceName}'] ?? {};
    _osOptions = [
      "Windows 10 Pro",
      "Windows 10 Home",
      "Windows 11 Pro",
      "Windows 11 Home",
      "macOS Sonoma",
      "macOS Ventura",
      "Linux Ubuntu",
      "Other"
    ];
    _selectedOS = data['os_version'] ?? _osOptions.first;
    _serialController =
        TextEditingController(text: data['serial_number'] ?? '');
    _notesController = TextEditingController(text: data['raw_notes'] ?? '');
    _deleteTemp = data['delete_temp'] ?? false;
    _deleteOld = data['delete_old'] ?? false;
    _installSP = data['install_sp'] ?? false;
    _upgradePro = data['upgrade_pro'] ?? false;
    _isLoading = false;

    _serialController.addListener(_syncData);
    _notesController.addListener(_syncData);
  }

  @override
  void dispose() {
    _serialController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _syncData() {
    String summary = "S.O.: $_selectedOS";
    if (_serialController.text.isNotEmpty) {
      summary += "\nSN: ${_serialController.text}";
    }

    List<String> tasks = [];
    if (_deleteTemp) tasks.add("delete temporary files");
    if (_deleteOld) tasks.add("delete windows old files");
    if (_installSP) tasks.add("installation services packs");
    if (_upgradePro) tasks.add("upgrade to pro");

    if (tasks.isNotEmpty) summary += "\nTasks: ${tasks.join(', ')}";
    if (_notesController.text.isNotEmpty) {
      summary += "\nNotes: ${_notesController.text}";
    }

    widget.initialData['details_${widget.serviceName}'] = {
      'os_version': _selectedOS,
      'serial_number': _serialController.text.trim(),
      'delete_temp': _deleteTemp,
      'delete_old': _deleteOld,
      'install_sp': _installSP,
      'upgrade_pro': _upgradePro,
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
                  initialValue: _osOptions.contains(_selectedOS)
                      ? _selectedOS
                      : _osOptions.first,
                  decoration: const InputDecoration(
                      labelText: "Sistemas Operativos",
                      border: OutlineInputBorder()),
                  items: _osOptions
                      .map((os) => DropdownMenuItem(value: os, child: Text(os)))
                      .toList(),
                  onChanged: (val) {
                    setState(() => _selectedOS = val!);
                    _syncData();
                  },
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                flex: 3,
                child: TextField(
                  controller: _serialController,
                  decoration: const InputDecoration(
                      labelText: "Número de Serie",
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.pin)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Wrap(
            spacing: 20,
            children: [
              _buildCheck(
                  "delete temporary files",
                  _deleteTemp,
                  (v) => setState(() {
                        _deleteTemp = v!;
                        _syncData();
                      })),
              _buildCheck(
                  "delete windows old files",
                  _deleteOld,
                  (v) => setState(() {
                        _deleteOld = v!;
                        _syncData();
                      })),
              _buildCheck(
                  "installation services packs",
                  _installSP,
                  (v) => setState(() {
                        _installSP = v!;
                        _syncData();
                      })),
              _buildCheck(
                  "upgrade to pro",
                  _upgradePro,
                  (v) => setState(() {
                        _upgradePro = v!;
                        _syncData();
                      })),
            ],
          ),
          const SizedBox(height: 24),
          TextField(
            controller: _notesController,
            maxLines: 3,
            decoration: const InputDecoration(
                labelText: "Notas Adicionales", border: OutlineInputBorder()),
          ),
        ],
      ),
    );
  }

  Widget _buildCheck(String title, bool val, ValueChanged<bool?> onChanged) {
    return SizedBox(
      width: 200,
      child: CheckboxListTile(
        title: Text(title, style: const TextStyle(fontSize: 12)),
        value: val,
        onChanged: onChanged,
        controlAffinity: ListTileControlAffinity.leading,
        contentPadding: EdgeInsets.zero,
        dense: true,
      ),
    );
  }
}
