import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:repsystem/mysql_direct_service.dart';
import 'package:repsystem/localization_service.dart';

class VirusRemovalSettingsScreen extends StatefulWidget {
  const VirusRemovalSettingsScreen({super.key});

  @override
  State<VirusRemovalSettingsScreen> createState() =>
      _VirusRemovalSettingsScreenState();
}

class _VirusRemovalSettingsScreenState
    extends State<VirusRemovalSettingsScreen> {
  final _newRemovalController = TextEditingController();
  List<String> _removalOptions = [];
  bool _isLoading = true;
  bool _isSaving = false;

  ThemeData get theme => Theme.of(context);
  ColorScheme get colorScheme => theme.colorScheme;

  @override
  void initState() {
    super.initState();
    _loadRemovalOptions();
  }

  Future<void> _loadRemovalOptions() async {
    try {
      final res = await MySQLDirectService().query(
          "SELECT setting_value FROM app_settings WHERE setting_key = 'virus_removal_options' LIMIT 1");
      if (mounted) {
        setState(() {
          if (res.isNotEmpty) {
            _removalOptions =
                List<String>.from(jsonDecode(res.first['setting_value']));
          } else {
            _removalOptions = [
              "Antivirus Full Scan",
              "Malware Removal",
              "Spyware Removal",
              "Rootkit Detection",
              "Browser Hijacker Fix",
              "Ransomware Decryption",
              "Trojan Removal",
              "Adware Cleanup",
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
          "INSERT INTO app_settings (setting_key, setting_value) VALUES ('virus_removal_options', :val) "
          "ON DUPLICATE KEY UPDATE setting_value = :val",
          {'val': jsonEncode(_removalOptions)});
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
        title: Text(context.tr('settings.virus_removal'),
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
                  Icon(Icons.bug_report, color: colorScheme.primary, size: 28),
                  const SizedBox(width: 16),
                  Text(context.tr('settings.available_components'),
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                  "Configure the virus and malware removal services that will appear in the repair menu.",
                  style: TextStyle(color: Colors.grey)),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _newRemovalController,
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
                    itemCount: _removalOptions.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) => ListTile(
                      title: Text(_removalOptions[index],
                          style: const TextStyle(fontWeight: FontWeight.w500)),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline,
                            color: Colors.redAccent),
                        onPressed: () =>
                            setState(() => _removalOptions.removeAt(index)),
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
    final text = _newRemovalController.text.trim();
    if (text.isNotEmpty && !_removalOptions.contains(text)) {
      setState(() {
        _removalOptions.insert(0, text);
        _newRemovalController.clear();
      });
    }
  }
}
