import 'package:material_ui/material_ui.dart';
import 'package:repsystem/theme.dart';
import 'package:repsystem/mysql_direct_service.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  bool _isLoading = true;
  int _totalReservations = 0;
  int _scheduledCount = 0;
  List<Map<String, dynamic>> _recentActivity = [];

  @override
  void initState() {
    super.initState();
    _fetchReportData();
  }

  Future<void> _fetchReportData() async {
    if (!mounted) return;
    setState(() => _isLoading = true);

    try {
      // Fetching stats from the reservations table
      final totalRes = await MySQLDirectService()
          .query("SELECT COUNT(*) as count FROM reservations");
      final scheduledRes = await MySQLDirectService().query(
          "SELECT COUNT(*) as count FROM reservations WHERE status = 'scheduled'");
      final recentRes = await MySQLDirectService()
          .query("SELECT * FROM reservations ORDER BY createdAt DESC LIMIT 8");

      if (mounted) {
        setState(() {
          _totalReservations =
              int.tryParse(totalRes.first['count'].toString()) ?? 0;
          _scheduledCount =
              int.tryParse(scheduledRes.first['count'].toString()) ?? 0;
          _recentActivity = recentRes;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("Error fetching reports: $e");
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceGrey,
      appBar: AppBar(
        title: const Text("System Reports",
            style: TextStyle(
                fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: false,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: AppColors.googleBlue),
            onPressed: _fetchReportData,
            tooltip: "Refresh Data",
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.googleBlue))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(32),
              child: Center(
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 1000),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        "Overview",
                        style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary),
                      ),
                      const SizedBox(height: 24),
                      _buildSummarySection(),
                      const SizedBox(height: 48),
                      _buildRecentActivitySection(),
                    ],
                  ),
                ),
              ),
            ),
    );
  }

  Widget _buildSummarySection() {
    return LayoutBuilder(builder: (context, constraints) {
      double spacing = 24;
      bool isWide = constraints.maxWidth > 800;

      final cards = [
        _buildStatCard("Total Reservations", _totalReservations.toString(),
            Icons.analytics_outlined, Colors.blue),
        _buildStatCard("Active Appointments", _scheduledCount.toString(),
            Icons.event_available, Colors.orange),
        _buildStatCard(
            "Completed Works", "0", Icons.verified_user_outlined, Colors.green),
      ];

      if (!isWide) {
        return Column(
          children:
              cards.expand((card) => [card, SizedBox(height: spacing)]).toList()
                ..removeLast(),
        );
      }

      return Row(
        children: cards
            .expand((card) => [Expanded(child: card), SizedBox(width: spacing)])
            .toList()
          ..removeLast(),
      );
    });
  }

  Widget _buildStatCard(
      String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 28),
          ),
          const SizedBox(height: 20),
          Text(
            value,
            style: const TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary),
          ),
          Text(
            title,
            style: const TextStyle(
                color: AppColors.textSecondary,
                fontSize: 14,
                fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }

  Widget _buildRecentActivitySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "Recent Reservations",
          style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary),
        ),
        const SizedBox(height: 16),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border:
                Border.all(color: AppColors.borderGrey.withValues(alpha: 0.5)),
          ),
          child: _recentActivity.isEmpty
              ? const Padding(
                  padding: EdgeInsets.all(40),
                  child: Center(
                      child: Text("No activity data available yet.",
                          style: TextStyle(color: AppColors.textSecondary))),
                )
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _recentActivity.length,
                  separatorBuilder: (_, __) => Divider(
                      height: 1,
                      color: AppColors.borderGrey.withValues(alpha: 0.3)),
                  itemBuilder: (context, index) {
                    final item = _recentActivity[index];
                    final status =
                        (item['status'] ?? 'pending').toString().toLowerCase();

                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 8),
                      leading: CircleAvatar(
                        backgroundColor: AppColors.surfaceGrey,
                        child: Icon(
                          item['type_repair'] == 1
                              ? Icons.build_circle_outlined
                              : Icons.local_shipping_outlined,
                          color: AppColors.textSecondary,
                          size: 20,
                        ),
                      ),
                      title: Text(
                        item['clientName'] ?? 'N/A',
                        style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary),
                      ),
                      subtitle: Text(
                        "${item['appointmentDate']} at ${item['appointmentTime']}",
                        style: const TextStyle(
                            color: AppColors.textSecondary, fontSize: 13),
                      ),
                      trailing: _buildStatusBadge(status),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildStatusBadge(String status) {
    Color color = AppColors.googleBlue;
    if (status == 'scheduled') color = Colors.orange;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.bold,
          letterSpacing: 0.5,
        ),
      ),
    );
  }
}
