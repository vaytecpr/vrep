import 'package:material_ui/material_ui.dart';
import 'package:repsystem/theme.dart';
import 'package:repsystem/modals/repair_workflow_stepper.dart';
import 'package:repsystem/mysql_direct_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CreateWorkflowModal extends StatefulWidget {
  final String orderId;
  final String deviceName;

  const CreateWorkflowModal({
    super.key,
    required this.orderId,
    required this.deviceName,
  });

  @override
  State<CreateWorkflowModal> createState() => _CreateWorkflowModalState();
}

class _CreateWorkflowModalState extends State<CreateWorkflowModal> {
  final Map<String, bool> _services = {
    'Data Backup': false,
    'Hardware Diagnostic': false,
    'Operative System': false,
    'Virus Services': false,
    'Software Installation': false,
    'Hardware Installation': false,
    'Microsoldering': false,
    'Tune-Up': false,
    'Post Op': false,
    'Other': false,
  };

  final TextEditingController _customServiceController =
      TextEditingController();
  bool _isSaving = false;
  bool _isLoadingData = true;
  bool _isInfoExpanded = true;
  Map<String, dynamic>? _orderFullData;
  Map<String, dynamic>? _clientData;

  @override
  void initState() {
    super.initState();
    _loadOrderAndClientInfo();
    _loadExpansionPreference();
  }

