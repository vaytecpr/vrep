import 'package:material_ui/material_ui.dart';
import 'package:repsystem/theme.dart';
import 'package:repsystem/mysql_direct_service.dart';
import 'package:repsystem/modals/repair_workflow_stepper.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:repsystem/auth_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class RepairDetailsModal extends StatefulWidget {
  final Map<String, dynamic> order;
  const RepairDetailsModal({super.key, required this.order});

  @override
  State<RepairDetailsModal> createState() => _RepairDetailsModalState();
}

class _RepairDetailsModalState extends State<RepairDetailsModal> {
  Map<String, dynamic>? _clientData;
  List<Map<String, dynamic>> _parts = [];
  List<Map<String, dynamic>> _history = [];
  String? _currentStatus;
  bool _isLoading = true;
  bool _isInfoExpanded = true;

  @override
  void initState() {
    super.initState();
    _loadAllData();
    _loadExpansionPreference();
  }

  Future<void> _loadExpansionPreference() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _isInfoExpanded = prefs.getBool('repair_details_info_expanded') ?? true;
      });
    }
  }

  Future<void> _loadAllData() async {
    setState(() => _isLoading = true);
    try {
      final orderId = widget.order['orderId'];
      final clientId = widget.order['clientId'];

      if (clientId != null) {
        final clients = await MySQLDirectService().query(
            "SELECT * FROM clients WHERE clientId = :id", {'id': clientId});
        if (clients.isNotEmpty) {
          _clientData = clients.first;
        }
      }

      _parts = await MySQLDirectService().query(
          "SELECT op.*, pi.partName FROM order_parts op "
          "JOIN parts_inventory pi ON op.partId = pi.partId "
          "WHERE op.orderId = :id",
          {'id': orderId});

      _history = await MySQLDirectService().query(
          "SELECT * FROM repairs WHERE orderId = :id ORDER BY repairDate DESC",
          {'id': orderId});

      _currentStatus = widget.order['status']?.toString();
    } catch (e) {
      debugPrint("Error loading repair details: $e");
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _updateStatus(String newStatus) async {
    try {
      final orderId = widget.order['orderId'];
      await MySQLDirectService().execute(
          "UPDATE orders SET status = :status, updatedAt = NOW() WHERE orderId = :id",
          {"status": newStatus, "id": orderId});

      setState(() {
        _currentStatus = newStatus;
        widget.order['status'] = newStatus;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
            content: Text("Status changed to ${newStatus.toUpperCase()}")));
      }
    } catch (e) {
      debugPrint("Error updating status: $e");
    }
  }

  Color _getOrderStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'pending':
        return Colors.orange;
      case 'in_progress':
        return AppColors.googleBlue;
      case 'completed':
        return Colors.green;
      case 'on_hold':
        return Colors.amber;
      case 'delivered':
        return Colors.teal;
      case 'cancelled':
        return Colors.red;
      default:
        return Colors.grey[700]!;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isMobile = MediaQuery.of(context).size.width < 750;

    return DefaultTabController(
      length: 4,
      child: Scaffold(
        backgroundColor: Theme.of(context).colorScheme.surface,
        appBar: _buildAppBar(),
        body: Column(
          children: [
            // Resumen del Cliente y Orden (Estilo Perfil)
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
              child: Column(
                children: [
                  _buildSummaryHeader(),
                  AnimatedSize(
                    duration: const Duration(milliseconds: 300),
                    curve: Curves.easeInOut,
                    child: _isInfoExpanded
                        ? Column(
                            children: [
                              const SizedBox(height: 16),
                              _buildSummaryCards(isMobile),
                            ],
                          )
                        : const SizedBox.shrink(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _buildTabBar(),
            Expanded(
              child: _isLoading
                  ? const Center(
                      child:
                          CircularProgressIndicator(color: Color(0xFFEF6C00)))
                  : TabBarView(
                      children: [
                        _buildServiceOrderTab(),
                        _buildPartsTab(),
                        _buildContactTab(),
                        _buildHistoryTab(),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSummaryHeader() {
    final status =
        (_currentStatus ?? widget.order['status'] ?? 'pending').toString();
    _getOrderStatusColor(status);
    final customerName = widget.order['customerName'] ?? "Unknown Client";

    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderGrey.withValues(alpha: 0.5)),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 35,
            backgroundColor: AppColors.googleBlue.withValues(alpha: 0.1),
            child: Text(
              customerName.isNotEmpty ? customerName[0].toUpperCase() : "?",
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
                    "Orden: ${widget.order['orderNumber'] ?? widget.order['orderId']} • ID Cliente: ${widget.order['clientId'] ?? 'N/A'}",
                    style: const TextStyle(
                        color: AppColors.textSecondary, fontSize: 14)),
              ],
            ),
          ),
          IconButton(
            icon: Icon(_isInfoExpanded
                ? Icons.keyboard_arrow_up
                : Icons.keyboard_arrow_down),
            onPressed: () async {
              setState(() => _isInfoExpanded = !_isInfoExpanded);
              final prefs = await SharedPreferences.getInstance();
              await prefs.setBool(
                  'repair_details_info_expanded', _isInfoExpanded);
            },
            color: AppColors.googleBlue,
            tooltip:
                _isInfoExpanded ? "Ocultar información" : "Mostrar información",
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCards(bool isMobile) {
    final contactCard =
        _buildInfoSummarySection("Contacto", Icons.person_outline, [
      "Tel: ${_clientData?['primaryPhone'] ?? 'N/A'}",
      "Email: ${_clientData?['email'] ?? 'N/A'}",
      "Dirección: ${_clientData?['address'] ?? 'N/A'}, ${_clientData?['city'] ?? ''}",
    ]);

    final bool hasBackup = widget.order['hasBackup'] == 1 ||
        widget.order['hasBackup'] == true ||
        widget.order['hasBackup'] == "1";
    final String backupInfo = hasBackup
        ? "REQUERIDO (${widget.order['backupScope'] ?? 'N/A'})"
        : "No requerido";

    final deviceCard =
        _buildInfoSummarySection("Check-in Info", Icons.devices_other, [
      "Equipo: ${widget.order['deviceName'] ?? 'N/A'}",
      "Problema: ${widget.order['problem'] ?? 'N/A'}",
      "Condición: ${widget.order['deviceCondition'] ?? 'N/A'}",
      "Accesorios: ${widget.order['accessories'] ?? 'Ninguno'}",
      "Respaldo: $backupInfo",
    ]);

    return IntrinsicHeight(
      child: isMobile
          ? Column(
              children: [contactCard, const SizedBox(height: 12), deviceCard])
          : Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(child: contactCard),
                const SizedBox(width: 16),
                Expanded(child: deviceCard),
              ],
            ),
    );
  }

  Widget _buildInfoSummarySection(
      String title, IconData icon, List<String> lines) {
    return Container(
      padding: const EdgeInsets.all(20),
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
          const Divider(height: 24),
          ...lines.map((line) => Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(line,
                    style: const TextStyle(
                        fontSize: 13, color: AppColors.textPrimary),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis),
              )),
        ],
      ),
    );
  }

  PreferredSizeWidget _buildAppBar() {
    final status =
        (_currentStatus ?? widget.order['status'] ?? 'pending').toString();
    final statusColor = _getOrderStatusColor(status);

    return AppBar(
      backgroundColor: Theme.of(context).colorScheme.surface,
      elevation: 0,
      automaticallyImplyLeading: false,
      actions: [
        IconButton(
          icon: const Icon(Icons.close, color: AppColors.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
      ],
      title: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Service Order #${widget.order['orderNumber'] ?? widget.order['orderId']}",
                style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    color: AppColors.textPrimary),
              ),
              Text(
                "${widget.order['deviceName']} - ${widget.order['customerName']}",
              ),
            ],
          ),
          PopupMenuButton<String>(
            initialValue: _currentStatus ?? widget.order['status'] ?? 'pending',
            onSelected: _updateStatus,
            tooltip: "Change Status",
            itemBuilder: (context) => [
              'pending',
              'in_progress',
              'completed',
              'on_hold',
              'delivered',
              'cancelled'
            ]
                .map((s) => PopupMenuItem(
                      value: s,
                      child: Text(s.toUpperCase().replaceAll('_', ' ')),
                    ))
                .toList(),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: statusColor.withValues(alpha: 0.5)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text("Status",
                      style: TextStyle(
                          fontSize: 9,
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.bold)),
                  Text(
                    (_currentStatus ?? widget.order['status'] ?? 'pending')
                        .toString()
                        .toUpperCase(),
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w900,
                        color: statusColor),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      bottom: const PreferredSize(
        preferredSize: Size.fromHeight(1),
        child: Divider(height: 1, color: Colors.white10),
      ),
    );
  }

  Widget _buildTabBar() {
    final bool isWide = MediaQuery.of(context).size.width > 850;

    return Container(
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(
            bottom:
                BorderSide(color: AppColors.borderGrey.withValues(alpha: 0.5))),
      ),
      child: TabBar(
        isScrollable: !isWide,
        tabAlignment: isWide ? TabAlignment.fill : TabAlignment.start,
        labelColor: AppColors.googleBlue,
        unselectedLabelColor: AppColors.textSecondary,
        indicatorColor: AppColors.googleBlue,
        indicatorWeight: 3,
        tabs: const [
          Tab(
              text: "SERVICE ORDER",
              icon: Icon(Icons.build_circle_outlined, size: 20)),
          Tab(text: "PARTS", icon: Icon(Icons.memory, size: 20)),
          Tab(
              text: "CONTACT",
              icon: Icon(Icons.contact_phone_outlined, size: 20)),
          Tab(text: "HISTORY", icon: Icon(Icons.history, size: 20)),
        ],
      ),
    );
  }

  Widget _buildServiceOrderTab() {
    return RepairWorkflowStepper(
      orderId: widget.order['orderId'].toString(),
      deviceName: widget.order['deviceName'] ?? "Device",
      isEmbedded: true,
    );
  }

  Widget _buildPartsTab() {
    if (_parts.isEmpty) {
      return const Center(child: Text("No parts registered for this order."));
    }
    return ListView.separated(
      padding: const EdgeInsets.all(24),
      itemCount: _parts.length,
      separatorBuilder: (_, __) => const Divider(height: 20),
      itemBuilder: (context, index) {
        final p = _parts[index];
        return Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border:
                Border.all(color: AppColors.borderGrey.withValues(alpha: 0.3)),
          ),
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: const Color(0xFFEF6C00).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(Icons.extension,
                    color: Color(0xFFEF6C00), size: 24),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(p['partName'] ?? 'Unknown Part',
                        style: const TextStyle(
                            fontSize: 14, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text(
                        "Qty: ${p['quantityUsed']} | Unit: \$${p['unitPrice']}",
                        style:
                            const TextStyle(fontSize: 12, color: Colors.grey)),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text("\$${p['subtotal']}",
                      style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: Color(0xFFEF6C00))),
                  const SizedBox(height: 4),
                  const Text("Subtotal",
                      style: TextStyle(fontSize: 11, color: Colors.grey)),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildContactTab() {
    if (_clientData == null) {
      return const Center(child: Text("Client data not found."));
    }
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: const Color(0xFFEF6C00).withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child:
                  const Icon(Icons.person, size: 48, color: Color(0xFFEF6C00)),
            ),
            const SizedBox(height: 24),
            Text(
              "${_clientData!['firstName']} ${_clientData!['lastName']}",
              style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary),
            ),
            const SizedBox(height: 8),
            Text(
              _clientData!['email'] ?? 'No email',
              style: const TextStyle(color: Colors.grey, fontSize: 14),
            ),
            const SizedBox(height: 32),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _contactAction(Icons.phone, "Call", const Color(0xFF1E88E5),
                    () async {
                  final phone = _clientData!['primaryPhone']
                      ?.toString()
                      .replaceAll(RegExp(r'\D'), '');
                  if (phone != null && phone.isNotEmpty) {
                    final url = Uri.parse("tel:$phone");
                    if (await canLaunchUrl(url)) await launchUrl(url);
                  }
                }),
                const SizedBox(width: 32),
                _contactAction(
                    Icons.message, "WhatsApp", const Color(0xFF25D366),
                    () async {
                  final phone = _clientData!['primaryPhone']
                      ?.toString()
                      .replaceAll(RegExp(r'\D'), '');
                  if (phone != null && phone.isNotEmpty) {
                    final orderNum =
                        widget.order['orderNumber'] ?? widget.order['orderId'];
                    final message =
                        "Hello ${_clientData!['firstName']}, this is regarding your order #$orderNum.";
                    final url = Uri.parse(
                        "https://wa.me/$phone?text=${Uri.encodeComponent(message)}");

                    if (await canLaunchUrl(url)) {
                      await launchUrl(url,
                          mode: LaunchMode.externalApplication);
                    }
                  }
                }),
                const SizedBox(width: 32),
                _contactAction(Icons.email, "Email", const Color(0xFFEA4335),
                    () async {
                  final email = _clientData!['email'];
                  final orderNum =
                      widget.order['orderNumber'] ?? widget.order['orderId'];
                  if (email != null && email.isNotEmpty) {
                    final url = Uri.parse(
                        "mailto:$email?subject=Update on Service Order #$orderNum");
                    if (await canLaunchUrl(url)) await launchUrl(url);
                  }
                }),
              ],
            )
          ],
        ),
      ),
    );
  }

  void _showEditHistoryDialog(Map<String, dynamic> history) {
    final typeController = TextEditingController(text: history['repairType']);
    final descController = TextEditingController(text: history['description']);
    final resultController = TextEditingController(text: history['result']);
    String statusValue = history['repairStatus'] ?? 'completed';

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Edit History Entry"),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                  controller: typeController,
                  decoration: const InputDecoration(labelText: "Repair Type")),
              const SizedBox(height: 16),
              TextField(
                  controller: descController,
                  maxLines: 3,
                  decoration: const InputDecoration(labelText: "Description")),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: statusValue,
                decoration: const InputDecoration(labelText: "Status"),
                items: ['completed', 'partial', 'failed', 'pending_parts']
                    .map((s) => DropdownMenuItem(
                        value: s,
                        child: Text(s.toUpperCase().replaceAll('_', ' '))))
                    .toList(),
                onChanged: (val) => statusValue = val ?? statusValue,
              ),
              const SizedBox(height: 16),
              TextField(
                  controller: resultController,
                  maxLines: 2,
                  decoration: const InputDecoration(labelText: "Result/Notes")),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text("CANCEL")),
          FilledButton(
            onPressed: () async {
              await MySQLDirectService().execute(
                  "UPDATE repairs SET repairType = :type, description = :desc, repairStatus = :status, result = :res WHERE repairId = :id",
                  {
                    'type': typeController.text,
                    'desc': descController.text,
                    'status': statusValue,
                    'res': resultController.text,
                    'id': history['repairId']
                  });
              if (!context.mounted) {
                return;
              }
              Navigator.pop(context);
              _loadAllData();
            },
            child: const Text("SAVE CHANGES"),
          ),
        ],
      ),
    );
  }

  Color _getRepairStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'completed':
        return Colors.green;
      case 'partial':
        return AppColors.googleBlue;
      case 'pending_parts':
        return Colors.orange;
      case 'failed':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  Widget _buildHistoryTab() {
    if (_history.isEmpty) {
      return const Center(child: Text("No history available."));
    }
    return ListView.builder(
      padding: const EdgeInsets.all(24),
      itemCount: _history.length,
      itemBuilder: (context, index) {
        final h = _history[index];
        final status = h['repairStatus']?.toString() ?? 'completed';
        final statusColor = _getRepairStatusColor(status);
        final isAdmin = AuthService().currentUser?.role == 'admin';

        return Card(
          elevation: 0,
          margin: const EdgeInsets.only(bottom: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side:
                BorderSide(color: AppColors.borderGrey.withValues(alpha: 0.5)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: statusColor.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        status.toUpperCase().replaceAll('_', ' '),
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        Text(
                          DateFormat('MMM dd, yyyy - hh:mm a').format(
                              DateTime.parse(h['repairDate'].toString())),
                          style: const TextStyle(
                              fontSize: 12, color: AppColors.textSecondary),
                        ),
                        if (isAdmin) ...[
                          const SizedBox(width: 8),
                          IconButton(
                            onPressed: () => _showEditHistoryDialog(h),
                            icon: const Icon(Icons.edit,
                                size: 16, color: AppColors.googleBlue),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  h['repairType'] ?? 'Technical Entry',
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 4),
                Text(
                  h['description'] ?? 'No description provided.',
                  style: const TextStyle(
                      color: AppColors.textPrimary, fontSize: 14),
                ),
                if (h['result'] != null &&
                    h['result'].toString().isNotEmpty) ...[
                  const SizedBox(height: 12),
                  const Divider(),
                  const SizedBox(height: 8),
                  const Text("RESULT:",
                      style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey)),
                  Text(h['result'].toString(),
                      style: const TextStyle(
                          fontSize: 13, fontStyle: FontStyle.italic)),
                ]
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _contactAction(
          IconData icon, String label, Color color, VoidCallback onPressed) =>
      Column(children: [
        Container(
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15),
            shape: BoxShape.circle,
          ),
          child: IconButton(
            onPressed: onPressed,
            icon: Icon(icon, color: color),
            iconSize: 24,
            splashRadius: 24,
          ),
        ),
        const SizedBox(height: 12),
        Text(label,
            style: TextStyle(
                fontSize: 13, fontWeight: FontWeight.w600, color: color)),
      ]);
}
