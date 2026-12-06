import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:repsystem/mysql_direct_service.dart';

class WorkflowAssemblyStep extends StatefulWidget {
  final Function(Map<String, dynamic>) onNext;
  final VoidCallback onBack;
  final Map<String, dynamic> initialData;
  final String serviceName;

  const WorkflowAssemblyStep({
    super.key,
    required this.onNext,
    required this.onBack,
    required this.initialData,
    required this.serviceName,
  });

  @override
  State<WorkflowAssemblyStep> createState() => _WorkflowAssemblyStepState();
}

class _WorkflowAssemblyStepState extends State<WorkflowAssemblyStep> {
  final Map<String, Map<String, dynamic>> _partDetails = {};
  final TextEditingController _notesController = TextEditingController();
  List<String> _partOptions = [];
  List<String> _brandOptions = [];
  bool _isLoadingOptions = true;

  @override
  void initState() {
    super.initState();
    _initData();
  }

  void _initData() {
    final data = widget.initialData['details_${widget.serviceName}'] ?? {};
    _notesController.text = data['raw_notes']?.toString() ?? '';

    // Cargar datos existentes si los hay
    if (data['part_details'] != null && data['part_details'] is Map) {
      final Map<String, dynamic> saved =
          Map<String, dynamic>.from(data['part_details']);
      saved.forEach((key, value) {
        if (value is Map) {
          _partDetails[key] = Map<String, dynamic>.from(value);
        }
      });
    }

    // Cargar opciones desde la base de datos
    Future.wait([_loadPartOptions(), _loadBrandOptions()]).then((_) {
      if (mounted) {
        setState(() {
          for (var opt in _partOptions) {
            _partDetails.putIfAbsent(
                opt,
                () => {
                      'installed': false,
                      'brand':
                          _brandOptions.isNotEmpty ? _brandOptions.first : '',
                      'serial': '',
                      'description': '',
                    });
          }
          _isLoadingOptions = false;
        });
      }
    });
  }

  Future<void> _loadPartOptions() async {
    try {
      final res = await MySQLDirectService().query(
          "SELECT setting_value FROM app_settings WHERE setting_key = 'assembly_parts' LIMIT 1");
      if (res.isNotEmpty && res.first['setting_value'] != null) {
        final List<dynamic> decoded = jsonDecode(res.first['setting_value']);
        _partOptions = List<String>.from(decoded);
      } else {
        _partOptions = [
          "Gabinete / Case",
          "Fuente de Poder (PSU)",
          "Placa Base (Mobo)",
          "Procesador (CPU)",
          "Memoria RAM",
          "Almacenamiento (SSD/HDD)",
          "Tarjeta de Video (GPU)",
          "Sistema de Enfriamiento",
          "Ventiladores Adicionales",
          "Sistema Operativo",
          "Organización de Cables"
        ];
      }
    } catch (e) {
      debugPrint("Error loading assembly parts: $e");
    }
  }

