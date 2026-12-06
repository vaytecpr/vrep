import 'package:material_ui/material_ui.dart';
import 'package:repsystem/modals/client_form_modal.dart';
import 'package:repsystem/mysql_direct_service.dart';
import 'package:repsystem/auth_service.dart';
import 'package:repsystem/modals/reservation.dart';
import 'package:repsystem/modals/device_form_modal.dart';
import 'package:repsystem/neworderstepper/new_order_stepper.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ClientProfileModal extends StatefulWidget {
  final Map<String, dynamic> client;

  const ClientProfileModal({super.key, required this.client});

  @override
  State<ClientProfileModal> createState() => _ClientProfileModalState();
}

class _ClientProfileModalState extends State<ClientProfileModal> {
  Map<String, dynamic>? _client;
  List<Map<String, dynamic>> _devices = [];
  List<Map<String, dynamic>> _orders = [];
  List<Map<String, dynamic>> _reservations = [];
  bool _isLoading = true;
  bool _isSavingNotes = false;
  bool _isInfoExpanded = true;
  final TextEditingController _notesController = TextEditingController();
  final TextEditingController _historySearchController =
      TextEditingController();
  bool _isAdmin = false;

  @override
  void initState() {
    super.initState();
    _client = widget.client;
    _isAdmin = AuthService().currentUser?.isAdmin ?? false;
    loadFullData();
    _loadExpansionPreference();
  }

