import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:repsystem/mysql_direct_service.dart';
import 'package:repsystem/localization_service.dart';

class HardwareInstallationSettingsScreen extends StatefulWidget {
  const HardwareInstallationSettingsScreen({super.key});

  @override
  State<HardwareInstallationSettingsScreen> createState() =>
      _HardwareInstallationSettingsScreenState();
}

class _HardwareInstallationSettingsScreenState
    extends State<HardwareInstallationSettingsScreen> {
  final _newComponentController = TextEditingController();
  List<String> _components = [];
  bool _isLoading = true;
  bool _isSaving = false;

  ThemeData get theme => Theme.of(context);
  ColorScheme get colorScheme => theme.colorScheme;

  @override
  void initState() {
    super.initState();
    _loadComponents();
  }

  Future<void> _loadComponents() async {
    try {
      final res = await MySQLDirectService().query(
          "SELECT setting_value FROM app_settings WHERE setting_key = 'hardware_installation_components' LIMIT 1");
      if (mounted) {
        setState(() {
          if (res.isNotEmpty) {
            _components =
                List<String>.from(jsonDecode(res.first['setting_value']));
          } else {
            _components = [
              "Pantalla / LCD",
              "Batería",
              "Disco Duro / SSD",
              "Memoria RAM",
              "Teclado",
              "Ventilador / Cooler",
              "Cámara",
              "Altavoz",
              "Puerto de Carga",
              "Placa Base",
              "Tarjeta Gráfica",
              "Other"
            ];
          }
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _save() async {
    setState(() => _isSaving = true);
    try {
      await MySQLDirectService().execute(
          "INSERT INTO app_settings (setting_key, setting_value) VALUES ('hardware_installation_components', :val) "
          "ON DUPLICATE KEY UPDATE setting_value = :val",
          {'val': jsonEncode(_components)});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(context.tr('common.save_changes'))));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red));
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: Text(context.tr('settings.hardware_install'),
            style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.pop(context)),
      ),
      body: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 800),
          margin: const EdgeInsets.all(32),
          padding: const EdgeInsets.all(40),
          decoration: BoxDecoration(
            color: colorScheme.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: theme.dividerColor),
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05), blurRadius: 20)
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.memory_outlined,
                      color: colorScheme.primary, size: 28),
                  const SizedBox(width: 16),
                  Text(context.tr('settings.available_components'),
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                  "Define the hardware parts that can be selected when registering a hardware installation.",
                  style: TextStyle(color: Colors.grey)),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _newComponentController,
                      decoration: InputDecoration(
                          hintText: context.tr('settings.component_hint'),
                          border: const OutlineInputBorder()),
                      onSubmitted: (_) => _add(),
                    ),
                  ),
                  const SizedBox(width: 12),
                  FilledButton.icon(
                      onPressed: _add,
                      icon: const Icon(Icons.add),
                      label: Text(context.tr('common.add'))),
                ],
              ),
              const SizedBox(height: 20),
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    border: Border.all(color: theme.dividerColor),
                    borderRadius: BorderRadius.circular(8),
                    color: colorScheme.surfaceContainerHighest
                        .withValues(alpha: 0.1),
                  ),
                  child: ListView.separated(
                    itemCount: _components.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) => ListTile(
                      title: Text(_components[index],
                          style: const TextStyle(fontWeight: FontWeight.w500)),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline,
                            color: Colors.redAccent),
                        onPressed: () =>
                            setState(() => _components.removeAt(index)),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _isSaving ? null : _save,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2, color: Colors.white))
                      : const Icon(Icons.save_outlined),
                  label: Text(context.tr('common.save_changes')),
                  style: FilledButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _add() {
    final text = _newComponentController.text.trim();
    if (text.isNotEmpty && !_components.contains(text)) {
      setState(() {
        _components.insert(0, text);
        _newComponentController.clear();
      });
    }
  }
}
