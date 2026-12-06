import 'package:material_ui/material_ui.dart';

import 'package:repsystem/mysql_direct_service.dart';
import 'package:repsystem/pos/pos_service.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  bool _isLoading = true;
  List<Map<String, dynamic>> _staffList = [];
  int _totalOrders = 0;
  int _totalClients = 0;

  // POS Stats
  double _todaySalesTotal = 0;
  int _todaySalesCount = 0;
  double _todayTopUpsTotal = 0;
  int _todayTopUpsCount = 0;
  List<Map<String, dynamic>> _recentSales = [];

  @override
  void initState() {
    super.initState();
    _loadAdminData();
  }

  Future<void> _loadAdminData() async {
    setState(() => _isLoading = true);
    try {
      final staff = await MySQLDirectService()
          .query("SELECT * FROM staff ORDER BY id DESC");
      final ordersCount = await MySQLDirectService()
          .query("SELECT COUNT(*) as total FROM orders");
      final clientsCount = await MySQLDirectService()
          .query("SELECT COUNT(*) as total FROM clients");

      // Cargar datos POS
      final posService = POSService();
      final todaySales = await posService.getTodaySales();
      final todayTopUps = await posService.getTodayTopUps();
      final recentSales = await posService.getRecentSales(5);

      if (mounted) {
        setState(() {
          _staffList = staff;
          _totalOrders =
              int.tryParse(ordersCount.first['total'].toString()) ?? 0;
          _totalClients =
              int.tryParse(clientsCount.first['total'].toString()) ?? 0;

          if (todaySales.isNotEmpty) {
            _todaySalesCount =
                int.tryParse(todaySales.first['count'].toString()) ?? 0;
            _todaySalesTotal =
                double.tryParse(todaySales.first['total'].toString()) ?? 0;
          }
          if (todayTopUps.isNotEmpty) {
            _todayTopUpsCount =
                int.tryParse(todayTopUps.first['count'].toString()) ?? 0;
            _todayTopUpsTotal =
                double.tryParse(todayTopUps.first['total'].toString()) ?? 0;
          }
          _recentSales = recentSales;

          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("Error loading admin data: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Widget _buildSummaryCards() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _statCard("Staff", _staffList.length.toString(), Icons.badge_outlined,
            [const Color(0xFF6366F1), const Color(0xFF818CF8)]),
        _statCard(
            "Orders",
            _totalOrders.toString(),
            Icons.receipt_long_outlined,
            [const Color(0xFFF59E0B), const Color(0xFFFBBF24)]),
        _statCard("Clients", _totalClients.toString(), Icons.people_outline,
            [const Color(0xFF10B981), const Color(0xFF34D399)]),
      ],
    );
  }

  Widget _buildPOSCards() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _statCard(
            "Ventas Hoy",
            '$_todaySalesCount (\$${_todaySalesTotal.toStringAsFixed(0)})',
            Icons.point_of_sale,
            [const Color(0xFF059669), const Color(0xFF34D399)]),
        _statCard(
            "Recargas Hoy",
            '$_todayTopUpsCount (\$${_todayTopUpsTotal.toStringAsFixed(0)})',
            Icons.wallet_giftcard,
            [const Color(0xFF8B5CF6), const Color(0xFFA78BFA)]),
      ],
    );
  }

  Widget _statCard(
      String title, String value, IconData icon, List<Color> gradient) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: gradient,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: gradient.first.withValues(alpha: 0.3),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: Colors.white, size: 28),
            ),
            const SizedBox(width: 20),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 14,
                        fontWeight: FontWeight.w500)),
                Text(value,
                    style: const TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: Colors.white)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRecentSales() {
    if (_recentSales.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Últimas Ventas',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 12),
          SizedBox(
            height: 120,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _recentSales.length,
              itemBuilder: (context, index) {
                final sale = _recentSales[index];
                final total = double.tryParse(sale['total'].toString()) ?? 0;
                final clientName =
                    sale['clientName']?.toString() ?? 'Venta Rápida';
                return Container(
                  width: 200,
                  margin: const EdgeInsets.only(right: 12),
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE5E7EB)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(clientName,
                          style: const TextStyle(fontWeight: FontWeight.w600)),
                      const SizedBox(height: 4),
                      Text('\$${total.toStringAsFixed(2)}',
                          style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF059669))),
                    ],
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text('Dashboard Overview'),
        backgroundColor: Colors.white,
        elevation: 1,
        iconTheme: const IconThemeData(color: Colors.black87),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Colors.indigo))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildSummaryCards(),
                  const SizedBox(height: 20),
                  _buildPOSCards(),
                  _buildRecentSales(),
                ],
              ),
            ),
    );
  }
}