  Future<void> _loadExpansionPreference() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _isInfoExpanded = prefs.getBool('client_profile_info_expanded') ?? true;
      });
    }
  }

  @override
  void dispose() {
    _notesController.dispose();
    _historySearchController.dispose();
    super.dispose();
  }

  Future<void> loadFullData() async {
    final clientId = widget.client['clientId'];
    if (clientId == null) return;

    setState(() => _isLoading = true);
    try {
      final clientData = await MySQLDirectService().query(
          "SELECT * FROM clients WHERE clientId = :id", {'id': clientId});
      final deviceData = await MySQLDirectService().query(
          "SELECT * FROM devices WHERE clientId = :id ORDER BY createdAt DESC",
          {'id': clientId});
      final orderData = await MySQLDirectService().query(
          "SELECT * FROM orders WHERE clientId = :id ORDER BY createdAt DESC",
          {'id': clientId});
      final reservationData = await MySQLDirectService().query(
          "SELECT * FROM reservations WHERE clientId = :id ORDER BY appointmentDate DESC",
          {'id': clientId});

      if (_isAdmin) {
        await MySQLDirectService().query(
            "SELECT userId, firstName, lastName FROM users WHERE role = 'technician' OR role = 'admin'");
      }

      if (mounted) {
        setState(() {
          if (clientData.isNotEmpty) _client = clientData.first;
          _devices = deviceData; // Ensure devices are loaded
          _orders = orderData;
          _reservations = reservationData;
          _notesController.text = _client?['notes'] ?? "";
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("Error loading profile: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> saveNotes() async {
    setState(() => _isSavingNotes = true);
    try {
      await MySQLDirectService().execute(
          "UPDATE clients SET notes = :notes WHERE clientId = :id",
          {'notes': _notesController.text, 'id': widget.client['clientId']});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Perfil actualizado con éxito")));
        Navigator.pop(context, true);
      }
    } catch (e) {
      debugPrint("Error saving notes: $e");
    } finally {
      if (mounted) setState(() => _isSavingNotes = false);
    }
  }

  Future<void> newReservation() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => ReservationScreen(
        initialData: {
          'clientId': widget.client['clientId'],
          'clientName':
              "${_client?['firstName'] ?? ''} ${_client?['lastName'] ?? ''}",
          'telephone': _client?['primaryPhone'],
          'alternatePhone': _client?['alternatePhone'],
          'email': _client?['email'],
        },
      ),
    );
    if (result == true) loadFullData();
  }

  Future<void> printOrder(Map<String, dynamic> order) async {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
          content: Text(
              "Generando ticket para orden ${order['orderNumber'] ?? order['orderId']}...")),
    );
  }

  Future<void> addDevice() async {
    final result = await showDialog(
      context: context,
      builder: (context) =>
          DeviceFormModal(clientId: widget.client['clientId']!),
    );
    if (result == true) loadFullData();
  }

  Future<void> editDevice(dynamic device) async {
    final result = await showDialog(
      context: context,
      builder: (context) => DeviceFormModal(
        clientId: widget.client['clientId']!,
        device: device,
      ),
    );
    if (result == true) loadFullData();
  }

  void startOrder(dynamic device) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => NewOrderStepper(
          initialClientData: {
            'clientId': _client?['clientId'],
            'firstName': _client?['firstName'],
            'lastName': _client?['lastName'],
            'phoneNumber': _client?['primaryPhone'],
            'email': _client?['email'],
            'deviceId': device['deviceId'],
            'brand': device['brand'],
            'model': device['model'],
            'serial': device['serialNumber'],
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading || _client == null) {
      return const Dialog(
          child: SizedBox(
              height: 300, child: Center(child: CircularProgressIndicator())));
    }

    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;
    final String clientFullName =
        "${_client!['firstName']} ${_client!['lastName']}";
    final String initials = _client!['firstName']?[0]?.toUpperCase() ?? '?';

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: Container(
        width: 700,
        color: colorScheme.surfaceContainerLowest,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Header - Estilo limpio sincronizado con OrderDetailsModal
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: colorScheme.surface,
                border: Border(bottom: BorderSide(color: theme.dividerColor)),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: colorScheme.primary.withValues(alpha: 0.1),
                    child: Text(
                      initials,
                      style: TextStyle(
                          fontSize: 20,
                          color: colorScheme.primary,
                          fontWeight: FontWeight.bold),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(clientFullName,
                            style: textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.bold)),
                        const SizedBox(height: 2),
                        Text("ID: ${_client!['clientId']}",
                            style: textTheme.labelSmall?.copyWith(
                                color: colorScheme.onSurfaceVariant)),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(
                        _isInfoExpanded
                            ? Icons.keyboard_arrow_up
                            : Icons.keyboard_arrow_down,
                        color: colorScheme.onSurfaceVariant),
                    onPressed: () async {
                      setState(() => _isInfoExpanded = !_isInfoExpanded);
                      final prefs = await SharedPreferences.getInstance();
                      await prefs.setBool(
                          'client_profile_info_expanded', _isInfoExpanded);
                    },
                    tooltip: "Alternar detalles",
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 300),
              child: _isInfoExpanded
                  ? Padding(
                      padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                      child: Card(
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16)),
                        elevation: 0,
                        margin: EdgeInsets.zero,
                        child: Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text('Información del cliente',
                                  style: textTheme.titleLarge
                                      ?.copyWith(fontWeight: FontWeight.bold)),
                              const SizedBox(height: 20),
                              Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        buildDetailRow(
                                            Icons.email_outlined,
                                            'Correo electrónico',
                                            _client!['email'] ??
                                                'No especificado'),
                                        const SizedBox(height: 16),
                                        buildDetailRow(
                                            Icons.location_on_outlined,
                                            'Dirección',
                                            _client!['address'] ??
                                                'No especificada'),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 24),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        buildDetailRow(
                                            Icons.phone_outlined,
                                            'Teléfono Principal',
                                            _client!['primaryPhone'] ??
                                                'No especificado'),
                                        const SizedBox(height: 16),
                                        buildDetailRow(
                                            Icons.phone_android_outlined,
                                            'Teléfono Alternativo',
                                            _client!['alternatePhone'] ??
                                                'No especificado'),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 24),
                              Align(
                                alignment: Alignment.centerRight,
                                child: OutlinedButton.icon(
                                  style: OutlinedButton.styleFrom(
                                    side:
                                        BorderSide(color: colorScheme.primary),
                                    foregroundColor: colorScheme.primary,
                                  ),
                                  onPressed: () async {
                                    final result = await showDialog(
                                      context: context,
                                      builder: (context) =>
                                          ClientFormModal(client: _client!),
                                    );
                                    if (result == true) loadFullData();
                                  },
                                  icon: const Icon(Icons.edit_outlined),
                                  label: const Text('Editar información'),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 0),
              child: Card(
                color: colorScheme.surface,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16)),
                elevation: 0,
                margin: EdgeInsets.zero,
                child: DefaultTabController(
                  length: 4,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 16),
                        child: TabBar(
                          isScrollable: false,
                          tabAlignment: TabAlignment.center,
                          indicatorColor: colorScheme.primary,
                          labelColor: colorScheme.primary,
                          unselectedLabelColor: colorScheme.onSurfaceVariant,
                          labelStyle: textTheme.labelLarge
                              ?.copyWith(fontWeight: FontWeight.bold),
                          tabs: const [
                            Tab(text: 'Productos'),
                            Tab(text: 'Órdenes'),
                            Tab(text: 'Reservas'),
                            Tab(text: 'Notas'),
                          ],
                        ),
                      ),
                      Divider(height: 1, color: theme.dividerColor),
                      SizedBox(
                        height: 420,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 20, vertical: 16),
                          child: TabBarView(
                            children: [
                              buildProductsTab(),
                              buildOrdersTab(),
                              buildReservationsTab(),
                              buildNotesTab(),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget buildProductsTab() {
    final theme = Theme.of(context);
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_devices.isEmpty) {
      return Center(
        child: Text('No hay productos registrados para este cliente.',
            style: TextStyle(color: theme.colorScheme.onSurfaceVariant)),
      );
    }

    return SingleChildScrollView(
      // Changed to devices tab
      child: Wrap(
        spacing: 16,
        runSpacing: 16,
        children: _devices.map((device) {
          final deviceName = device['deviceType'] ?? 'Dispositivo';
          final brandModel =
              "${device['brand'] ?? ''} ${device['model'] ?? ''}".trim();
          final serial = device['serialNumber'] ?? 'N/A';

          return SizedBox(
            width: 240,
            height: 180,
            child: Card(
              elevation: 0,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: theme.dividerColor)),
              child: Padding(
                padding: const EdgeInsets.all(18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(deviceName,
                        style: theme.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text(brandModel.isEmpty ? 'Sin marca/modelo' : brandModel,
                        style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant)),
                    const SizedBox(height: 8),
                    Text("S/N: $serial",
                        style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant)),
                    const Spacer(),
                    Align(
                      alignment: Alignment.bottomRight,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.end,
                        children: [
                          IconButton(
                            icon: Icon(Icons.edit_outlined,
                                size: 20, color: theme.colorScheme.primary),
                            onPressed: () => editDevice(device),
                            tooltip: 'Editar dispositivo',
                          ),
                          IconButton(
                            icon: Icon(Icons.add_shopping_cart,
                                size: 20, color: theme.colorScheme.primary),
                            onPressed: () => startOrder(device),
                            tooltip: 'Iniciar nueva orden',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget buildOrdersTab() {
    // Renamed from buildHistoryTab
    final theme = Theme.of(context);
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_orders.isEmpty) {
      return Center(
        child: Text('No hay órdenes registradas para este cliente.',
            style: TextStyle(color: theme.colorScheme.onSurfaceVariant)),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.only(top: 20),
      itemCount: _orders.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final order = _orders[index];
        final dateStr = order['createdAt'] != null
            ? DateFormat('dd MMM, yyyy')
                .format(DateTime.parse(order['createdAt'].toString()))
            : 'N/A';
        final status = order['status']?.toString().toUpperCase() ?? 'PENDIENTE';
        return Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: theme.dividerColor)),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor:
                      theme.colorScheme.primary.withValues(alpha: 0.12),
                  child: Icon(Icons.build_outlined,
                      color: theme.colorScheme.primary),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(order['deviceName'] ?? 'Dispositivo Desconocido',
                          style: theme.textTheme.bodyLarge
                              ?.copyWith(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 6),
                      Text(
                          'Orden #${order['orderNumber'] ?? order['orderId']} · $status',
                          style: theme.textTheme.bodySmall?.copyWith(
                              color: theme.colorScheme.onSurfaceVariant)),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(dateStr,
                        style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant)),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        status,
                        style: theme.textTheme.labelSmall?.copyWith(
                            color: theme.colorScheme.primary,
                            fontWeight: FontWeight.bold),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget buildReservationsTab() {
    final theme = Theme.of(context);
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_reservations.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('No hay reservas registradas para este cliente.',
                style: TextStyle(color: theme.colorScheme.onSurfaceVariant)),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: newReservation,
              icon: const Icon(Icons.add),
              label: const Text('NUEVA RESERVA'),
              style: FilledButton.styleFrom(
                  backgroundColor: theme.colorScheme.primary,
                  foregroundColor: theme.colorScheme.onPrimary),
            ),
          ],
        ),
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.only(top: 20),
      itemCount: _reservations.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (context, index) {
        final reservation = _reservations[index];
        final dateStr = reservation['appointmentDate'] != null
            ? DateFormat('dd MMM, yyyy').format(
                DateTime.parse(reservation['appointmentDate'].toString()))
            : 'N/A';
        final timeStr = reservation['appointmentTime'] != null
            ? DateFormat('HH:mm').format(DateTime.parse(
                '2000-01-01 ${reservation['appointmentTime'].toString()}'))
            : 'N/A';
        final status =
            reservation['status']?.toString().toUpperCase() ?? 'PENDIENTE';

        IconData typeIcon = Icons.build_outlined;
        if (reservation['type_pickup'] == 1) typeIcon = Icons.delivery_dining;

        IconData methodIcon = Icons.store_outlined;
        if (reservation['method_inhome'] == 1) methodIcon = Icons.home_outlined;

        return Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: theme.dividerColor)),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 24,
                  backgroundColor:
                      theme.colorScheme.primary.withValues(alpha: 0.12),
                  child: Icon(typeIcon, color: theme.colorScheme.primary),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('$dateStr $timeStr',
                          style: theme.textTheme.bodyLarge
                              ?.copyWith(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(methodIcon,
                              size: 16,
                              color: theme.colorScheme.onSurfaceVariant),
                          const SizedBox(width: 4),
                          Text(status,
                              style: theme.textTheme.bodySmall?.copyWith(
                                  color: theme.colorScheme.onSurfaceVariant)),
                        ],
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.edit_outlined,
                      size: 20, color: theme.colorScheme.primary),
                  onPressed: () async {
                    final result = await showDialog<bool>(
                      context: context,
                      builder: (ctx) =>
                          ReservationScreen(initialData: reservation),
                    );
                    if (result == true) loadFullData();
                  },
                  tooltip: 'Editar reserva',
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget buildNotesTab() {
    final theme = Theme.of(context);
    return Column(
      children: [
        Expanded(
          child: TextField(
            controller: _notesController,
            maxLines: null, // Allow unlimited lines
            expands: true, // Make it expand to fill available space
            textAlignVertical: TextAlignVertical.top,
            decoration: InputDecoration(
              hintText: "Escribe notas importantes sobre el cliente aquí...",
              border: OutlineInputBorder(
                  borderSide: BorderSide(color: theme.dividerColor)),
              alignLabelWithHint: true,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Align(
          alignment: Alignment.bottomRight,
          child: FilledButton.icon(
            onPressed: _isSavingNotes ? null : saveNotes,
            icon: _isSavingNotes
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white))
                : Icon(Icons.save_outlined, color: theme.colorScheme.onPrimary),
            label: Text(_isSavingNotes ? 'Guardando...' : 'Guardar Notas'),
            style: FilledButton.styleFrom(
                backgroundColor: theme.colorScheme.primary,
                foregroundColor: theme.colorScheme.onPrimary),
          ),
        ),
      ],
    );
  }

  Widget buildDetailRow(IconData icon, String label, String value) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(icon, color: theme.colorScheme.primary, size: 20),
        const SizedBox(width: 16),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label,
                style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.bold)),
            Text(value,
                style: theme.textTheme.bodyMedium
                    ?.copyWith(fontWeight: FontWeight.w500)),
          ],
        ),
      ],
    );
  }
}

class _PulsingDot extends StatefulWidget {
  const _PulsingDot();
  @override
  State<_PulsingDot> createState() => _PulsingDotState();
}

class _PulsingDotState extends State<_PulsingDot>
    with SingleTickerProviderStateMixin {
  late AnimationController controller;
  @override
  void initState() {
    super.initState();
    controller = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 800))
      ..repeat(reverse: true);
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return FadeTransition(
      opacity: controller,
      child: Container(
        width: 7,
        height: 7,
        decoration: BoxDecoration(
          color: theme.colorScheme.error,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
                color: theme.colorScheme.error.withValues(alpha: 0.5),
                blurRadius: 4,
                spreadRadius: 1),
          ],
        ),
      ),
    );
  }
}
