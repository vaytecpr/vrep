import 'package:material_ui/material_ui.dart';
import 'package:repsystem/mysql_direct_service.dart';
import 'package:repsystem/modals/quick_edit_order.dart';
import 'package:repsystem/modals/repair_workflow_stepper.dart';
import 'package:repsystem/auth_service.dart';
import 'package:repsystem/menus/repair_menu.dart'; // Para reusar el diálogo si es posible, o definirlo

class OrderDetailsModal extends StatefulWidget {
  final String orderId;

  const OrderDetailsModal({super.key, required this.orderId});

  @override
  State<OrderDetailsModal> createState() => _OrderDetailsModalState();
}

class _OrderDetailsModalState extends State<OrderDetailsModal> {
  late Future<Map<String, dynamic>?> _orderFuture;

  @override
  void initState() {
    super.initState();
    _orderFuture = _fetchOrderDetails();
  }

  Future<Map<String, dynamic>?> _fetchOrderDetails() async {
    try {
      final data = await MySQLDirectService().query(
          "SELECT o.*, c.firstName, c.lastName, c.primaryPhone, d.brand, d.model, d.serialNumber, "
          "(SELECT GROUP_CONCAT(imageUrl) FROM order_images WHERE orderId = o.orderId) as `galleryImages` "
          "FROM orders o "
          "LEFT JOIN clients c ON o.clientId = c.clientId "
          "LEFT JOIN devices d ON o.deviceId = d.deviceId "
          "WHERE o.orderId = :id",
          {"id": widget.orderId});
      return data.isNotEmpty ? data.first : null;
    } catch (e) {
      debugPrint("Error fetching order details: $e");
      return null;
    }
  }

