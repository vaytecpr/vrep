import 'package:material_ui/material_ui.dart';
import 'package:repsystem/neworderstepper/new_order_stepper.dart';
import 'package:repsystem/theme.dart';
import 'package:repsystem/mysql_direct_service.dart';
import 'package:repsystem/modals/repair_workflow_stepper.dart';

void main() {
  runApp(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: AppTheme.lightTheme,
    home: const RepairPage(),
  ));
}

class RepairPage extends StatefulWidget {
  final bool showAppBar;
  const RepairPage({super.key, this.showAppBar = true});

  @override
  State<RepairPage> createState() => _RepairPageState();
}

class _RepairPageState extends State<RepairPage> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = "";
  String _selectedStatus = "Todos";
  Key _refreshKey = UniqueKey();
  late Future<void> _connectionFuture;

  @override
  void initState() {
    super.initState();
    _connectionFuture = _initConnection();
  }

  Future<void> _initConnection() async {
    await MySQLDirectService().connect();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Widget _buildSearchBar() {
    return Container(
      height: 40,
      constraints: const BoxConstraints(maxWidth: 400),
      decoration: BoxDecoration(
        color: AppColors.surfaceGrey,
        borderRadius: BorderRadius.circular(8),
      ),
      child: TextField(
        controller: _searchController,
        onChanged: (value) => setState(() => _searchQuery = value),
        decoration: InputDecoration(
          hintText: "Search devices, orders...",
          prefixIcon: const Icon(Icons.search,
              size: 20, color: AppColors.textSecondary),
          suffixIcon: _searchController.text.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear,
                      size: 18, color: AppColors.textSecondary),
                  onPressed: () {
                    _searchController.clear();
                    setState(() {
                      _searchQuery = "";
                    });
                  },
                )
              : null,
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 9),
          hintStyle:
              const TextStyle(fontSize: 14, color: AppColors.textSecondary),
        ),
      ),
    );
  }

  Widget _buildStatusFilters() {
    final statuses = ["Todos", "En Reparación", "Terminado", "Completado"];
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.surfaceGrey,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.borderGrey.withValues(alpha: 0.5)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedStatus,
          icon: const Icon(Icons.filter_alt_outlined,
              color: AppColors.googleBlue, size: 20),
          style: const TextStyle(color: AppColors.textPrimary, fontSize: 14),
          onChanged: (String? newValue) {
            if (newValue != null) {
              setState(() {
                _selectedStatus = newValue;
              });
            }
          },
          items: statuses.map<DropdownMenuItem<String>>((String value) {
            return DropdownMenuItem<String>(
              value: value,
              child: Text(value),
            );
          }).toList(),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: widget.showAppBar
            ? PreferredSize(
                preferredSize: const Size.fromHeight(70),
                child: AppBar(
                  title: Row(
                    children: [
                      _buildSearchBar(),
                      const SizedBox(width: 20),
                      _buildStatusFilters(),
                    ],
                  ),
                  centerTitle: false,
                  actions: [
                    IconButton(
                      icon: const Icon(Icons.refresh,
                          color: AppColors.googleBlue),
                      onPressed: () =>
                          setState(() => _refreshKey = UniqueKey()),
                    ),
                    FilledButton.icon(
                      onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const NewOrderStepper())),
                      icon: const Icon(Icons.add_shopping_cart, size: 18),
                      label: const Text("NEW ORDER"),
                      style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFEF6C00)),
                    ),
                    const SizedBox(width: 20),
                    _buildAppBarTabs(),
                    const SizedBox(width: 50),
                    IconButton(
                      icon: const Icon(Icons.close,
                          color: Color(0xFF5F6368), size: 28),
                      onPressed: () => Navigator.pop(context),
                    ),
                    const SizedBox(width: 15),
                  ],
                ),
              )
            : null,
        body: Column(
          children: [
            if (!widget.showAppBar)
              Container(
                padding: const EdgeInsets.fromLTRB(35, 25, 35, 0),
                child: Row(
                  children: [
                    const Text('Repair Inventory',
                        style: TextStyle(
                            fontSize: 24, fontWeight: FontWeight.bold)),
                    const SizedBox(width: 20),
                    IconButton(
                      icon: const Icon(Icons.refresh,
                          color: AppColors.googleBlue),
                      onPressed: () =>
                          setState(() => _refreshKey = UniqueKey()),
                    ),
                    FilledButton.icon(
                      onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const NewOrderStepper())),
                      icon: const Icon(Icons.add_shopping_cart, size: 18),
                      label: const Text("NEW ORDER"),
                      style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFFEF6C00)),
                    ),
                    const SizedBox(width: 30),
                    Expanded(child: _buildSearchBar()),
                    const SizedBox(width: 20),
                    _buildStatusFilters(),
                    const Spacer(),
                    SizedBox(width: 300, child: _buildAppBarTabs()),
                  ],
                ),
              ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(35.0),
                child: TabBarView(
                  children: [
                    RepairsListView(
                      // Este widget ahora esperará a que la conexión se complete
                      connectionFuture: _connectionFuture,
                      key: _refreshKey,
                      searchQuery: _searchQuery,
                      statusFilter: _selectedStatus,
                      onOrderTap: (orderId, deviceName) =>
                          _openWorkflow(context, orderId, deviceName),
                    ),
                    const Center(
                      child: Text('Client Management coming soon...',
                          style: TextStyle(fontSize: 18, color: Colors.grey)),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openWorkflow(BuildContext context, String orderId, String deviceName) {
    showDialog(
      context: context,
      builder: (context) => RepairWorkflowStepper(
        orderId: orderId,
        deviceName: deviceName,
      ),
    ).then((_) => setState(() => _refreshKey = UniqueKey()));
  }

  // Pestañas (Tabs) con indicador amarillo
  Widget _buildAppBarTabs() {
    return const TabBar(
      isScrollable: true,
      tabs: [
        Tab(text: 'Devices'),
        Tab(text: 'Clients'),
      ],
    );
  }
}

// Nuevo Widget "View" para manejar la carga dinámica de órdenes
class RepairsListView extends StatelessWidget {
  final Future<void> connectionFuture;
  final String searchQuery;
  final String statusFilter;
  final Function(String, String)? onOrderTap;

  const RepairsListView({
    super.key,
    required this.connectionFuture,
    this.searchQuery = "",
    this.statusFilter = "Todos",
    this.onOrderTap,
  });

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: connectionFuture.then((_) {
        // Solo ejecutamos la consulta DESPUÉS de que la conexión se haya establecido
        return MySQLDirectService().query(
            "SELECT o.*, d.brand, d.model, d.deviceType, d.serialNumber AS serialNumber, "
            "CONCAT(c.firstName, ' ', c.lastName) as clientName "
            "FROM orders o LEFT JOIN clients c ON o.clientId = c.clientId LEFT JOIN devices d ON o.deviceId = d.deviceId");
      }),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        if (snapshot.hasError) {
          return Center(
              child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, color: Colors.red, size: 40),
              Text("Error loading orders: ${snapshot.error}"),
            ],
          ));
        }

        final allOrders = snapshot.data ?? [];

        debugPrint(
            '--- Reparaciones: Se encontraron ${allOrders.length} órdenes en total ---');

        final filteredOrders = allOrders.where((order) {
          final String brand = (order['brand'] ?? '').toString();
          final String model = (order['model'] ?? '').toString();
          final String orderNum = (order['orderId'] ?? '').toString();
          final String deviceName = (brand.isNotEmpty || model.isNotEmpty)
              ? "$brand $model".trim()
              : 'Order #$orderNum';
          final title = deviceName.toLowerCase();
          final client = (order['clientName'] ?? '').toString().toLowerCase();
          final dbStatus = (order['status'] ?? '').toString().toLowerCase();
          final serial = (order['serialNumber'] ?? order['serial_number'] ?? '')
              .toString()
              .toLowerCase();

          debugPrint('Order Num: $orderNum, Raw Status: ${order['status']}');

          final matchesQuery = title.contains(searchQuery.toLowerCase()) ||
              orderNum.contains(searchQuery) ||
              client.contains(searchQuery.toLowerCase()) ||
              serial.contains(searchQuery.toLowerCase());

          String normalizedDbStatus = "Otros";
          if (dbStatus == 'pending') {
            normalizedDbStatus = 'Pendiente';
          } else if (dbStatus == 'in_progress') {
            normalizedDbStatus = 'En Reparación';
          } else if (dbStatus == 'completed') {
            normalizedDbStatus = 'Terminado';
          } else if (dbStatus == 'delivered') {
            normalizedDbStatus = 'Completado';
          }

          debugPrint(
              '  Normalized Status: $normalizedDbStatus, Filter: $statusFilter');

          final matchesStatus =
              statusFilter == "Todos" || normalizedDbStatus == statusFilter;

          return matchesQuery && matchesStatus;
        }).toList();

        if (filteredOrders.isEmpty) {
          return const Center(
              child: Text("No orders found matching your criteria."));
        }

        return SingleChildScrollView(
          child: Wrap(
            spacing: 20,
            runSpacing: 20,
            children: filteredOrders.map((order) {
              final String brand = (order['brand'] ?? '').toString();
              final String model = (order['model'] ?? '').toString();
              final String orderNum = (order['orderId'] ?? '').toString();
              final String sn =
                  (order['serialNumber'] ?? order['serial_number'] ?? '')
                      .toString();
              final String displayTitle = (brand.isNotEmpty || model.isNotEmpty)
                  ? "$brand $model ${sn.isNotEmpty ? '[$sn]' : ''}".trim()
                  : 'Order #$orderNum (No device link)'.trim();

              return _RepairCard(
                productTitle: displayTitle,
                orderId: orderNum,
                clientName: order['clientName'] ?? 'No Client Assigned',
                imageUrl: order['deviceImage']?.toString() ?? '',
                status: order['status'] ?? 'pending',
                serialNumber: (order['serialNumber'] ??
                        order['serial_number'] ??
                        (order['deviceId'] == null ? 'MISSING_ID' : 'N/A'))
                    .toString(),
                onTap: () => onOrderTap?.call(orderNum, displayTitle),
              );
            }).toList(),
          ),
        );
      },
    );
  }
}

