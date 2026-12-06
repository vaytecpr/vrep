import 'package:material_ui/material_ui.dart';
import 'package:repsystem/theme.dart';
import 'package:repsystem/mysql_direct_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _companyNameController = TextEditingController();
  final _logoUrlController = TextEditingController();
  bool _isLoading = true;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    try {
      // Intentamos obtener la configuración de una tabla 'app_settings'
      // Si la tabla no existe, MySQLDirectService.query devolverá una lista vacía
      final results = await MySQLDirectService().query(
          "SELECT * FROM app_settings WHERE setting_key IN ('company_name', 'logo_url')");

      if (mounted) {
        setState(() {
          if (results.isNotEmpty) {
            for (var row in results) {
              if (row['setting_key'] == 'company_name') {
                _companyNameController.text = row['setting_value'];
              }
              if (row['setting_key'] == 'logo_url') {
                _logoUrlController.text = row['setting_value'];
              }
            }
          }
          if (_companyNameController.text.isEmpty) {
            _companyNameController.text = "Vaytec";
          }
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint("Settings Table probably missing, using defaults: $e");
      if (mounted) {
        setState(() {
          _companyNameController.text = "Vaytec";
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _saveSettings() async {
    setState(() => _isSaving = true);
    try {
      // Creamos la tabla si no existe (solo por seguridad en esta fase)
      await MySQLDirectService().execute("""
        CREATE TABLE IF NOT EXISTS app_settings (
          setting_key VARCHAR(50) PRIMARY KEY,
          setting_value TEXT
        )
      """);

      await _updateSetting('company_name', _companyNameController.text.trim());
      await _updateSetting('logo_url', _logoUrlController.text.trim());

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text(
                  "Settings saved successfully. Please restart the app to see all changes.")),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text("Error saving settings: $e"),
              backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _updateSetting(String key, String value) async {
    await MySQLDirectService().execute(
        "INSERT INTO app_settings (setting_key, setting_value) VALUES (:key, :value) "
        "ON DUPLICATE KEY UPDATE setting_value = :value",
        {'key': key, 'value': value});
  }

  /// Elimina de la base de datos las configuraciones que ya no se utilizan
  Future<void> _cleanObsoleteSettings() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Clean Obsolete Data"),
        content: const Text(
            "This will remove all configuration keys that are no longer in use (like business profiles). Core branding settings will be preserved. Proceed?"),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text("CANCEL")),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text("CLEAN DATABASE",
                style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await MySQLDirectService().execute(
          "DELETE FROM app_settings WHERE setting_key NOT IN ('company_name', 'logo_url')");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Obsolete settings removed.")));
      }
    }
  }

  @override
  void dispose() {
    _companyNameController.dispose();
    _logoUrlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: AppColors.surfaceGrey,
      appBar: AppBar(
        title: const Text("System Settings",
            style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 600),
            padding: const EdgeInsets.all(40),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                )
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(Icons.business_outlined,
                        color: AppColors.googleBlue, size: 28),
                    SizedBox(width: 16),
                    Text(
                      "Company Branding",
                      style:
                          TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  "Customize the appearance of the dashboard and reports.",
                  style: TextStyle(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 32),

                // Company Name
                const Text("Company Name",
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 8),
                TextField(
                  controller: _companyNameController,
                  decoration: const InputDecoration(
                    hintText: "Enter company name",
                    prefixIcon: Icon(Icons.edit_note),
                    border: OutlineInputBorder(),
                  ),
                ),

                const SizedBox(height: 24),

                // Logo URL
                const Text("Dashboard Logo URL (Optional)",
                    style:
                        TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 8),
                TextField(
                  controller: _logoUrlController,
                  decoration: const InputDecoration(
                    hintText: "https://example.com/logo.png",
                    prefixIcon: Icon(Icons.image_outlined),
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  "Leave empty to use the default 'Bolt' icon.",
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),

                const SizedBox(height: 48),
                const Divider(),
                const SizedBox(height: 24),

                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton.icon(
                      onPressed: _isSaving ? null : _cleanObsoleteSettings,
                      icon: const Icon(Icons.cleaning_services_outlined,
                          size: 18, color: Colors.redAccent),
                      label: const Text("CLEAN OBSOLETE",
                          style: TextStyle(color: Colors.redAccent)),
                    ),
                    const Spacer(),
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text("CANCEL"),
                    ),
                    const SizedBox(width: 16),
                    _isSaving
                        ? const CircularProgressIndicator()
                        : FilledButton.icon(
                            onPressed: _saveSettings,
                            icon: const Icon(Icons.save_outlined),
                            label: const Text("SAVE CHANGES"),
                            style: FilledButton.styleFrom(
                              backgroundColor: AppColors.googleBlue,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 32, vertical: 16),
                            ),
                          ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
