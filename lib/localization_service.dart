import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';

/// Notificador global para que la App reaccione al cambio de idioma
final ValueNotifier<Locale> languageNotifier =
    ValueNotifier(const Locale('es'));

class LocalizationService {
  // Patrón Singleton
  static final LocalizationService _instance = LocalizationService._internal();
  factory LocalizationService() => _instance;
  LocalizationService._internal();

  Map<String, dynamic> _localizedStrings = {};

  /// Carga el archivo JSON desde assets/ según el idioma seleccionado
  Future<void> load(Locale locale) async {
    try {
      String jsonString =
          await rootBundle.loadString('assets/${locale.languageCode}.json');
      _localizedStrings = json.decode(jsonString);
    } catch (e) {
      debugPrint("Error cargando el archivo de localización: $e");
      _localizedStrings = {};
    }
  }

  /// Método para traducir una clave.
  /// Soporta navegación por puntos para JSON anidado (ej: 'menu.dashboard')
  String translate(String key) {
    List<String> keys = key.split('.');
    dynamic value = _localizedStrings;

    for (var k in keys) {
      if (value is Map && value.containsKey(k)) {
        value = value[k];
      } else {
        // Si no se encuentra la clave, devolvemos la misma clave para debug visual
        return key;
      }
    }

    return value?.toString() ?? key;
  }
}

/// Función global para cambiar el idioma
void switchLanguage(Locale locale) {
  languageNotifier.value = locale;
}

/// Extensión para usarlo fácilmente en los widgets con context.tr('key')
extension LocalizationExtension on BuildContext {
  String tr(String key) {
    return LocalizationService().translate(key);
  }
}
