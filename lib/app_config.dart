import 'package:material_ui/material_ui.dart';

class AppConfig {
  static final AppConfig _instance = AppConfig._internal();
  factory AppConfig() => _instance;
  AppConfig._internal();

  String currentProfile = 'electronics';

  final Map<String, Map<String, String>> _labels = {
    'electronics': {
      'device': 'Device',
      'devices': 'Devices',
      'id_number': 'Serial/IMEI',
      'brand': 'Brand',
      'inventory': 'Repair Inventory',
      'services':
          'Data Backup,Hardware Diagnostic,Hardware Installation,OS Install,Virus Removal,Software,Microsoldering,Assembly,Other',
    },
    'automotive': {
      'device': 'Vehicle',
      'devices': 'Vehicles',
      'id_number': 'VIN/Plate',
      'brand': 'Make',
      'inventory': 'Workshop Inventory',
      'services':
          'Oil Change,Brake Inspection,Engine Tune-up,Tire Rotation,Electrical System,Transmission,Other',
    },
    'appliances': {
      'device': 'Equipment',
      'devices': 'Equipment',
      'id_number': 'Model Number',
      'brand': 'Manufacturer',
      'inventory': 'Appliance Inventory',
      'services':
          'Maintenance,Cooling Test,Part Replacement,Cleaning,Electrical,Gas Leak Check,Other',
    },
  };

  String label(String key) {
    return _labels[currentProfile]?[key] ?? key;
  }

  List<String> get services {
    String raw = _labels[currentProfile]?['services'] ?? 'Other';
    return raw.split(',');
  }

  IconData get profileIcon {
    switch (currentProfile) {
      case 'automotive':
        return Icons.directions_car;
      case 'appliances':
        return Icons.kitchen;
      default:
        return Icons.devices_other;
    }
  }
}
