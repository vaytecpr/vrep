import 'package:material_ui/material_ui.dart';
import 'package:repsystem/pos/pos_service.dart';
import 'package:intl/intl.dart';

class POSHistoryScreen extends StatefulWidget {
  const POSHistoryScreen({super.key});

  @override
  State<POSHistoryScreen> createState() => _POSHistoryScreenState();
}

class _POSHistoryScreenState extends State<POSHistoryScreen>
    with SingleTickerProviderStateMixin {
  final POSService _posService = POSService();
  late TabController _tabController;

  List<Map<String, dynamic>> _sales = [];
  List<Map<String, dynamic>> _topUps = [];
  bool _isLoadingSales = true;
  bool _isLoadingTopUps = true;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _loadSales();
    _loadTopUps();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _loadSales() async {
    setState(() => _isLoadingSales = true);
    final sales = await _posService.getSales(limit: 100);
    if (mounted) {
      setState(() {
        _sales = sales;
        _isLoadingSales = false;
      });
    }
  }

  Future<void> _loadTopUps() async {
    setState(() => _isLoadingTopUps = true);
    final topUps = await _posService.getTopUpHistory(limit: 100);
    if (mounted) {
      setState(() {
        _topUps = topUps;
        _isLoadingTopUps = false;
      });
    }
  }

  String _formatDate(dynamic dateStr) {
    if (dateStr == null) return '';
    try {
      final date = DateTime.parse(dateStr.toString());
      return DateFormat('MMM dd, yyyy h:mm a').format(date);
    } catch (e) {
      return dateStr.toString();
    }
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F2F5),
      appBar: AppBar(
        title: const Text('Historial'),
        backgroundColor: Colors.white,
        elevation: 1,
        iconTheme: const IconThemeData(color: Colors.black87),
        titleTextStyle: const TextStyle(
            color: Colors.black87, fontSize: 20, fontWeight: FontWeight.bold),
        bottom: TabBar(
          controller: _tabController,
          labelColor: const Color(0xFF6366F1),
          unselectedLabelColor: const Color(0xFF9E9E9E),
          indicatorColor: const Color(0xFF6366F1),
          tabs: const [
            Tab(icon: Icon(Icons.receipt_long), text: 'Ventas'),
            Tab(icon: Icon(Icons.wallet_giftcard), text: 'Recargas'),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildSalesTab(),
          _buildTopUpsTab(),
        ],
      ),
    );
  }

  Widget _buildSalesTab() {
    if (_isLoadingSales) {
      return const Center(
          child: CircularProgressIndicator(color: Colors.indigo));
    }

    if (_sales.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.receipt_long_outlined,
                size: 64, color: Color(0xFFBDBDBD)),
            SizedBox(height: 16),
            Text('No hay ventas registradas',
                style: TextStyle(color: Color(0xFF9E9E9E), fontSize: 16)),
          ],
        ),
      );
    }

    // Calcular total del historial
    double totalAmount = 0;
    for (var sale in _sales) {
      totalAmount += double.tryParse(sale['total'].toString()) ?? 0;
    }

    return Column(
      children: [
        // Resumen
        Container(
          padding: const EdgeInsets.all(16),
          color: Colors.white,
          child: Row(
            children: [
              const Icon(Icons.receipt, color: Color(0xFF6366F1)),
              const SizedBox(width: 8),
              Text(
                '${_sales.length} ventas',
                style:
                    const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const Spacer(),
              Text(
                'Total: \$${totalAmount.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: Color(0xFF059669),
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        // Lista
        Expanded(
          child: RefreshIndicator(
            onRefresh: _loadSales,
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: _sales.length,
              itemBuilder: (context, index) {
                final sale = _sales[index];
                return _buildSaleCard(sale);
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSaleCard(Map<String, dynamic> sale) {
    final total = double.tryParse(sale['total'].toString()) ?? 0;
    final method = sale['paymentMethod']?.toString() ?? '';
    final clientName = sale['clientName']?.toString() ?? 'Venta Rápida';
    final clientFull = sale['firstName'] != null
        ? '${sale['firstName']} ${sale['lastName']}'
        : clientName;
    final invoiceNumber = sale['invoiceNumber']?.toString() ?? '';

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFEEF2FF),
                borderRadius: BorderRadius.circular(8),
              ),
              child:
                  const Icon(Icons.receipt, color: Color(0xFF6366F1), size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(clientFull,
                      style: const TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 14)),
                  const SizedBox(height: 2),
                  Text(
                    '${_paymentMethodLabel(method)} · $invoiceNumber',
                    style:
                        const TextStyle(color: Color(0xFF6B7280), fontSize: 12),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _formatDate(sale['createdAt']),
                    style:
                        const TextStyle(color: Color(0xFF9E9E9E), fontSize: 11),
                  ),
                ],
              ),
            ),
            Text(
              '\$${total.toStringAsFixed(2)}',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: Color(0xFF059669),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopUpsTab() {
    if (_isLoadingTopUps) {
      return const Center(
          child: CircularProgressIndicator(color: Colors.indigo));
    }

    if (_topUps.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.wallet_giftcard_outlined,
                size: 64, color: Color(0xFFBDBDBD)),
            SizedBox(height: 16),
            Text('No hay recargas registradas',
                style: TextStyle(color: Color(0xFF9E9E9E), fontSize: 16)),
          ],
        ),
      );
    }

    double totalAmount = 0;
    for (var topUp in _topUps) {
      totalAmount += double.tryParse(topUp['amount'].toString()) ?? 0;
    }

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          color: Colors.white,
          child: Row(
            children: [
              const Icon(Icons.wallet_giftcard, color: Color(0xFF10B981)),
              const SizedBox(width: 8),
              Text(
                '${_topUps.length} recargas',
                style:
                    const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const Spacer(),
              Text(
                'Total: \$${totalAmount.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: Color(0xFF059669),
                ),
              ),
            ],
          ),
        ),
        const Divider(height: 1),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _loadTopUps,
            child: ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: _topUps.length,
              itemBuilder: (context, index) {
                final topUp = _topUps[index];
                return _buildTopUpCard(topUp);
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTopUpCard(Map<String, dynamic> topUp) {
    final amount = double.tryParse(topUp['amount'].toString()) ?? 0;
    final method = topUp['paymentMethod']?.toString() ?? '';
    final clientName = topUp['clientName']?.toString() ?? '';
    final receiptNumber = topUp['receiptNumber']?.toString() ?? '';

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: const Color(0xFFECFDF5),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.wallet_giftcard,
                  color: Color(0xFF10B981), size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(clientName,
                      style: const TextStyle(
                          fontWeight: FontWeight.w600, fontSize: 14)),
                  const SizedBox(height: 2),
                  Text(
                    '${_paymentMethodLabel(method)} · $receiptNumber',
                    style:
                        const TextStyle(color: Color(0xFF6B7280), fontSize: 12),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    _formatDate(topUp['createdAt']),
                    style:
                        const TextStyle(color: Color(0xFF9E9E9E), fontSize: 11),
                  ),
                ],
              ),
            ),
            Text(
              '+\$${amount.toStringAsFixed(2)}',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
                color: Color(0xFF10B981),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
