import 'package:material_ui/material_ui.dart';

class StaffManagementScreen extends StatelessWidget {
  const StaffManagementScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Staff Management'),
      ),
      body: const Center(
        child: Text('This is the Staff Management Screen'),
      ),
    );
  }
}
