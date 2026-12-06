import 'dart:convert';
import 'dart:io';
import 'package:material_ui/material_ui.dart';
import 'package:repsystem/theme.dart';
import 'package:repsystem/mysql_direct_service.dart';
import 'package:file_picker/file_picker.dart';

class BackupScreen extends StatefulWidget {
  const BackupScreen({super.key});

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  bool _isExporting = false;
  String? _statusMessage;

  Future<void> _exportData() async {
    setState(() {
      _isExporting = true;
      _statusMessage = "Conectando con la base de datos...";
    });

    try {
      final db = MySQLDirectService();

      // Obtenemos los datos de todas las tablas relevantes
      final clients = await db.query("SELECT * FROM clients");
      final reservations = await db.query("SELECT * FROM reservations");
      final orders = await db.query("SELECT * FROM orders");
      final settings = await db.query("SELECT * FROM app_settings");

      final backupData = {
        'appName': 'Vaytec RepSystem',
        'version': '1.0',
        'exportDate': DateTime.now().toIso8601String(),
        'data': {
          'clients': clients,
          'reservations': reservations,
          'orders': orders,
          'app_settings': settings,
        }
      };

      final jsonString = const JsonEncoder.withIndent('  ').convert(backupData);

      setState(() => _statusMessage = "Preparando archivo...");

      // Abrir selector de archivos para guardar
      String? outputFile = await FilePicker.platform.saveFile(
        dialogTitle: 'Guardar Respaldo de Base de Datos',
        fileName: 'backup_vaytec_${DateTime.now().millisecondsSinceEpoch}.json',
        type: FileType.custom,
        allowedExtensions: ['json'],
      );

      if (outputFile != null) {
        final file = File(outputFile);
        await file.writeAsString(jsonString);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Respaldo guardado exitosamente.")),
          );
        }
      }
    } catch (e) {
      debugPrint("Error en exportación: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
              content: Text("Error al generar el respaldo: $e"),
              backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isExporting = false;
          _statusMessage = null;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.surfaceGrey,
      appBar: AppBar(
        title: const Text("Respaldo de Datos",
            style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 600),
          padding: const EdgeInsets.all(40),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(8),
            border:
                Border.all(color: AppColors.borderGrey.withValues(alpha: 0.5)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.storage_rounded,
                  size: 80, color: Color(0xFF009688)),
              const SizedBox(height: 24),
              const Text(
                "Exportar Base de Datos",
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              const Text(
                "Esta acción generará un archivo JSON con toda la información de clientes, citas, órdenes y configuraciones del sistema.",
                textAlign: TextAlign.center,
                style: TextStyle(color: AppColors.textSecondary, fontSize: 16),
              ),
              const SizedBox(height: 40),
              if (_isExporting) ...[
                const CircularProgressIndicator(color: Color(0xFF009688)),
                const SizedBox(height: 16),
                Text(_statusMessage ?? "Procesando...",
                    style: const TextStyle(fontStyle: FontStyle.italic)),
              ] else
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: _exportData,
                    icon: const Icon(Icons.download_for_offline_outlined),
                    label: const Text("GENERAR RESPALDO AHORA"),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF009688),
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(4)),
                    ),
                  ),
                ),
              const SizedBox(height: 20),
              const Text(
                "Nota: Guarde este archivo en un lugar seguro.",
                style: TextStyle(fontSize: 12, color: Colors.grey),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