class _RepairCard extends StatelessWidget {
  final String productTitle;
  final String imageUrl;
  final String orderId;
  final String clientName;
  final String status;
  final String serialNumber;
  final VoidCallback onTap;

  const _RepairCard({
    required this.productTitle,
    this.imageUrl = '',
    required this.orderId,
    required this.clientName,
    required this.status,
    required this.serialNumber,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    const double cardWidth = 300.0;

    return SizedBox(
      width: cardWidth,
      child: Card(
        elevation: 2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: IntrinsicHeight(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Cabecera de la tarjeta
                Container(
                  width: double.infinity,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: const BoxDecoration(
                    color: Color(0xFFF1F3F4),
                    borderRadius:
                        BorderRadius.vertical(top: Radius.circular(12)),
                  ),
                  child: Center(
                    child: Text(
                      productTitle,
                      style: const TextStyle(
                        color: Color(0xFF202124),
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
                if (imageUrl.isNotEmpty)
                  ClipRRect(
                    borderRadius: const BorderRadius.only(
                        bottomLeft: Radius.circular(12),
                        bottomRight: Radius.circular(12)),
                    child: Image.network(
                      imageUrl,
                      width: double.infinity,
                      height: 140,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Container(
                          height: 140,
                          color: Colors.grey[200],
                          child: const Icon(Icons.broken_image)),
                    ),
                  ),
                // Cuerpo de la tarjeta
                Container(
                  color: Colors.white,
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildDetailRow(Icons.person_outline, clientName),
                      _buildDetailRow(
                        Icons.fingerprint,
                        "S/N: $serialNumber",
                        onTap: () => showDialog(
                          context: context,
                          builder: (context) =>
                              RepairHistoryDialog(serialNumber: serialNumber),
                        ),
                      ),
                      _buildDetailRow(Icons.info_outline,
                          "Status: ${status.toUpperCase()}"),
                      _buildDetailRow(Icons.tag, "Order ID: #$orderId"),
                      const SizedBox(height: 8),
                      const Text(
                        "Click to open repair workflow and view technical details.",
                        style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey,
                            fontStyle: FontStyle.italic),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                const Divider(height: 1, color: Colors.black12),
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: AppColors.googleBlue.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: const Icon(Icons.arrow_forward_ios,
                            size: 14, color: AppColors.googleBlue),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String text, {VoidCallback? onTap}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(4),
        child: Row(
          children: [
            Icon(icon,
                size: 16,
                color: onTap != null
                    ? AppColors.googleBlue
                    : const Color(0xFF5F6368)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                text,
                style: TextStyle(
                  color: onTap != null
                      ? AppColors.googleBlue
                      : const Color(0xFF3C4043),
                  fontSize: 13,
                  fontWeight:
                      onTap != null ? FontWeight.bold : FontWeight.normal,
                  decoration: onTap != null ? TextDecoration.underline : null,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Botón de acción con sombra sutil
}

class RepairHistoryDialog extends StatelessWidget {
  final String serialNumber;

  const RepairHistoryDialog({super.key, required this.serialNumber});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Container(
        width: 700,
        height: 600,
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.history,
                        color: AppColors.googleBlue, size: 28),
                    const SizedBox(width: 12),
                    Text(
                      "Repair History: $serialNumber",
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close),
                ),
              ],
            ),
            const Divider(height: 32),
            Expanded(
              child: FutureBuilder<List<Map<String, dynamic>>>(
                future: MySQLDirectService().query(
                  "SELECT o.orderId, o.status, o.createdAt, o.notes, d.brand, d.model "
                  "FROM orders o "
                  "JOIN devices d ON o.deviceId = d.deviceId "
                  "WHERE d.serialNumber = :sn "
                  "ORDER BY o.createdAt DESC",
                  {'sn': serialNumber},
                ),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    return Center(child: Text("Error: ${snapshot.error}"));
                  }
                  final history = snapshot.data ?? [];
                  if (history.isEmpty) {
                    return const Center(
                      child: Text(
                          "No repair history found for this serial number."),
                    );
                  }

                  return ListView.separated(
                    itemCount: history.length,
                    separatorBuilder: (_, __) => const Divider(),
                    itemBuilder: (context, index) {
                      final item = history[index];
                      final status = item['status'].toString().toLowerCase();
                      Color statusColor = AppColors.googleBlue;
                      if (status == 'pending') {
                        statusColor = Colors.orange;
                      }
                      if (status == 'completed') {
                        statusColor = Colors.green;
                      }

                      return ListTile(
                        leading: CircleAvatar(
                          backgroundColor: statusColor.withValues(alpha: 0.1),
                          child:
                              Icon(Icons.build, color: statusColor, size: 20),
                        ),
                        title: Text(
                          "Order #${item['orderId']} - ${item['brand']} ${item['model']}",
                          style: const TextStyle(fontWeight: FontWeight.bold),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 4),
                            Text("Date: ${item['createdAt']}"),
                            Text(
                              "Status: ${status.toUpperCase()}",
                              style: TextStyle(
                                  color: statusColor,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 12),
                            ),
                            if (item['notes'] != null &&
                                item['notes'].toString().isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                "Report: ${item['notes']}",
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                    fontStyle: FontStyle.italic, fontSize: 12),
                              ),
                            ],
                          ],
                        ),
                        isThreeLine: true,
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
