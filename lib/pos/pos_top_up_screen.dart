import 'package:material_ui/material_ui.dart';
import 'package:repsystem/pos/pos_service.dart';
import 'package:repsystem/pos/pos_receipt_dialog.dart';

class POSTopUpScreen extends StatefulWidget {
  const POSTopUpScreen({super.key});

  @override
  State<POSTopUpScreen> createState() => _POSTopUpScreenState();
}

class _POSTopUpScreenState extends State<POSTopUpScreen> {
  final POSService _posService = POSService();
  final TextEditingController _amountController = TextEditingController();
  final TextEditingController _referenceController = TextEditingController();

  Map<String, dynamic>? _selectedClient;
  String _paymentMethod = 'cash';
  bool _isProcessing = false;

  @override
  void dispose() {
    _amountController.dispose();
    _referenceController.dispose();
    super.dispose();
  }

  Future<void> _selectClient() async {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (ctx) => _TopUpClientSearchDialog(posService: _posService),
    );
    if (result != null) {
      setState(() => _selectedClient = result);
    }
  }

  void _clearClient() {
    setState(() => _selectedClient = null);
  }

  Future<void> _processTopUp() async {
    if (_selectedClient == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Seleccione un cliente')),
      );
      return;
    }

    final amount = double.tryParse(_amountController.text);
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Ingrese un monto válido')),
      );
      return;
    }

    setState(() => _isProcessing = true);

    try {
      final clientName =
          '${_selectedClient!['firstName']} ${_selectedClient!['lastName']}';
      final success = await _posService.topUpBalance(
        clientId: _selectedClient!['clientId'],
        clientName: clientName,
        amount: amount,
        paymentMethod: _paymentMethod,
        reference: _referenceController.text.trim().isEmpty
            ? null
            : _referenceController.text.trim(),
      );

      if (mounted && success) {
        // Mostrar recibo de recarga
        await showDialog(
          context: context,
          barrierDismissible: false,
          builder: (_) => const POSReceiptDialog(
            saleId: 0, // No tenemos el ID exacto, se muestra el último
            isTopUp: true,
          ),
        );

        if (mounted) {
          Navigator.pop(context);
        }
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error al procesar la recarga')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isProcessing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F2F5),
      appBar: AppBar(
        title: const Text('Recarga de Saldo'),
        backgroundColor: Colors.white,
        elevation: 1,
        iconTheme: const IconThemeData(color: Colors.black87),
        titleTextStyle: const TextStyle(
            color: Colors.black87, fontSize: 20, fontWeight: FontWeight.bold),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 500),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Selección de cliente
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.person,
                              size: 18, color: Color(0xFF6366F1)),
                          SizedBox(width: 8),
                          Text('Cliente',
                              style: TextStyle(
                                  fontSize: 15, fontWeight: FontWeight.bold)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      if (_selectedClient == null)
                        SizedBox(
                          width: double.infinity,
                          child: OutlinedButton.icon(
                            onPressed: _selectClient,
                            icon: const Icon(Icons.person_search),
                            label: const Text('Buscar Cliente'),
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8)),
                            ),
                          ),
                        )
                      else
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF0FDF4),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                                color: const Color(0xFF059669)
                                    .withValues(alpha: 0.3)),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${_selectedClient!['firstName']} ${_selectedClient!['lastName']}',
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          fontSize: 15),
                                    ),
                                    Text(
                                      _selectedClient!['primaryPhone']
                                              ?.toString() ??
                                          '',
                                      style: const TextStyle(
                                          color: Color(0xFF6B7280),
                                          fontSize: 13),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.close,
                                    size: 20, color: Color(0xFFEF4444)),
                                onPressed: _clearClient,
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Monto
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.attach_money,
                              size: 18, color: Color(0xFF6366F1)),
                          SizedBox(width: 8),
                          Text('Monto a Recargar',
                              style: TextStyle(
                                  fontSize: 15, fontWeight: FontWeight.bold)),
                        ],
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _amountController,
                        keyboardType: TextInputType.number,
                        decoration: InputDecoration(
                          hintText: '0.00',
                          prefixText: '\$ ',
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 14),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Método de pago
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.payment,
                              size: 18, color: Color(0xFF6366F1)),
                          SizedBox(width: 8),
                          Text('Método de Pago',
                              style: TextStyle(
                                  fontSize: 15, fontWeight: FontWeight.bold)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      RadioListTile<String>(
                        title: const Row(
                          children: [
                            Icon(Icons.money,
                                size: 20, color: Color(0xFF6B7280)),
                            SizedBox(width: 8),
                            Text('Efectivo'),
                          ],
                        ),
                        value: 'cash',
                        // ignore: deprecated_member_use
                        groupValue: _paymentMethod,
                        activeColor: const Color(0xFF059669),
                        contentPadding: EdgeInsets.zero,
                        onChanged: (v) => setState(() => _paymentMethod = v!),
                      ),
                      RadioListTile<String>(
                        title: const Row(
                          children: [
                            Icon(Icons.credit_card,
                                size: 20, color: Color(0xFF6B7280)),
                            SizedBox(width: 8),
                            Text('Tarjeta'),
                          ],
                        ),
                        value: 'card',
                        groupValue: _paymentMethod,
                        activeColor: const Color(0xFF059669),
                        contentPadding: EdgeInsets.zero,
                        onChanged: (v) => setState(() => _paymentMethod = v!),
                      ),
                      RadioListTile<String>(
                        title: const Row(
                          children: [
                            Icon(Icons.account_balance,
                                size: 20, color: Color(0xFF6B7280)),
                            SizedBox(width: 8),
                            Text('Transferencia'),
                          ],
                        ),
                        value: 'transfer',
                        groupValue: _paymentMethod,
                        activeColor: const Color(0xFF059669),
                        contentPadding: EdgeInsets.zero,
                        onChanged: (v) => setState(() => _paymentMethod = v!),
                      ),
                      if (_paymentMethod == 'transfer')
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: TextField(
                            controller: _referenceController,
                            decoration: InputDecoration(
                              hintText: 'Referencia de transferencia',
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(8),
                              ),
                              contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 10),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Botón procesar
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton.icon(
                    onPressed: _isProcessing ? null : _processTopUp,
                    icon: _isProcessing
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white),
                          )
                        : const Icon(Icons.wallet_giftcard),
                    label: Text(
                      _isProcessing ? 'Procesando...' : 'Procesar Recarga',
                      style: const TextStyle(fontSize: 18),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF059669),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// DIÁLOGO DE BÚSQUEDA DE CLIENTES PARA RECARGAS