  Future<void> _loadBrandOptions() async {
    try {
      final res = await MySQLDirectService().query(
          "SELECT setting_value FROM app_settings WHERE setting_key = 'assembly_brands' LIMIT 1");
      if (res.isNotEmpty && res.first['setting_value'] != null) {
        final List<dynamic> decoded = jsonDecode(res.first['setting_value']);
        _brandOptions = List<String>.from(decoded);
      } else {
        _brandOptions = [
          "Corsair",
          "EVGA",
          "Seasonic",
          "Cooler Master",
          "ASUS",
          "MSI",
          "Gigabyte",
          "ASRock",
          "Intel",
          "AMD",
          "NVIDIA",
          "Samsung",
          "Western Digital",
          "Seagate",
          "Kingston",
          "Crucial",
          "NZXT",
          "Fractal Design",
          "Lian Li",
          "Other"
        ];
      }
    } catch (e) {
      debugPrint("Error loading assembly brands: $e");
    }
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  void _syncData() {
    // Generar el resumen textual para el reporte
    String summary = "Assembly Details:";
    bool anyInstalled = false;

    _partDetails.forEach((part, details) {
      if (details['installed'] == true) {
        anyInstalled = true;
        summary +=
            "\n● $part: ${details['brand'] ?? ''} ${details['serial'] ?? ''}";
        if (details['description']?.toString().isNotEmpty ?? false) {
          summary += " (${details['description']})";
        }
      }
    });

    if (!anyInstalled) summary = "No components marked as installed.";

    if (_notesController.text.isNotEmpty) {
      summary += "\n\nGeneral Notes:\n${_notesController.text}";
    }

    widget.initialData['details_${widget.serviceName}'] = {
      'part_details': _partDetails,
      'notes': summary,
      'raw_notes': _notesController.text.trim(),
    };
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingOptions) {
      return const Center(child: CircularProgressIndicator());
    }

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("PC Assembly Setup",
              style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.primary,
                  fontSize: 18)),
          const SizedBox(height: 8),
          const Text("Expand each component to fill in technical details.",
              style: TextStyle(color: Colors.grey, fontSize: 13)),
          const SizedBox(height: 24),
          Expanded(
            child: ListView.builder(
              itemCount: _partOptions.length,
              itemBuilder: (context, index) {
                final part = _partOptions[index];
                final details = _partDetails[part];
                if (details == null) return const SizedBox.shrink();

                return _buildPartTile(part, details, colorScheme, theme);
              },
            ),
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _notesController,
            maxLines: 3,
            onChanged: (_) => _syncData(),
            decoration: const InputDecoration(
              labelText: "Additional Assembly Notes",
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.all(Radius.circular(12))),
              hintText: "BIOS version, specific configurations...",
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPartTile(String part, Map<String, dynamic> details,
      ColorScheme colorScheme, ThemeData theme) {
    bool isInstalled = details['installed'] == true;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Card(
        elevation: isInstalled ? 4 : 1,
        child: ExpansionTile(
          key: ValueKey("assembly_tile_$part"),
          shape: const RoundedRectangleBorder(side: BorderSide.none),
          collapsedShape: const RoundedRectangleBorder(side: BorderSide.none),
          leading: Checkbox(
            value: isInstalled,
            activeColor: colorScheme.primary,
            onChanged: (val) {
              setState(() {
                details['installed'] = val ?? false;
                _syncData();
              });
            },
          ),
          title: Text(part,
              style: TextStyle(
                fontWeight: isInstalled ? FontWeight.bold : FontWeight.normal,
                color:
                    isInstalled ? colorScheme.primary : colorScheme.onSurface,
              )),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                children: [
                  const Divider(),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(child: _buildBrandDropdown(part, details)),
                      const SizedBox(width: 12),
                      Expanded(child: _buildField("Serial", details, 'serial')),
                    ],
                  ),
                  const SizedBox(height: 12),
                  _buildField("Specs / Description", details, 'description'),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBrandDropdown(String part, Map<String, dynamic> details) {
    final colorScheme = Theme.of(context).colorScheme;
    String currentBrand = details['brand']?.toString() ??
        (_brandOptions.isNotEmpty ? _brandOptions.first : '');
    return DropdownButtonFormField<String>(
      initialValue: _brandOptions.contains(currentBrand)
          ? currentBrand
          : (_brandOptions.isNotEmpty ? _brandOptions.first : null),
      decoration: InputDecoration(
        labelText: "Brand",
        isDense: true,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        border: const OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(12))),
        labelStyle: TextStyle(fontSize: 12, color: colorScheme.onSurface),
      ),
      style: TextStyle(fontSize: 13, color: colorScheme.onSurface),
      dropdownColor: colorScheme.surface,
      items: _brandOptions.map((String value) {
        return DropdownMenuItem<String>(
          value: value,
          child: Text(value,
              style: TextStyle(fontSize: 13, color: colorScheme.onSurface)),
        );
      }).toList(),
      onChanged: (val) {
        setState(() {
          details['brand'] = val ?? '';
          if (val != null && val.isNotEmpty && details['installed'] != true) {
            details['installed'] = true;
          }
          _syncData();
        });
      },
    );
  }

  Widget _buildField(String label, Map<String, dynamic> details, String key) {
    final colorScheme = Theme.of(context).colorScheme;
    return TextFormField(
      initialValue: details[key]?.toString() ?? '',
      decoration: InputDecoration(
        labelText: label,
        isDense: true,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        border: const OutlineInputBorder(
            borderRadius: BorderRadius.all(Radius.circular(12))),
        labelStyle: TextStyle(fontSize: 12, color: colorScheme.onSurface),
      ),
      style: TextStyle(fontSize: 13, color: colorScheme.onSurface),
      onChanged: (val) {
        details[key] = val;
        if (val.isNotEmpty && key == 'serial') {
          if (details['installed'] != true) {
            setState(() => details['installed'] = true);
          }
        }
        _syncData();
      },
    );
  }
}
