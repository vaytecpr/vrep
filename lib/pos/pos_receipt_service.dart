
class ReceiptLine {
  final String left;
  final String right;
  final bool bold;
  final bool doubleHeight;
  final String align; // 'left', 'center', 'right'

  ReceiptLine({
    this.left = '',
    this.right = '',
    this.bold = false,
    this.doubleHeight = false,
    this.align = 'left',
  });
}

class POSReceiptService {
  /// Genera el contenido de un recibo de venta como líneas de texto
  static List<ReceiptLine> generateSaleReceipt({
    required String businessName,
    required String? businessAddress,
    required String? businessPhone,
    required String receiptNumber,
    required String date,
    required String? clientName,
    required String? clientPhone,
    required List<Map<String, dynamic>> items,
    required double subtotal,
    required double discount,
    required double total,
    required String paymentMethod,
    required double? amountReceived,
    required double? change,
    double? balanceUsed,
  }) {
    final lines = <ReceiptLine>[];

    // Encabezado
    lines.add(ReceiptLine(left: businessName, bold: true, doubleHeight: true, align: 'center'));
    if (businessAddress != null && businessAddress.isNotEmpty) {
      lines.add(ReceiptLine(left: businessAddress, align: 'center'));
    }
    if (businessPhone != null && businessPhone.isNotEmpty) {
      lines.add(ReceiptLine(left: 'Tel: $businessPhone', align: 'center'));
    }
    lines.add(ReceiptLine(align: 'center'));
    lines.add(ReceiptLine(left: '================================', align: 'center'));
    lines.add(ReceiptLine(left: 'RECIBO DE VENTA', bold: true, align: 'center'));
    lines.add(ReceiptLine(left: '================================', align: 'center'));
    lines.add(ReceiptLine(left: 'No. $receiptNumber'));
    lines.add(ReceiptLine(left: 'Fecha: $date'));
    if (clientName != null && clientName.isNotEmpty) {
      lines.add(ReceiptLine(left: 'Cliente: $clientName'));
    }
    if (clientPhone != null && clientPhone.isNotEmpty) {
      lines.add(ReceiptLine(left: 'Tel: $clientPhone'));
    }
    lines.add(ReceiptLine(left: '--------------------------------', align: 'center'));

    // Encabezado de items
    lines.add(ReceiptLine(left: 'ARTÍCULO', right: 'TOTAL', bold: true));
    lines.add(ReceiptLine(left: '--------------------------------', align: 'center'));

    // Items
    for (var item in items) {
      final name = item['productName']?.toString() ?? item['name']?.toString() ?? '';
      final qty = double.tryParse(item['quantity'].toString()) ?? 1;
      final price = double.tryParse(item['price'].toString()) ?? 0;
      final itemTotal = qty * price;

      lines.add(ReceiptLine(left: name));
      lines.add(ReceiptLine(
        left: '  ${qty.toStringAsFixed(0)} x \$${price.toStringAsFixed(2)}',
        right: '\$${itemTotal.toStringAsFixed(2)}',
      ));
    }

    lines.add(ReceiptLine(left: '--------------------------------', align: 'center'));

    // Totales
    lines.add(ReceiptLine(left: 'Subtotal:', right: '\$${subtotal.toStringAsFixed(2)}'));
    if (discount > 0) {
      lines.add(ReceiptLine(left: 'Descuento:', right: '-\$${discount.toStringAsFixed(2)}'));
    }
    lines.add(ReceiptLine(left: 'TOTAL:', right: '\$${total.toStringAsFixed(2)}', bold: true));

    lines.add(ReceiptLine(left: '--------------------------------', align: 'center'));
    lines.add(ReceiptLine(left: 'Método de pago: $paymentMethod'));

    if (balanceUsed != null && balanceUsed > 0) {
      lines.add(ReceiptLine(left: 'Saldo usado:', right: '\$${balanceUsed.toStringAsFixed(2)}'));
    }

    if (amountReceived != null && amountReceived > 0 && paymentMethod.toLowerCase() == 'cash') {
      lines.add(ReceiptLine(left: 'Recibido:', right: '\$${amountReceived.toStringAsFixed(2)}'));
      if (change != null) {
        lines.add(ReceiptLine(left: 'Cambio:', right: '\$${change.toStringAsFixed(2)}'));
      }
    }

    lines.add(ReceiptLine(left: '================================', align: 'center'));
    lines.add(ReceiptLine(left: '¡Gracias por su preferencia!', bold: true, align: 'center'));
    lines.add(ReceiptLine(left: '================================', align: 'center'));

    return lines;
  }

  /// Genera recibo de recarga de saldo
  static List<ReceiptLine> generateTopUpReceipt({
    required String businessName,
    required String? businessAddress,
    required String? businessPhone,
    required String receiptNumber,
    required String date,
    required String clientName,
    required double amount,
    required String paymentMethod,
    required double newBalance,
  }) {
    final lines = <ReceiptLine>[];

    lines.add(ReceiptLine(left: businessName, bold: true, doubleHeight: true, align: 'center'));
    if (businessAddress != null && businessAddress.isNotEmpty) {
      lines.add(ReceiptLine(left: businessAddress, align: 'center'));
    }
    if (businessPhone != null && businessPhone.isNotEmpty) {
      lines.add(ReceiptLine(left: 'Tel: $businessPhone', align: 'center'));
    }
    lines.add(ReceiptLine(align: 'center'));
    lines.add(ReceiptLine(left: '================================', align: 'center'));
    lines.add(ReceiptLine(left: 'RECIBO DE RECARGA', bold: true, align: 'center'));
    lines.add(ReceiptLine(left: '================================', align: 'center'));
    lines.add(ReceiptLine(left: 'No. $receiptNumber'));
    lines.add(ReceiptLine(left: 'Fecha: $date'));
    lines.add(ReceiptLine(left: 'Cliente: $clientName'));
    lines.add(ReceiptLine(left: '--------------------------------', align: 'center'));
    lines.add(ReceiptLine(left: 'Monto Recargado:', right: '\$${amount.toStringAsFixed(2)}', bold: true));
    lines.add(ReceiptLine(left: 'Método de pago: $paymentMethod'));
    lines.add(ReceiptLine(left: 'Nuevo Saldo:', right: '\$${newBalance.toStringAsFixed(2)}'));
    lines.add(ReceiptLine(left: '================================', align: 'center'));
    lines.add(ReceiptLine(left: '¡Gracias por su recarga!', bold: true, align: 'center'));
    lines.add(ReceiptLine(left: '================================', align: 'center'));

    return lines;
  }
}