// ============================================================
class _TopUpClientSearchDialog extends StatefulWidget {
  final POSService posService;
  const _TopUpClientSearchDialog({required this.posService});

  @override
  State<_TopUpClientSearchDialog> createState() =>
      _TopUpClientSearchDialogState();
}

class _TopUpClientSearchDialogState extends State<_TopUpClientSearchDialog> {
  final TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _results = [];
  bool _isSearching = false;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _search(String query) async {
    if (query.isEmpty) {
      setState(() => _results = []);
      return;
    }
    setState(() => _isSearching = true);
    final results = await widget.posService.searchClients(query);
    if (mounted) {
      setState(() {
        _results = results;
        _isSearching = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: 400,
        constraints: const BoxConstraints(maxHeight: 500),
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                const Icon(Icons.person_search, color: Color(0xFF6366F1)),
                const SizedBox(width: 8),
                const Text('Buscar Cliente',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Buscar por nombre, teléfono o email...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide.none,
                ),
                filled: true,
                fillColor: const Color(0xFFF0F2F5),
              ),
              onChanged: _search,
            ),
            const SizedBox(height: 12),
            Expanded(
              child: _isSearching
                  ? const Center(child: CircularProgressIndicator())
                  : _results.isEmpty
                      ? const Center(
                          child: Text('No se encontraron clientes',
                              style: TextStyle(color: Color(0xFF9E9E9E))))
                      : ListView.builder(
                          itemCount: _results.length,
                          itemBuilder: (context, index) {
                            final client = _results[index];
                            return ListTile(
                              dense: true,
                              leading: CircleAvatar(
                                backgroundColor: const Color(0xFFEEF2FF),
                                child: Text(
                                  '${(client['firstName']?.toString() ?? '?')[0]}${(client['lastName']?.toString() ?? '?')[0]}',
                                  style: const TextStyle(
                                      color: Color(0xFF6366F1),
                                      fontWeight: FontWeight.bold),
                                ),
                              ),
                              title: Text(
                                  '${client['firstName']} ${client['lastName']}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w500)),
                              subtitle: Text(
                                  client['primaryPhone']?.toString() ?? ''),
                              onTap: () => Navigator.pop(context, client),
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
