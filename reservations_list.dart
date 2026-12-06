import 'package:material_ui/material_ui.dart';
import 'package:repsystem/mysql_direct_service.dart';
import 'package:repsystem/theme.dart';
import 'package:repsystem/modals/reservation.dart';

class ReservationsListView extends StatefulWidget {
  final String searchQuery;
  const ReservationsListView({super.key, this.searchQuery = ''});

  @override
  State<ReservationsListView> createState() => _ReservationsListViewState();
}

class _ReservationsListViewState extends State<ReservationsListView> {
  late Future<List<Map<String, dynamic>>> _reservationsFuture;

  @override
  void initState() {
    super.initState();
    _refreshData();
  }

  @override
  void didUpdateWidget(covariant ReservationsListView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.searchQuery != widget.searchQuery) {
      _refreshData();
    }
  }

  void _refreshData() {
    setState(() {
      _reservationsFuture = _fetchReservations();
    });
  }

  Future<List<Map<String, dynamic>>> _fetchReservations() async {
    try {
      String sql = "SELECT * FROM reservations";
      Map<String, dynamic>? params;

      if (widget.searchQuery.isNotEmpty) {
        sql +=
            " WHERE clientName LIKE :q OR telephone LIKE :q OR email LIKE :q OR comments LIKE :q";
        params = {'q': '%${widget.searchQuery}%'};
      }

      sql += " ORDER BY appointmentDate DESC, appointmentTime DESC";
      return await MySQLDirectService().query(sql, params);
    } catch (e) {
      debugPrint("Error fetching reservations: $e");
      return [];
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "Reservation Management",
                style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: AppColors.textPrimary),
              ),
              FilledButton.icon(
                onPressed: () async {
                  final result = await showDialog<bool>(
                    context: context,
                    builder: (context) => const ReservationScreen(),
                  );
                  if (result == true) _refreshData();
                },
                icon: const Icon(Icons.add, size: 18),
                label: const Text("NEW RESERVATION"),
                style: FilledButton.styleFrom(
                    backgroundColor: AppColors.googleBlue),
              ),
            ],
          ),
        ),
        Expanded(
          child: FutureBuilder<List<Map<String, dynamic>>>(
            future: _reservationsFuture,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(
                    child:
                        CircularProgressIndicator(color: AppColors.googleBlue));
              }

              final reservations = snapshot.data ?? [];
              if (reservations.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.event_busy_outlined,
                          size: 64, color: Colors.grey[300]),
                      const SizedBox(height: 16),
                      Text(
                        widget.searchQuery.isEmpty
                            ? "No reservations scheduled."
                            : "No matching results.",
                        style: const TextStyle(color: AppColors.textSecondary),
                      ),
                    ],
                  ),
                );
              }

              return ListView.builder(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                itemCount: reservations.length,
                itemBuilder: (context, index) {
                  final res = reservations[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 20, vertical: 8),
                      leading: CircleAvatar(
                        backgroundColor:
                            AppColors.googleBlue.withValues(alpha: 0.1),
                        child: const Icon(Icons.calendar_today,
                            color: AppColors.googleBlue, size: 20),
                      ),
                      title: Text(res['clientName'] ?? 'Unnamed Client',
                          style: const TextStyle(fontWeight: FontWeight.bold)),
                      subtitle: Text(
                          "${res['appointmentDate']} at ${res['appointmentTime']} • ${res['telephone'] ?? ''}"),
                      trailing: IconButton(
                        icon: const Icon(Icons.edit_outlined, size: 20),
                        onPressed: () async {
                          final result = await showDialog<bool>(
                            context: context,
                            builder: (context) =>
                                ReservationScreen(initialData: res),
                          );
                          if (result == true) _refreshData();
                        },
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}
