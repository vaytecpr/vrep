import 'package:material_ui/material_ui.dart';
import 'package:repsystem/pos/pos_service.dart';
import 'package:repsystem/pos/pos_receipt_dialog.dart';

class POSCheckoutScreen extends StatefulWidget {
  final List<Map<String, dynamic>> cartItems;
  final double subtotal;
  final Map<String, dynamic>? selectedClient;
  final double clientBalance;

  const POSCheckoutScreen({
    super.key,
    required this.cartItems,
    required this.subtotal,
    this.selectedClient,
    this.clientBalance = 0.0,
  });

  @override
  State<POSCheckoutScreen> createState() => _POSCheckoutScreenState();
}

class _POSCheckoutScreenState extends State<POSCheckoutScreen> {
  final POSService _posService = POSService();
  final TextEditingController _discountController = TextEditingController();
  final TextEditingController _cashReceivedController = TextEditingController();

  String _paymentMethod = 'cash';
  bool _useBalance = false;
  bool _isProcessing = false;

  double get _discount {
    return double.tryParse(_discountController.text) ?? 0.0;
  }

  double get _total {
    final total = widget.subtotal - _discount;
    return total < 0 ? 0 : total;
  }

  double get _balanceToUse {
    if (!_useBalance || widget.selectedClient == null) return 0;
    return widget.clientBalance >= _total ? _total : widget.clientBalance;
  }

  double get _remainingAfterBalance {
    return _total - _balanceToUse;
  }

  double get _cashReceived {
    return double.tryParse(_cashReceivedController.text) ?? 0.0;
  }

  double get _change {
    if (_paymentMethod != 'cash') return 0;
    final received = _cashReceived;
    final toPay = _remainingAfterBalance;
    return received >= toPay ? received - toPay : 0;
  }

  @override
  void dispose() {
    _discountController.dispose();
    _cashReceivedController.dispose();
    super.dispose();
  }