  Future<void> _updateStatus(String newStatus) async {
    try {
      await MySQLDirectService().execute(
          "UPDATE orders SET status = :status, updatedAt = NOW() WHERE orderId = :id",
          {"status": newStatus, "id": widget.orderId});
      if (mounted) {
        setState(() {
          _orderFuture = _fetchOrderDetails();
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text("Status updated to ${newStatus.toUpperCase()}")),
        );
      }
    } catch (e) {
      debugPrint("Error updating status: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 600, maxHeight: 700),
        child: FutureBuilder<Map<String, dynamic>?>(
          future: _orderFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const SizedBox(
                height: 300,
                child: Center(child: CircularProgressIndicator()),
              );
            }

            final data = snapshot.data;
            if (data == null) {
              return const Padding(
                padding: EdgeInsets.all(40),
                child: Text("Order not found or error loading data."),
              );
            }

            final String currentStatus =
                (data['status'] ?? 'pending').toString().toLowerCase();
            final bool isAdmin = AuthService().currentUser?.isAdmin ?? false;
            final bool isOrderActive = currentStatus != 'completed' &&
                currentStatus != 'delivered' &&
                currentStatus != 'cancelled';

            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    border:
                        Border(bottom: BorderSide(color: theme.dividerColor)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text("Order ID: ${data['orderId'] ?? 'N/A'}",
                              style: const TextStyle(
                                  fontSize: 18, fontWeight: FontWeight.bold)),
                          PopupMenuButton<String>(
                            initialValue: currentStatus,
                            tooltip: "Change Status",
                            onSelected: _updateStatus,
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
                                      child: Text(
                                          s.toUpperCase().replaceAll('_', ' ')),
                                    ))
                                .toList(),
                            child: Row(
                              children: [
                                Text("Status: ${currentStatus.toUpperCase()}",
                                    style: TextStyle(
                                        color: _getStatusColor(
                                            currentStatus, colorScheme),
                                        fontWeight: FontWeight.bold)),
                                Icon(Icons.arrow_drop_down,
                                    color: _getStatusColor(
                                        currentStatus, colorScheme),
                                    size: 16),
                              ],
                            ),
                          ),
                        ],
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Solo mostramos el botón si la orden está activa
                          if (isOrderActive || isAdmin) ...[
                            TextButton.icon(
                              onPressed: () {
                                showDialog(
                                  context: context,
                                  builder: (context) => RepairWorkflowStepper(
                                    orderId: widget.orderId,
                                    deviceName:
                                        "${data['brand'] ?? ''} ${data['model'] ?? ''}"
                                            .trim(),
                                  ),
                                );
                              },
                              icon: Icon(Icons.build_circle_outlined,
                                  size: 18, color: colorScheme.secondary),
                              label: Text("WORKFLOW",
                                  style: TextStyle(
                                      color: colorScheme.secondary,
                                      fontWeight: FontWeight.bold)),
                            ),
                            const SizedBox(width: 8),
                          ],
                          TextButton.icon(
                            onPressed: () async {
                              final result = await showDialog<bool>(
                                context: context,
                                builder: (context) => QuickEditOrderModal(
                                  orderId: widget.orderId,
                                  currentProblem: data['problem'] ?? '',
                                  currentCondition:
                                      data['deviceCondition'] ?? '',
                                  currentStatus: data['status'] ?? 'pending',
                                  currentParts: data['partsUsed'] ?? '',
                                ),
                              );

                              if (result == true) {
                                setState(() {
                                  _orderFuture = _fetchOrderDetails();
                                });
                              }
                            },
                            icon: Icon(Icons.edit,
                                size: 18, color: colorScheme.primary),
                            label: Text("EDIT",
                                style: TextStyle(
                                    color: colorScheme.primary,
                                    fontWeight: FontWeight.bold)),
                          ),
                          const SizedBox(width: 8),
                          IconButton(
                            onPressed: () => Navigator.pop(context),
                            icon: const Icon(Icons.close),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Body
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildSectionTitle("CLIENT INFORMATION"),
                        _buildDetailRow(
                            "Name", "${data['firstName']} ${data['lastName']}"),
                        _buildDetailRow("Phone", data['primaryPhone'] ?? 'N/A'),
                        const Divider(height: 32),
                        _buildSectionTitle("DEVICE DETAILS"),
                        _buildDetailRow("Type", data['deviceType'] ?? 'N/A'),
                        _buildDetailRow(
                            "Brand/Model", "${data['brand']} ${data['model']}"),
                        _buildDetailRow(
                          "Serial",
                          data['serialNumber'] ?? 'N/A',
                          onTap: data['serialNumber'] != null
                              ? () => showDialog(
                                    context: context,
                                    builder: (context) => RepairHistoryDialog(
                                        serialNumber: data['serialNumber']),
                                  )
                              : null,
                        ),
                        _buildDetailRow(
                            "Condition", data['deviceCondition'] ?? 'N/A'),
                        const Divider(height: 32),
                        _buildSectionTitle("SERVICE INFO"),
                        _buildDetailRow(
                            "Reported Problem", data['problem'] ?? 'N/A'),
                        _buildDetailRow(
                            "Service Type", data['serviceType'] ?? 'N/A'),
                        _buildImagesSection(data['galleryImages']),
                        const Divider(height: 32),
                        _buildPartsDetail(data['partsUsed']),
                        _buildDetailRow(
                            "Technician ID", data['technicianId'] ?? 'N/A'),
                        _buildDetailRow(
                            "Created At", data['createdAt'].toString()),
                      ],
                    ),
                  ),
                ),

                // Footer
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    border: Border(top: BorderSide(color: theme.dividerColor)),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      FilledButton.icon(
                        onPressed: () {/* Lógica para imprimir ticket */},
                        icon: const Icon(Icons.print, size: 18),
                        label: const Text("PRINT TICKET"),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(title,
          style: theme.textTheme.labelSmall?.copyWith(
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.onSurfaceVariant)),
    );
  }

  Widget _buildPartsDetail(String? parts) {
    if (parts == null || parts.isEmpty) {
      return _buildDetailRow("Parts Used", "None");
    }

    final partsList =
        parts.split('\n').where((p) => p.trim().isNotEmpty).toList();

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(
              width: 120,
              child: Text("Parts Used:",
                  style: TextStyle(fontWeight: FontWeight.w600))),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: partsList.map((p) => Text("• $p")).toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImagesSection(String? imagesData) {
    if (imagesData == null || imagesData.isEmpty) {
      return const SizedBox.shrink();
    }

    // Suponiendo que las imágenes se guardan como una lista separada por comas o JSON
    List<String> images =
        imagesData.split(',').where((s) => s.trim().isNotEmpty).toList();

    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        _buildSectionTitle("DEVICE IMAGES"),
        SizedBox(
          height: 100,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: images.length,
            itemBuilder: (context, index) => Padding(
              padding: const EdgeInsets.only(right: 8.0),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(
                  images[index],
                  width: 100,
                  height: 100,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                      color: theme.colorScheme.surfaceContainerHighest,
                      child: const Icon(Icons.broken_image)),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDetailRow(String label, String value, {VoidCallback? onTap}) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
              width: 120,
              child: Text("$label:",
                  style: const TextStyle(fontWeight: FontWeight.w600))),
          Expanded(
            child: InkWell(
              onTap: onTap,
              child: Text(
                value,
                style: TextStyle(
                  color: onTap != null ? colorScheme.primary : null,
                  fontWeight: onTap != null ? FontWeight.bold : null,
                  decoration: onTap != null ? TextDecoration.underline : null,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Color _getStatusColor(String status, ColorScheme colorScheme) {
    switch (status.toLowerCase()) {
      case 'pending':
        return Colors.orange;
      case 'completed':
        return Colors.green;
      case 'cancelled':
        return Colors.red;
      default:
        return colorScheme.primary;
    }
  }
}
