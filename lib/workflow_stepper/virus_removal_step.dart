import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';
import 'package:repsystem/mysql_direct_service.dart';

class WorkflowVirusRemovalStep extends StatefulWidget {
  final Function(Map<String, dynamic>) onNext;
  final VoidCallback onBack;
  final Map<String, dynamic> initialData;
  final String serviceName;

  const WorkflowVirusRemovalStep({
    super.key,
    required this.onNext,
    required this.onBack,
    required this.initialData,
    required this.serviceName,
  });

  @override
  State<WorkflowVirusRemovalStep> createState() =>
      _WorkflowVirusRemovalStepState();
}

class _WorkflowVirusRemovalStepState extends State<WorkflowVirusRemovalStep> {
  late String _selectedSoftware;
  late TextEditingController _threatsController;
  late TextEditingController _notesController;
  String? _scanTimestamp;

  List<String> _softwareOptions = [];
  bool _isLoading = true;

  bool _scanComplete = false;
  bool _threatsRemoved = false;
  bool _systemOptimized = false;
  bool _protectionVerified = false;

  @override
  void initState() {
    super.initState();
    _loadSoftwareOptions();
  }

  Future<void> _loadSoftwareOptions() async {
    try {
      final res = await MySQLDirectService().query(
          "SELECT setting_value FROM app_settings WHERE setting_key = 'virus_removal_options' LIMIT 1");
      if (mounted) {
        List<String> options;
        if (res.isNotEmpty && res.first['setting_value'] != null) {
          options = List<String>.from(jsonDecode(res.first['setting_value']));
        } else {
          options = [
            "Antivirus Full Scan",
            "Malware Removal",
            "Spyware Removal",
            "Rootkit Detection",
            "Browser Hijacker Fix",
            "Ransomware Decryption",
            "Trojan Removal",
            "Adware Cleanup",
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
          _threatsController =
              TextEditingController(text: data['threats_count'] ?? '');
          _notesController =
              TextEditingController(text: data['raw_notes'] ?? '');
          _scanTimestamp = data['scan_timestamp'];
          _scanComplete = data['scan_complete'] ?? false;
          _threatsRemoved = data['threats_removed'] ?? false;
          _systemOptimized = data['system_optimized'] ?? false;
          _protectionVerified = data['protection_verified'] ?? false;
          _isLoading = false;
        });

        _threatsController.addListener(_syncData);
        _notesController.addListener(_syncData);
      }
    } catch (e) {
      debugPrint("Error loading virus removal options: $e");
      if (mounted) _initFallback();
    }
  }

  void _initFallback() {
    final data = widget.initialData['details_${widget.serviceName}'] ?? {};
    _softwareOptions = [
      "Antivirus Full Scan",
      "Malware Removal",
      "Spyware Removal",
      "Rootkit Detection",
      "Browser Hijacker Fix",
      "Ransomware Decryption",
      "Trojan Removal",
      "Adware Cleanup",
      "Other"
    ];
    _selectedSoftware = data['software'] ?? _softwareOptions.first;
    _threatsController =
        TextEditingController(text: data['threats_count'] ?? '');
    _notesController = TextEditingController(text: data['raw_notes'] ?? '');
    _scanTimestamp = data['scan_timestamp'];
    _scanComplete = data['scan_complete'] ?? false;
    _threatsRemoved = data['threats_removed'] ?? false;
    _systemOptimized = data['system_optimized'] ?? false;
    _protectionVerified = data['protection_verified'] ?? false;
    _isLoading = false;

    _threatsController.addListener(_syncData);
    _notesController.addListener(_syncData);
  }