  Future<void> _loadExpansionPreference() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _isInfoExpanded = prefs.getBool('workflow_modal_info_expanded') ?? true;
      });
    }
  }

  Future<void> _loadOrderAndClientInfo() async {
    setState(() => _isLoadingData = true);
    try {
      // 1. Obtener datos de la orden para tener el contexto completo
      final orderResult = await MySQLDirectService().query(
          "SELECT * FROM orders WHERE orderId = :id", {'id': widget.orderId});

      if (orderResult.isNotEmpty) {
        _orderFullData = orderResult.first;

        // 2. Obtener datos del cliente asociado
        if (_orderFullData!['clientId'] != null) {
          final clientResult = await MySQLDirectService().query(
              "SELECT * FROM clients WHERE clientId = :id",
              {'id': _orderFullData!['clientId']});
          if (clientResult.isNotEmpty) {
            _clientData = clientResult.first;
          }
        }
      }
    } catch (e) {
      debugPrint("Error loading workflow info: $e");
    } finally {
      if (mounted) {
        setState(() => _isLoadingData = false);
      }
    }
  }

  void _toggleExpansion() async {
    setState(() {
      _isInfoExpanded = !_isInfoExpanded;
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('workflow_modal_info_expanded', _isInfoExpanded);
  }

  void _addCustomService() {
    if (_customServiceController.text.trim().isNotEmpty) {
      setState(() {
        _services[_customServiceController.text.trim()] = true;
        _customServiceController.clear();
      });
    }
  }

  Future<void> _saveAndProceed() async {
    setState(() => _isSaving = true);

    try {
      final selectedList =
          _services.entries.where((e) => e.value).map((e) => e.key).toList();

      final servicesString = selectedList.join(", ");

      // Grabamos la selección inicial en la base de datos (campo notes)
      await MySQLDirectService().execute(
          "UPDATE orders SET notes = :notes, status = 'in_progress', updatedAt = NOW() WHERE orderId = :id",
          {
            'notes': "Planned Services: $servicesString",
            'id': widget.orderId,
          });

      if (!mounted) return;

      // Cerramos este modal
      Navigator.pop(context); // Cierra el CreateWorkflowModal

      // Navegamos al stepper del Informe Técnico como una nueva página
      // Ahora se abrirá a pantalla completa porque isEmbedded es false por defecto
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => RepairWorkflowStepper(
            orderId: widget.orderId,
            deviceName: widget.deviceName,
            initialServices: Map.from(_services),
          ),
        ),
      );
    } catch (e) {
      debugPrint("Error saving workflow: $e");
      if (mounted) {
        setState(() => _isSaving = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error saving workflow: $e")),
        );
      }
    }
  }

  @override
  void dispose() {
    _customServiceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      clipBehavior: Clip.antiAlias,
      child: Container(
        width: 650,
        constraints:
            BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.9),
        color: Colors.white,
        child: _isLoadingData
            ? const SizedBox(
                height: 200, child: Center(child: CircularProgressIndicator()))
            : Column(
                mainAxisSize: MainAxisSize
                    .max, // Cambiado para resolver el AssertionError con el widget Flexible
                children: [
                  // Header Principal con Avatar e Info de Orden
                  _buildMainHeader(),

                  // Info Cards Colapsables
                  AnimatedSize(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeInOut,
                    child: _isInfoExpanded
                        ? Padding(
                            padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
                            child: _buildInfoCards(),
                          )
                        : const SizedBox.shrink(),
                  ),

                  const Divider(height: 1),

                  // Cuerpo del Modal
                  Flexible(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "Services for: ${widget.deviceName}",
                            style: const TextStyle(
                              color: AppColors.textPrimary,
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            "Select the services to include. This will be saved to the order.",
                            style: TextStyle(
                                color: AppColors.textSecondary, fontSize: 14),
                          ),
                          const SizedBox(height: 24),

                          // Grid de checkboxes (layout de 2 columnas consistente)
                          Wrap(
                            spacing: 16,
                            runSpacing: 12,
                            children: _services.keys
                                .map((service) => SizedBox(
                                      width: (650 - 48 - 16) / 2,
                                      child: _buildServiceCard(service),
                                    ))
                                .toList(),
                          ),

                          const SizedBox(height: 24),
                          const Divider(),
                          const SizedBox(height: 16),

                          Row(
                            children: [
                              Expanded(
                                child: TextField(
                                  controller: _customServiceController,
                                  decoration: const InputDecoration(
                                    hintText: "Add another service or part...",
                                    contentPadding: EdgeInsets.symmetric(
                                        horizontal: 16, vertical: 12),
                                  ),
                                  onSubmitted: (_) => _addCustomService(),
                                ),
                              ),
                              const SizedBox(width: 12),
                              IconButton.filled(
                                onPressed: _addCustomService,
                                icon: const Icon(Icons.add),
                                style: IconButton.styleFrom(
                                    backgroundColor: AppColors.googleBlue),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Footer
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 24, vertical: 16),
                    decoration: const BoxDecoration(
                      border:
                          Border(top: BorderSide(color: AppColors.borderGrey)),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text("CANCEL",
                              style: TextStyle(color: AppColors.textSecondary)),
                        ),
                        const SizedBox(width: 12),
                        _isSaving
                            ? const CircularProgressIndicator()
                            : FilledButton.icon(
                                onPressed: _saveAndProceed,
                                icon: const Icon(Icons.save_outlined),
                                label: const Text('SAVE & PROCEED TO WORKFLOW'),
                                style: FilledButton.styleFrom(
                                  backgroundColor: AppColors.googleBlue,
                                  shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(8)),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 24, vertical: 18),
                                ),
                              ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildMainHeader() {
    final String customerName = _clientData != null
        ? "${_clientData!['firstName']} ${_clientData!['lastName']}"
        : (_orderFullData?['customerName'] ?? "Unknown Client");

    return Container(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                  color: AppColors.borderGrey.withValues(alpha: 0.5)),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 35,
                  backgroundColor: AppColors.googleBlue.withValues(alpha: 0.1),
                  child: Text(
                    customerName.isNotEmpty
                        ? customerName[0].toUpperCase()
                        : "?",
                    style: const TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                        color: AppColors.googleBlue),
                  ),
                ),
                const SizedBox(width: 24),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(customerName,
                          style: const TextStyle(
                              fontSize: 22, fontWeight: FontWeight.bold)),
                      const SizedBox(height: 6),
                      Text(
                          "Orden: ${_orderFullData?['orderNumber'] ?? widget.orderId} • ID: ${_clientData?['clientId'] ?? 'N/A'}",
                          style: const TextStyle(
                              color: AppColors.textSecondary, fontSize: 14)),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(_isInfoExpanded
                      ? Icons.keyboard_arrow_up
                      : Icons.keyboard_arrow_down),
                  onPressed: _toggleExpansion,
                  color: AppColors.googleBlue,
                  tooltip: _isInfoExpanded
                      ? "Ocultar información"
                      : "Mostrar información",
                ),
                const SizedBox(width: 8),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close, color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCards() {
    final bool isMobile = MediaQuery.of(context).size.width < 700;

    final contactCard =
        _buildInfoSection("Información de Contacto", Icons.person_outline, [
      "Teléfono: ${_clientData?['primaryPhone'] ?? 'N/A'}",
      "Email: ${_clientData?['email'] ?? 'N/A'}",
      "Ciudad: ${_clientData?['city'] ?? 'N/A'}",
    ]);

    final checkInCard =
        _buildInfoSection("Check-in Info", Icons.build_circle_outlined, [
      "Problema: ${_orderFullData?['problem'] ?? 'N/A'}",
      "Condición: ${_orderFullData?['deviceCondition'] ?? 'N/A'}",
      "Servicio: ${_orderFullData?['serviceType'] ?? 'N/A'}",
    ]);

    if (isMobile) {
      return Column(
        children: [contactCard, const SizedBox(height: 12), checkInCard],
      );
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: contactCard),
        const SizedBox(width: 16),
        Expanded(child: checkInCard),
      ],
    );
  }

  Widget _buildInfoSection(String title, IconData icon, List<String> lines) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderGrey.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 18, color: AppColors.googleBlue),
              const SizedBox(width: 8),
              Text(title,
                  style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppColors.googleBlue)),
            ],
          ),
          const Divider(height: 20),
          ...lines.map((line) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  line,
                  style: const TextStyle(
                      fontSize: 12, color: AppColors.textPrimary),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              )),
        ],
      ),
    );
  }

  Widget _buildServiceCard(String label) {
    final bool selected = _services[label] == true;

    IconData icon = Icons.miscellaneous_services;
    final l = label.toLowerCase();
    if (l.contains('virus') || l.contains('malware')) {
      icon = Icons.coronavirus;
    } else if (l.contains('backup') || l.contains('respaldo')) {
      icon = Icons.backup;
    } else if (l.contains('hardware') ||
        l.contains('pieza') ||
        l.contains('instal')) {
      icon = Icons.memory;
    } else if (l.contains('software') ||
        l.contains('programa') ||
        l.contains('install')) {
      icon = Icons.download;
    } else if (l.contains('os') ||
        l.contains('system') ||
        l.contains('sistema')) {
      icon = Icons.desktop_windows;
    }

    return GestureDetector(
      onTap: () {
        setState(() {
          _services[label] = !selected;
        });
      },
      child: Card(
        elevation: selected ? 6 : 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        color: selected
            ? AppColors.googleBlue.withValues(alpha: 0.08)
            : Colors.white,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
          child: Row(
            children: [
              Container(
                decoration: BoxDecoration(
                  color: selected
                      ? AppColors.googleBlue.withValues(alpha: 0.18)
                      : Colors.grey.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                padding: const EdgeInsets.all(12),
                child: Icon(icon,
                    color: selected ? AppColors.googleBlue : Colors.grey[700],
                    size: 22),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: selected ? FontWeight.bold : FontWeight.w600,
                    color:
                        selected ? AppColors.googleBlue : AppColors.textPrimary,
                  ),
                ),
              ),
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: selected ? AppColors.googleBlue : Colors.transparent,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                      color: selected
                          ? AppColors.googleBlue
                          : Colors.grey.withValues(alpha: 0.2)),
                ),
                child: selected
                    ? const Icon(Icons.check, size: 18, color: Colors.white)
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