  Future<void> _processPayment() async {
    if (_isProcessing) return;
    if (widget.cartItems.isEmpty) return;

    // Validar que si es efectivo, haya monto suficiente
    if (_paymentMethod == 'cash' &&
        _cashReceived < _remainingAfterBalance &&
        !_useBalance) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('El monto recibido es menor al total')),
      );
      return;
    }

    setState(() => _isProcessing = true);

    try {
      final actualPaymentMethod = _useBalance && _remainingAfterBalance <= 0
          ? 'balance'
          : _paymentMethod;

      final saleId = await _posService.createSale(
        clientId: widget.selectedClient?['clientId'],
        clientName: widget.selectedClient != null
            ? '${widget.selectedClient!['firstName']} ${widget.selectedClient!['lastName']}'
            : null,
        items: widget.cartItems,
        subtotal: widget.subtotal,
        discount: _discount,
        total: _total,
        paymentMethod: actualPaymentMethod,
        useBalance: _useBalance,
      );

      if (mounted && saleId != null) {
        // Mostrar recibo
        await showDialog(
          context: context,
          barrierDismissible: false,
          builder: (_) => POSReceiptDialog(
            saleId: int.tryParse(saleId) ?? 0,
            isTopUp: false,
          ),
        );

        if (mounted) {
          Navigator.pop(context); // Volver al POS
        }
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Error al procesar la venta')),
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
        title: const Text('Checkout'),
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
            constraints: const BoxConstraints(maxWidth: 600),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Resumen del carrito
                _buildSectionCard(
                  title: 'Resumen de Venta',
                  icon: Icons.receipt_long,
                  child: Column(
                    children: [
                      for (var item in widget.cartItems)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  '${item['name']} x${item['quantity']}',
                                  style: const TextStyle(fontSize: 14),
                                ),
                              ),
                              Text(
                                '\$${((item['price'] as double) * (item['quantity'] as int)).toStringAsFixed(2)}',
                                style: const TextStyle(
                                    fontWeight: FontWeight.w500),
                              ),
                            ],
                          ),
                        ),
                      const Divider(),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Subtotal',
                              style: TextStyle(
                                  fontSize: 14, color: Color(0xFF6B7280))),
                          Text('\$${widget.subtotal.toStringAsFixed(2)}',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w500)),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Cliente
                if (widget.selectedClient != null)
                  _buildSectionCard(
                    title: 'Cliente',
                    icon: Icons.person,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${widget.selectedClient!['firstName']} ${widget.selectedClient!['lastName']}',
                          style: const TextStyle(
                              fontSize: 15, fontWeight: FontWeight.w500),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Saldo disponible: \$${widget.clientBalance.toStringAsFixed(2)}',
                          style: TextStyle(
                            fontSize: 13,
                            color: widget.clientBalance > 0
                                ? const Color(0xFF059669)
                                : const Color(0xFF9E9E9E),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 16),

                // Descuento
                _buildSectionCard(
                  title: 'Descuento',
                  icon: Icons.discount,
                  child: TextField(
                    controller: _discountController,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      hintText: '0.00',
                      prefixText: '\$ ',
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ),
                const SizedBox(height: 16),

                // Usar saldo prepago
                if (widget.selectedClient != null && widget.clientBalance > 0)
                  _buildSectionCard(
                    title: 'Pago con Saldo Prepago',
                    icon: Icons.account_balance_wallet,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SwitchListTile(
                          title: const Text('Usar saldo disponible'),
                          subtitle: Text(
                              '\$${widget.clientBalance.toStringAsFixed(2)} disponible'),
                          value: _useBalance,
                          activeThumbColor: const Color(0xFF059669),
                          contentPadding: EdgeInsets.zero,
                          onChanged: (val) {
                            setState(() => _useBalance = val);
                            if (val && _remainingAfterBalance <= 0) {
                              _paymentMethod = 'balance';
                            }
                          },
                        ),
                        if (_useBalance && _remainingAfterBalance > 0)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              'Restante por pagar: \$${_remainingAfterBalance.toStringAsFixed(2)}',
                              style: const TextStyle(
                                  color: Color(0xFFEF4444), fontSize: 13),
                            ),
                          ),
                      ],
                    ),
                  ),
                const SizedBox(height: 16),

                // Método de pago
                if (!_useBalance || _remainingAfterBalance > 0)
                  _buildSectionCard(
                    title: 'Método de Pago',
                    icon: Icons.payment,
                    child: Column(
                      children: [
                        _buildPaymentOption('cash', 'Efectivo', Icons.money),
                        _buildPaymentOption(
                            'card', 'Tarjeta', Icons.credit_card),
                        _buildPaymentOption(
                            'transfer', 'Transferencia', Icons.account_balance),
                        if (_useBalance)
                          _buildPaymentOption('balance', 'Saldo Prepago',
                              Icons.account_balance_wallet),
                        // Si es efectivo, mostrar campo de monto recibido
                        if (_paymentMethod == 'cash')
                          Padding(
                            padding: const EdgeInsets.only(top: 12),
                            child: TextField(
                              controller: _cashReceivedController,
                              keyboardType: TextInputType.number,
                              decoration: InputDecoration(
                                hintText: 'Monto recibido',
                                prefixText: '\$ ',
                                border: OutlineInputBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 10),
                              ),
                              onChanged: (_) => setState(() {}),
                            ),
                          ),
                        // Mostrar cambio si aplica
                        if (_paymentMethod == 'cash' &&
                            _cashReceived > 0 &&
                            _cashReceived >= _remainingAfterBalance)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('Cambio:',
                                    style: TextStyle(
                                        fontSize: 14,
                                        color: Color(0xFF059669))),
                                Text(
                                  '\$${_change.toStringAsFixed(2)}',
                                  style: const TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF059669),
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                const SizedBox(height: 24),

                // Total y botón
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.08),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Total a Pagar:',
                              style: TextStyle(
                                  fontSize: 18, fontWeight: FontWeight.bold)),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '\$${_total.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF059669),
                                ),
                              ),
                              if (_useBalance && _balanceToUse > 0)
                                Text(
                                  '(\$${_balanceToUse.toStringAsFixed(2)} de saldo)',
                                  style: const TextStyle(
                                      fontSize: 12, color: Color(0xFF6B7280)),
                                ),
                            ],
                          ),
                        ],
                      ),
                      const SizedBox(height: 20),
                      SizedBox(
                        width: double.infinity,
                        height: 56,
                        child: ElevatedButton.icon(
                          onPressed: _isProcessing ? null : _processPayment,
                          icon: _isProcessing
                              ? const SizedBox(
                                  width: 20,
                                  height: 20,
                                  child: CircularProgressIndicator(
                                      strokeWidth: 2, color: Colors.white),
                                )
                              : const Icon(Icons.check_circle),
                          label: Text(
                            _isProcessing ? 'Procesando...' : 'Confirmar Pago',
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
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSectionCard({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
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
          Row(
            children: [
              Icon(icon, size: 18, color: const Color(0xFF6366F1)),
              const SizedBox(width: 8),
              Text(title,
                  style: const TextStyle(
                      fontSize: 15, fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget _buildPaymentOption(String value, String label, IconData icon) {
    final isSelected = _paymentMethod == value;
    return RadioListTile<String>(
      title: Row(
        children: [
          Icon(icon,
              size: 20,
              color: isSelected
                  ? const Color(0xFF059669)
                  : const Color(0xFF6B7280)),
          const SizedBox(width: 8),
          Text(label),
        ],
      ),
      value: value,
      groupValue: _paymentMethod,
      activeColor: const Color(0xFF059669),
      contentPadding: EdgeInsets.zero,
      onChanged: (val) {
        if (val != null) setState(() => _paymentMethod = val);
      },
    );
  }
}
