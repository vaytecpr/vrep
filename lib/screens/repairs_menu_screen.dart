import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:repsystem/mysql_direct_service.dart';
import 'package:repsystem/modals/repair_workflow_stepper.dart';
import 'package:repsystem/neworderstepper/new_order_stepper.dart'; // Importa el stepper complejo
import 'package:repsystem/modals/client_profile.dart';
import 'package:repsystem/report_generator.dart';
import 'package:repsystem/auth_service.dart';
import 'package:intl/intl.dart';

class RepairsMenuScreen extends StatefulWidget {
  const RepairsMenuScreen({super.key});

  @override
  State<RepairsMenuScreen> createState() => _RepairsMenuScreenState();
}

class _RepairsMenuScreenState extends State<RepairsMenuScreen> {
  List<Map<String, dynamic>> _repairs = [];
  bool _isLoading = true;
  String _searchQuery = "";
  String? _selectedStatus; // null significa "Todas"

  @override
  void initState() {
    super.initState();
    _loadRepairs();
  }

  Future<void> _loadRepairs() async {
    setState(() => _isLoading = true);
    try {
      // Obtenemos las órdenes/reparaciones de la base de datos
      // Usamos COALESCE para asegurar que si deviceName o customerName son nulos,
      // se intenten traer de las tablas originales mediante un JOIN
      final data = await MySQLDirectService().query("SELECT o.*, "
          "COALESCE(NULLIF(o.customerName, ''), CONCAT(c.firstName, ' ', c.lastName)) AS customerName, "
          "COALESCE(NULLIF(o.deviceName, ''), CONCAT(d.brand, ' ', d.model)) AS deviceName "
          "FROM `orders` o "
          "LEFT JOIN `clients` c ON o.clientId = c.clientId "
          "LEFT JOIN `devices` d ON o.deviceId = d.deviceId "
          "ORDER BY o.createdAt DESC");
      setState(() => _repairs = data);
    } catch (e) {
      debugPrint("Error loading repairs: $e");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Color _getStatusColor(String status) {
    final colorScheme = Theme.of(context).colorScheme;
    switch (status.toLowerCase()) {
      case 'completed':
        return Colors.green;
      case 'in_progress':
        return colorScheme.primary;
      case 'pending':
        return Colors.orange;
      case 'cancelled':
        return Colors.red;
      case 'on_hold':
        return Colors.deepPurple;
      default:
        return colorScheme.onSurfaceVariant;
    }
  }

  @override
  Widget build(BuildContext context) {
    final filteredRepairs = _repairs.where((r) {
      // Filtro de búsqueda por texto
      final query = _searchQuery.toLowerCase();
      final device = r['deviceName']?.toString().toLowerCase() ?? "";
      final client = r['customerName']?.toString().toLowerCase() ?? "";
      final orderNum = r['orderNumber']?.toString().toLowerCase() ?? "";
      final orderId = r['orderId']?.toString().toLowerCase() ?? "";
      final matchesSearch = device.contains(query) ||
          client.contains(query) ||
          orderNum.contains(query) ||
          orderId.contains(query);

      // Filtro por estado
      final status = r['status']?.toString().toLowerCase() ?? "";
      final matchesStatus =
          _selectedStatus == null || status == _selectedStatus;

      return matchesSearch && matchesStatus;
    }).toList();

    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surfaceContainerLowest,
      appBar: AppBar(
        title: Text("Panel de Reparaciones",
            style: Theme.of(context)
                .textTheme
                .titleLarge
                ?.copyWith(fontWeight: FontWeight.bold)),
        backgroundColor: Theme.of(context).colorScheme.surface,
        elevation: 0,
        actions: [
          IconButton(
            icon: Icon(
              Icons.refresh,
              color: Theme.of(context).colorScheme.onSurface,
            ),
            onPressed: _loadRepairs,
          ),
        ],
      ),
      body: Column(
        children: [
          // Barra de búsqueda y Filtros
          Container(
            padding: const EdgeInsets.all(16),
            color: Theme.of(context).colorScheme.surface,
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    onChanged: (val) => setState(() => _searchQuery = val),
                    decoration: InputDecoration(
                      hintText: "Buscar por equipo, cliente o # de orden...",
                      prefixIcon: Icon(Icons.search,
                          color:
                              Theme.of(context).colorScheme.onSurfaceVariant),
                      hintStyle: Theme.of(context)
                          .textTheme
                          .bodyMedium
                          ?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant),
                      fillColor:
                          Theme.of(context).colorScheme.surfaceContainerHighest,
                      filled: true,
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8)),
                      contentPadding: const EdgeInsets.symmetric(vertical: 0),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                FilledButton.icon(
                  onPressed: () {
                    // Cambiamos el modal simple por el Stepper completo
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                          builder: (context) => const NewOrderStepper()),
                    ).then((result) {
                      if (result == true) {
                        _loadRepairs(); // Refresca la lista si se creó una nueva reparación
                      }
                    });
                  },
                  icon: const Icon(Icons.add),
                  label: const Text("NUEVA REPARACIÓN"),
                  style: FilledButton.styleFrom(
                    backgroundColor: Theme.of(context).colorScheme.primary,
                    foregroundColor: Theme.of(context).colorScheme.onPrimary,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 20, vertical: 16),
                  ),
                ),
              ],
            ),
          ),

          // Chips de Filtro por Estado
          Container(
            width: double.infinity,
            color: Theme.of(context).colorScheme.surface,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Wrap(
              spacing: 8,
              children: [
                _buildStatusChip(null, "TODAS"),
                _buildStatusChip("pending", "PENDIENTES"),
                _buildStatusChip("in_progress", "EN PROGRESO"),
                _buildStatusChip("completed", "COMPLETADAS"),
                _buildStatusChip("on_hold", "EN ESPERA"),
                _buildStatusChip("delivered", "ENTREGADAS"),
              ],
            ),
          ),

          // Lista de Cards
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : filteredRepairs.isEmpty
                    ? const Center(
                        child: Text("No se encontraron reparaciones."))
                    : GridView.builder(
                        padding: const EdgeInsets.all(24),
                        gridDelegate:
                            const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 400,
                          mainAxisExtent: 220,
                          crossAxisSpacing: 20,
                          mainAxisSpacing: 20,
                        ),
                        itemCount: filteredRepairs.length,
                        itemBuilder: (context, index) {
                          final item = filteredRepairs[index];
                          return _buildRepairCard(item);
                        },
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusChip(String? statusValue, String label) {
    final bool isSelected = _selectedStatus == statusValue;

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    // Contamos cuántas reparaciones coinciden con este estado en la lista total cargada
    final count = statusValue == null
        ? _repairs.length
        : _repairs
            .where((r) =>
                (r['status']?.toString().toLowerCase() ?? "") == statusValue)
            .length;

    return ChoiceChip(
      // Usar FilterChip o ChoiceChip para mejor theming
      label: Text("$label ($count)",
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: isSelected
                ? colorScheme.onPrimary
                : colorScheme.onSurfaceVariant,
          )),
      selected: isSelected,
      onSelected: (bool selected) {
        setState(() => _selectedStatus = selected ? statusValue : null);
      },
      selectedColor: _getStatusColor(
          statusValue ?? 'pending'), // Color del chip seleccionado
      backgroundColor: colorScheme
          .surfaceContainerHighest, // Color de fondo del chip no seleccionado
      side: BorderSide(
          color: isSelected
              ? _getStatusColor(statusValue ?? 'pending')
              : colorScheme.outline),
    );
  }

  Widget _buildRepairCard(Map<String, dynamic> repair) {
    final status = repair['status'] ?? 'pending';
    final dateStr = repair['createdAt'] != null
        ? DateFormat('dd MMM, yyyy')
            .format(DateTime.parse(repair['createdAt'].toString()))
        : 'N/A';

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: theme.dividerColor),
      ),
      child: InkWell(
        onTap: () async {
          // Ahora abrimos el Workflow Dashboard en lugar de la edición rápida
          final result = await Navigator.push<bool>(
            context,
            MaterialPageRoute(
              builder: (context) => RepairWorkflowStepper(
                orderId: repair['orderId'].toString(),
                deviceName: repair['deviceName']?.toString() ?? 'Equipo',
              ),
              fullscreenDialog: true,
            ),
          );
          if (result == true) _loadRepairs();
        },
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: _getStatusColor(status).withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      status.toUpperCase(),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: _getStatusColor(status),
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Text("#${repair['orderNumber'] ?? repair['orderId']}",
                      style: const TextStyle(color: Colors.grey, fontSize: 12)),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (repair['deviceImage'] != null &&
                      repair['deviceImage'].toString().isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          repair['deviceImage'],
                          width: 60,
                          height: 60,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              Container(
                            width: 60,
                            height: 60,
                            color: Colors.grey[200],
                            child: Icon(Icons.broken_image,
                                size: 20, color: colorScheme.onSurfaceVariant),
                          ),
                        ),
                      ),
                    ),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          repair['deviceName'] ?? "Sin nombre de equipo",
                          style: theme.textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: colorScheme.onSurface),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            Icon(Icons.person_outline,
                                size: 14, color: colorScheme.onSurfaceVariant),
                            const SizedBox(width: 4),
                            Expanded(
                              child: InkWell(
                                onTap: () async {
                                  final clientData = await MySQLDirectService()
                                      .query(
                                          "SELECT * FROM clients WHERE clientId = :id",
                                          {'id': repair['clientId']});
                                  if (clientData.isNotEmpty && mounted) {
                                    final result = await showDialog<bool>(
                                      context: context,
                                      barrierDismissible: true,
                                      builder: (context) => ClientProfileModal(
                                          client: clientData.first),
                                    );
                                    if (result == true) _loadRepairs();
                                  }
                                },
                                child: Text(
                                  repair['customerName'] ??
                                      "Cliente Desconocido",
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                      color: colorScheme.primary,
                                      fontWeight: FontWeight.w500),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const Spacer(),
              const Divider(),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(dateStr,
                      style: theme.textTheme.labelSmall
                          ?.copyWith(color: colorScheme.onSurfaceVariant)),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (status.toLowerCase() == 'completed' ||
                          status.toLowerCase() == 'delivered')
                        IconButton(
                          onPressed: () => _printRepairReport(repair),
                          icon: const Icon(Icons.print, size: 20),
                          tooltip: 'Imprimir reporte de servicio',
                          style: IconButton.styleFrom(
                            foregroundColor: Colors.blue,
                            visualDensity: VisualDensity.compact,
                          ),
                        ),
                      Icon(Icons.arrow_forward_ios,
                          size: 14, color: colorScheme.primary),
                    ],
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _printRepairReport(Map<String, dynamic> repair) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final orderId = repair['orderId'].toString();
      final deviceName = repair['deviceName']?.toString() ?? 'Equipo';

      // Obtener los datos del workflow desde el campo notes
      final res = await MySQLDirectService().query(
          "SELECT notes FROM `orders` WHERE orderId = :id", {'id': orderId});

      if (res.isEmpty) {
        if (mounted) {
          messenger.showSnackBar(
            const SnackBar(
                content: Text(
                    "No se encontraron datos del workflow para esta orden.")),
          );
        }
        return;
      }

      final notes = res.first['notes']?.toString() ?? '';
      Map<String, dynamic> workflowData = {};

      if (notes.startsWith('DRAFT_WORKFLOW:')) {
        final jsonPart = notes.replaceFirst('DRAFT_WORKFLOW:', '').trim();
        final Map<String, dynamic> draft = jsonDecode(jsonPart);
        if (draft['data'] is Map) {
          workflowData = Map<String, dynamic>.from(draft['data']);
        }
      } else {
        // Si no hay draft, intentamos parsear notas como datos simples
        workflowData['orderId'] = orderId;
        workflowData['deviceName'] = deviceName;
      }

      // Obtener servicios seleccionados
      List<String> selectedServices = [];
      final servicesObj = workflowData['selectedServices'];
      if (servicesObj is Map) {
        selectedServices = servicesObj.entries
            .where((e) => e.value == true)
            .map((e) => e.key.toString())
            .toList();
      }

      final finalStatus =
          workflowData['finalStatus']?.toString() ?? 'completed';
      final finalResult = workflowData['finalResult']?.toString() ?? '';
      final technicianName = AuthService().currentUser?.fullName ?? 'Técnico';

      await RepairReportGenerator.generateAndPrint(
        orderId: orderId,
        deviceName: deviceName,
        workflowData: workflowData,
        technicianName: technicianName,
        selectedServices: selectedServices,
        finalStatus: finalStatus,
        finalResult: finalResult,
      );
    } catch (e) {
      debugPrint("Error printing report: $e");
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text("Error al generar el reporte: $e")),
        );
      }
    }
  }
}
