import 'package:material_ui/material_ui.dart';
import 'package:repsystem/reservations_list.dart';

class ReservationManagementScreen extends StatelessWidget {
  const ReservationManagementScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Schedule & Reservations"),
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      body: const ReservationsListView(),
    );
  }
}
