import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

class LocalizationService {
  static final LocalizationService _instance = LocalizationService._internal();
  factory LocalizationService() => _instance;
  LocalizationService._internal();

  Map<String, dynamic>? _localizedStrings;

  Future<void> load(Locale locale) async {
    try {
      String jsonString =
          await rootBundle.loadString('lang/${locale.languageCode}.json');
      _localizedStrings = json.decode(jsonString);
    } catch (e) {
      debugPrint(
          "Localization for ${locale.languageCode} not found, falling back to ES");
      try {
        String jsonString = await rootBundle.loadString('lang/es.json');
        _localizedStrings = json.decode(jsonString);
      } catch (e2) {
        debugPrint("Error loading fallback localization: $e2");
        _localizedStrings = {};
      }
    }
  }

  String translate(String key) {
    if (_localizedStrings == null) return key;

    List<String> keys = key.split('.');
    dynamic current = _localizedStrings;

    for (var k in keys) {
      if (current is Map && current.containsKey(k)) {
        current = current[k];
      } else {
        return key;
      }
    }

    return current.toString();
  }
}

extension LocalizationExtension on BuildContext {
  String tr(String key) => LocalizationService().translate(key);
}
