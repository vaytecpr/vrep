import 'package:material_ui/material_ui.dart';

import 'package:repsystem/mysql_direct_service.dart';
import 'package:repsystem/localization_service.dart';

class LanguageSettingsScreen extends StatefulWidget {
  const LanguageSettingsScreen({super.key});

  @override
  State<LanguageSettingsScreen> createState() => _LanguageSettingsScreenState();
}

class _LanguageSettingsScreenState extends State<LanguageSettingsScreen> {
  final List<Map<String, dynamic>> _languages = [
    {'name': 'Español', 'code': 'es', 'flag': '🇪🇸'},
    {'name': 'English', 'code': 'en', 'flag': '🇺🇸'},
    {'name': 'Français', 'code': 'fr', 'flag': '🇫🇷'},
    {'name': 'Deutsch', 'code': 'de', 'flag': '🇩🇪'},
    {'name': 'Italiano', 'code': 'it', 'flag': '🇮🇹'},
    {'name': 'Português', 'code': 'pt', 'flag': '🇵🇹'},
  ];

  ThemeData get theme => Theme.of(context);
  ColorScheme get colorScheme => theme.colorScheme;

  Future<void> _confirmLanguageChange(Map<String, dynamic> lang) async {
    final bool? confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.tr('language_confirm.title')),
        content: Text(context.tr('language_confirm.message')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.tr('language_confirm.cancel_btn')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.tr('language_confirm.confirm_btn')),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _updateLanguage(lang['code']);
    }
  }

  Future<void> _updateLanguage(String code) async {
    languageNotifier.value = Locale(code);
    try {
      await MySQLDirectService().execute(
        "INSERT INTO app_settings (setting_key, setting_value) VALUES ('app_language', :val) "
        "ON DUPLICATE KEY UPDATE setting_value = :val",
        {'val': code},
      );
    } catch (e) {
      debugPrint("Error saving language to database: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: Text(context.tr('settings.language'),
            style: const TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 600),
          margin: const EdgeInsets.all(32),
          padding: const EdgeInsets.all(40),
          decoration: BoxDecoration(
            color: colorScheme.surface,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: theme.dividerColor),
            boxShadow: [
              BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05), blurRadius: 20)
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.language, color: colorScheme.primary, size: 28),
                  const SizedBox(width: 16),
                  Text(context.tr('settings.language'),
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                  "Elige el idioma en el que deseas visualizar la interfaz del sistema.",
                  style: TextStyle(color: Colors.grey)),
              const SizedBox(height: 32),
              ValueListenableBuilder<Locale>(
                valueListenable: languageNotifier,
                builder: (context, currentLocale, _) {
                  return ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _languages.length,
                    separatorBuilder: (_, __) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final lang = _languages[index];
                      final isSelected =
                          currentLocale.languageCode == lang['code'];
                      return ListTile(
                        leading: Text(lang['flag'],
                            style: const TextStyle(fontSize: 24)),
                        title: Text(lang['name'],
                            style: TextStyle(
                                fontWeight: isSelected
                                    ? FontWeight.bold
                                    : FontWeight.normal)),
                        trailing: isSelected
                            ? Icon(Icons.check_circle,
                                color: colorScheme.primary)
                            : null,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        onTap: isSelected
                            ? null
                            : () => _confirmLanguageChange(lang),
                      );
                    },
                  );
                },
              ),
              const SizedBox(height: 40),
              const Text(
                "Nota: La traducción de algunos módulos técnicos puede estar sujeta a disponibilidad.",
                style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey,
                    fontStyle: FontStyle.italic),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