  @override
  void dispose() {
    _threatsController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  void _syncData() {
    String summary =
        _scanTimestamp != null ? "Finalizado: $_scanTimestamp\n" : "";
    summary += "Software: $_selectedSoftware";
    if (_threatsController.text.isNotEmpty) {
      summary += "\nAmenazas: ${_threatsController.text}";
    }

    List<String> tasks = [];
    if (_scanComplete) tasks.add("Escaneo Completo");
    if (_threatsRemoved) tasks.add("Amenazas Eliminadas");
    if (_systemOptimized) tasks.add("Sistema Optimizado");
    if (_protectionVerified) tasks.add("Protección Verificada");

    if (tasks.isNotEmpty) summary += "\nTareas: ${tasks.join(', ')}";
    if (_notesController.text.isNotEmpty) {
      summary += "\nNotas: ${_notesController.text}";
    }

    widget.initialData['details_${widget.serviceName}'] = {
      'software': _selectedSoftware,
      'threats_count': _threatsController.text.trim(),
      'scan_complete': _scanComplete,
      'scan_timestamp': _scanTimestamp,
      'threats_removed': _threatsRemoved,
      'system_optimized': _systemOptimized,
      'protection_verified': _protectionVerified,
      'notes': summary,
      'raw_notes': _notesController.text.trim(),
    };
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());

    final colorScheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          DropdownButtonFormField<String>(
            initialValue: _softwareOptions.contains(_selectedSoftware)
                ? _selectedSoftware
                : _softwareOptions.first,
            decoration: InputDecoration(
              labelText: "Software / Herramientas utilizadas",
              border: const OutlineInputBorder(),
              prefixIcon: const Icon(Icons.security),
              labelStyle: TextStyle(color: colorScheme.onSurface),
            ),
            style: TextStyle(color: colorScheme.onSurface),
            dropdownColor: colorScheme.surface,
            items: _softwareOptions.map((String value) {
              return DropdownMenuItem<String>(
                value: value,
                child:
                    Text(value, style: TextStyle(color: colorScheme.onSurface)),
              );
            }).toList(),
            onChanged: (newValue) {
              setState(() {
                _selectedSoftware = newValue!;
                _syncData();
              });
            },
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _threatsController,
            decoration: InputDecoration(
              labelText: "Amenazas Detectadas",
              border: const OutlineInputBorder(),
              prefixIcon: const Icon(Icons.bug_report_outlined),
              labelStyle: TextStyle(color: colorScheme.onSurface),
            ),
            style: TextStyle(color: colorScheme.onSurface),
          ),
          const SizedBox(height: 24),
          Wrap(
            spacing: 20,
            children: [
              _buildCheck(
                  "Escaneo Completo",
                  _scanComplete,
                  (v) => setState(() {
                        _scanComplete = v!;
                        if (_scanComplete) {
                          _scanTimestamp ??= DateFormat('dd/MM/yyyy HH:mm')
                              .format(DateTime.now());
                        } else {
                          _scanTimestamp = null;
                        }
                        _syncData();
                      })),
              _buildCheck(
                  "Amenazas Eliminadas",
                  _threatsRemoved,
                  (v) => setState(() {
                        _threatsRemoved = v!;
                        _syncData();
                      })),
              _buildCheck(
                  "Sistema Optimizado",
                  _systemOptimized,
                  (v) => setState(() {
                        _systemOptimized = v!;
                        _syncData();
                      })),
              _buildCheck(
                  "Protección Verificada",
                  _protectionVerified,
                  (v) => setState(() {
                        _protectionVerified = v!;
                        _syncData();
                      })),
            ],
          ),
          const SizedBox(height: 24),
          TextField(
            controller: _notesController,
            maxLines: 3,
            decoration: InputDecoration(
              labelText: "Notas Adicionales",
              border: const OutlineInputBorder(),
              labelStyle: TextStyle(color: colorScheme.onSurface),
            ),
            style: TextStyle(color: colorScheme.onSurface),
          ),
        ],
      ),
    );
  }

  Widget _buildCheck(String title, bool val, ValueChanged<bool?> onChanged) {
    final colorScheme = Theme.of(context).colorScheme;
    return SizedBox(
      width: 200,
      child: CheckboxListTile(
        title: Text(title,
            style: TextStyle(fontSize: 12, color: colorScheme.onSurface)),
        value: val,
        onChanged: onChanged,
        activeColor: colorScheme.primary,
        controlAffinity: ListTileControlAffinity.leading,
        contentPadding: EdgeInsets.zero,
        dense: true,
      ),
    );
  }
}
