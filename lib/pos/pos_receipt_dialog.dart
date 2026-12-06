import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:repsystem/pos/pos_service.dart';
import 'package:repsystem/pos/pos_receipt_service.dart';

class POSReceiptDialog extends StatefulWidget {
  final int saleId;
  final bool isTopUp;

  const POSReceiptDialog({
    super.key,
    required this.saleId,
    this.isTopUp = false,
  });

  @override
  State<POSReceiptDialog> createState() => _POSReceiptDialogState();
}

class _POSReceiptDialogState extends State<POSReceiptDialog> {
  final POSService _posService = POSService();
  Map<String, dynamic>? _saleData;
  List<Map<String, dynamic>> _saleItems = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      if (widget.isTopUp) {
        // Cargar datos de recarga
        final history = await _posService.getTopUpHistory();
        if (history.isNotEmpty) {
          _saleData = history.firstWhere(
            (h) => h['topUpId'] == widget.saleId,
            orElse: () => history.first,
          );
        }
      } else {
        // Cargar venta
        final sales = await _posService.getSales();
        if (sales.isNotEmpty) {
          _saleData = sales.firstWhere(
            (s) => s['saleId'] == widget.saleId,
            orElse: () => sales.first,
          );
        }
        _saleItems = await _posService.getSaleItems(widget.saleId);
      }
    } catch (e) {
      debugPrint("Error loading receipt data: $e");
    }
    if (mounted) setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isWide = screenWidth > 500;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Container(
        width: isWide ? 380 : screenWidth * 0.9,
        constraints: const BoxConstraints(maxHeight: 700),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Encabezado
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: const BoxDecoration(
                color: Color(0xFF059669),
                borderRadius: BorderRadius.only(
                  topLeft: Radius.circular(12),
                  topRight: Radius.circular(12),
                ),
              ),
              child: Row(
                children: [
                  const Icon(Icons.check_circle, color: Colors.white, size: 24),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Pago Exitoso',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold),
                    ),
                  ),
                  IconButton(
                    icon:
                        const Icon(Icons.print, color: Colors.white, size: 20),
                    tooltip: 'Imprimir',
                    onPressed: _printReceipt,
                  ),
                ],
              ),
            ),
            // Contenido del recibo
            Expanded(
              child: _isLoading
                  ? const Center(child: CircularProgressIndicator())
                  : SingleChildScrollView(
                      padding: const EdgeInsets.all(16),
                      child: _buildReceiptContent(),
                    ),
            ),
            // Botón cerrar
            Container(
              padding: const EdgeInsets.all(12),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF059669),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                  ),
                  child: const Text('Cerrar Recibo'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReceiptContent() {
    if (_saleData == null) {
      return const Text('No se pudo cargar el recibo');
    }

    final receiptLines =
        widget.isTopUp ? _buildTopUpReceiptLines() : _buildSaleReceiptLines();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: receiptLines.map((line) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 1),
          child: Row(
            children: [
              if (line.align == 'center')
                Expanded(
                  child: Text(
                    line.left,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontWeight:
                          line.bold ? FontWeight.bold : FontWeight.normal,
                      fontSize: line.doubleHeight ? 18 : 12,
                      fontFamily: 'monospace',
                    ),
                  ),
                )
              else ...[
                Expanded(
                  child: Text(
                    line.left,
                    style: TextStyle(
                      fontWeight:
                          line.bold ? FontWeight.bold : FontWeight.normal,
                      fontSize: line.doubleHeight ? 18 : 12,
                      fontFamily: 'monospace',
                    ),
                  ),
                ),
                if (line.right.isNotEmpty)
                  Text(
                    line.right,
                    style: TextStyle(
                      fontWeight:
                          line.bold ? FontWeight.bold : FontWeight.normal,
                      fontSize: line.doubleHeight ? 18 : 12,
                      fontFamily: 'monospace',
                    ),
                  ),
              ],
            ],
          ),
        );
      }).toList(),
    );
  }

  List<ReceiptLine> _buildSaleReceiptLines() {
    final data = _saleData!;
    final receiptNumber = data['receiptNumber']?.toString() ?? '';
    final date = data['createdAt']?.toString() ?? DateTime.now().toString();
    final clientName = data['clientName']?.toString();
    final clientLabel = data['firstName'] != null
        ? '${data['firstName']} ${data['lastName']}'
        : clientName;
    final total = double.tryParse(data['total'].toString()) ?? 0;
    final subtotal = double.tryParse(data['subtotal'].toString()) ?? total;
    final discount = double.tryParse(data['discount'].toString()) ?? 0;
    final paymentMethod = data['paymentMethod']?.toString() ?? '';

    return POSReceiptService.generateSaleReceipt(
      businessName: 'Vaytec RepSystem',
      businessAddress: 'San Juan, Puerto Rico',
      businessPhone: '255-5344',
      receiptNumber: receiptNumber,
      date: date,
      clientName: clientLabel,
      clientPhone: null,
      items: _saleItems.isNotEmpty
          ? _saleItems
          : [
              {'name': 'Producto', 'quantity': 1, 'price': total}
            ],
      subtotal: subtotal,
      discount: discount,
      total: total,
      paymentMethod: _paymentMethodLabel(paymentMethod),
      amountReceived: null,
      change: null,
    );
  }

  List<ReceiptLine> _buildTopUpReceiptLines() {
    final data = _saleData!;
    final receiptNumber = data['receiptNumber']?.toString() ?? '';
    final date = data['createdAt']?.toString() ?? DateTime.now().toString();
    final clientName = data['clientName']?.toString() ?? '';
    final amount = double.tryParse(data['amount'].toString()) ?? 0;
    final paymentMethod = data['paymentMethod']?.toString() ?? '';

    return POSReceiptService.generateTopUpReceipt(
      businessName: 'Vaytec RepSystem',
      businessAddress: 'San Juan, Puerto Rico',
      businessPhone: '255-5344',
      receiptNumber: receiptNumber,
      date: date,
      clientName: clientName,
      amount: amount,
      paymentMethod: _paymentMethodLabel(paymentMethod),
      newBalance: amount, // Se podría obtener de otra consulta
    );
  }

  String _paymentMethodLabel(String method) {
    switch (method) {
      case 'cash':
        return 'Efectivo';
      case 'card':
        return 'Tarjeta';
      case 'transfer':
        return 'Transferencia';
      case 'balance':
        return 'Saldo Prepago';
      default:
        return method;
    }
  }

  void _printReceipt() {
    // Por ahora copiar al portapapeles como texto
    if (_saleData == null) return;

    final buffer = StringBuffer();
    buffer.writeln('Vaytec RepSystem');
    buffer.writeln('San Juan, Puerto Rico');
    buffer.writeln('Tel: 255-5344');
    buffer.writeln('================================');
    buffer.writeln(widget.isTopUp ? "RECIBO DE RECARGA" : "RECIBO DE VENTA");
    buffer.writeln('================================');
    buffer.writeln('No. ${_saleData!['receiptNumber'] ?? ''}');
    buffer.writeln('Fecha: ${_saleData!['createdAt'] ?? ''}');
    if (_saleData!['clientName'] != null) {
      buffer.writeln('Cliente: ${_saleData!['clientName']}');
    }
    buffer.writeln('--------------------------------');
    buffer.writeln(
        'Total: \$${double.tryParse(_saleData!['total']?.toString() ?? '0')?.toStringAsFixed(2) ?? '0.00'}');
    buffer.writeln('================================');
    buffer.writeln('¡Gracias por su preferencia!');

    Clipboard.setData(ClipboardData(text: buffer.toString()));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Recibo copiado al portapapeles')),
    );
  }
}
