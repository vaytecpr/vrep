import 'package:material_ui/material_ui.dart';
import 'package:repsystem/mysql_direct_service.dart';
import 'package:repsystem/theme.dart';

class ClientSearchStep extends StatefulWidget {
  final Function(Map<String, dynamic>) onNext;
  final VoidCallback onCancel;

  const ClientSearchStep(
      {super.key, required this.onNext, required this.onCancel});

  @override
  State<ClientSearchStep> createState() => _ClientSearchStepState();
}

class _ClientSearchStepState extends State<ClientSearchStep> {
  final TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _clients = [];
  bool _isLoading = false;

  Future<void> _searchClients(String query) async {
    if (query.length < 2) {
      setState(() => _clients = []);
      return;
    }

    if (!mounted) return;
    setState(() => _isLoading = true);
    try {
      final rows = await MySQLDirectService().query(
        "SELECT * FROM clients WHERE "
        "(LOWER(CONCAT(firstName, ' ', lastName)) LIKE :query OR LOWER(email) LIKE :query "
        "OR LOWER(primaryPhone) LIKE :query OR LOWER(alternatePhone) LIKE :query) "
        "LIMIT 50",
        {'query': '%${query.toLowerCase()}%'},
      );
      if (!mounted) return;
      setState(() => _clients = rows);
    } catch (e) {
      debugPrint("Error searching clients: $e");
      if (!mounted) return;
      setState(() => _clients = []);
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 800,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 20)],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text("SEARCH CLIENT",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 16),
          TextField(
            controller: _searchController,
            autofocus: true,
            onChanged: _searchClients,
            decoration: InputDecoration(
              hintText: "Search by name, email or phone...",
              prefixIcon: const Icon(Icons.search),
              suffixIcon: _isLoading
                  ? const Padding(
                      padding: EdgeInsets.all(10),
                      child: CircularProgressIndicator(strokeWidth: 2))
                  : null,
              border: const OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 16),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 300),
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: _clients.length,
              separatorBuilder: (_, __) => const Divider(),
              itemBuilder: (context, index) {
                final client = _clients[index];
                return ListTile(
                  leading: const CircleAvatar(child: Icon(Icons.person)),
                  title: Text("${client['firstName']} ${client['lastName']}"),
                  subtitle:
                      Text(client['email'] ?? client['primaryPhone'] ?? ""),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    // Mapeamos los campos para que coincidan con lo que espera el stepper
                    final data = Map<String, dynamic>.from(client);
                    data['address1'] = client['address']; // Ajuste de mapeo
                    data['phoneNumber'] = client['primaryPhone'];
                    widget.onNext(data);
                  },
                );
              },
            ),
          ),
          if (_clients.isEmpty &&
              _searchController.text.length >= 2 &&
              !_isLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Text("No clients found.",
                  style: TextStyle(color: Colors.grey)),
            ),
          const Divider(height: 40),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TextButton(
                  onPressed: widget.onCancel, child: const Text("CANCEL")),
              FilledButton.icon(
                onPressed: () =>
                    widget.onNext({}), // Avanzar sin datos (Nuevo cliente)
                icon: const Icon(Icons.person_add),
                label: const Text("NEW CLIENT"),
                style: FilledButton.styleFrom(
                    backgroundColor: AppColors.googleBlue),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
