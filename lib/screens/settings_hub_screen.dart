import 'package:material_ui/material_ui.dart';

import 'package:repsystem/screens/staff_screen.dart';
import 'package:repsystem/settings/language_settings_screen.dart';
import 'package:repsystem/settings/theme_settings_screen.dart';
import 'package:repsystem/settings/hardware_diagnostic_settings_screen.dart';
import 'package:repsystem/settings/software_settings_screen.dart';
import 'package:repsystem/settings/microsoldering_settings_screen.dart';
import 'package:repsystem/settings/virus_removal_settings_screen.dart';
import 'package:repsystem/settings/assembly_settings_screen.dart';
import 'package:repsystem/settings/os_install_settings_screen.dart';
import 'package:repsystem/settings/hardware_installation_settings_screen.dart';
import 'package:repsystem/settings/assembly_brands_settings_screen.dart';

class SettingsHubScreen extends StatelessWidget {
  const SettingsHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Ajustes'),
        backgroundColor: Colors.indigo,
        foregroundColor: Colors.white,
        elevation: 2,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: <Widget>[
          const Text(
            'Configuración del Sistema',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Colors.indigo,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Administre el personal, la apariencia y los componentes de reparación',
            style: TextStyle(fontSize: 13, color: Colors.grey),
          ),
          const SizedBox(height: 20),
          _buildSectionHeader(context, 'Personal'),
          _buildSettingsCard(
            context,
            icon: Icons.manage_accounts,
            title: 'Gestión de Staff',
            subtitle: 'Administrar usuarios, roles y permisos',
            color: const Color(0xFF6366F1),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => const StaffScreen()),
            ),
          ),
          const SizedBox(height: 20),
          _buildSectionHeader(context, 'Apariencia'),
          _buildSettingsCard(
            context,
            icon: Icons.language,
            title: 'Idioma',
            subtitle: 'Cambiar el idioma de la aplicación',
            color: const Color(0xFF10B981),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (context) => const LanguageSettingsScreen()),
            ),
          ),
          const SizedBox(height: 8),
          _buildSettingsCard(
            context,
            icon: Icons.palette,
            title: 'Tema',
            subtitle: 'Cambiar entre tema claro y oscuro',
            color: const Color(0xFF8B5CF6),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (context) => const ThemeSettingsScreen()),
            ),
          ),
          const SizedBox(height: 20),
          _buildSectionHeader(context, 'Componentes de Reparación'),
          _buildSettingsCard(
            context,
            icon: Icons.memory,
            title: 'Hardware',
            subtitle: 'Configurar diagnósticos de hardware',
            color: const Color(0xFFF59E0B),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (context) =>
                      const HardwareDiagnosticSettingsScreen()),
            ),
          ),
          const SizedBox(height: 8),
          _buildSettingsCard(
            context,
            icon: Icons.computer,
            title: 'Software',
            subtitle: 'Configurar opciones de software',
            color: const Color(0xFF3B82F6),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (context) => const SoftwareSettingsScreen()),
            ),
          ),
          const SizedBox(height: 8),
          _buildSettingsCard(
            context,
            icon: Icons.developer_board,
            title: 'Microsoldadura',
            subtitle: 'Configurar opciones de microsoldadura',
            color: const Color(0xFFEF4444),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (context) => const MicrosolderingSettingsScreen()),
            ),
          ),
          const SizedBox(height: 8),
          _buildSettingsCard(
            context,
            icon: Icons.bug_report,
            title: 'Eliminación de Virus',
            subtitle: 'Configurar opciones de eliminación de virus y malware',
            color: const Color(0xFFEC4899),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (context) => const VirusRemovalSettingsScreen()),
            ),
          ),
          const SizedBox(height: 8),
          _buildSettingsCard(
            context,
            icon: Icons.precision_manufacturing,
            title: 'Ensamblaje',
            subtitle: 'Configurar componentes de ensamblaje de PC',
            color: const Color(0xFF14B8A6),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (context) => const AssemblySettingsScreen()),
            ),
          ),
          const SizedBox(height: 8),
          _buildSettingsCard(
            context,
            icon: Icons.terminal,
            title: 'Instalación de SO',
            subtitle: 'Configurar opciones de sistemas operativos',
            color: const Color(0xFF06B6D4),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (context) => const OSInstallSettingsScreen()),
            ),
          ),
          const SizedBox(height: 8),
          _buildSettingsCard(
            context,
            icon: Icons.memory,
            title: 'Instalación de Hardware',
            subtitle: 'Configurar componentes de instalación de hardware',
            color: const Color(0xFF8B5CF6),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (context) =>
                      const HardwareInstallationSettingsScreen()),
            ),
          ),
          const SizedBox(height: 8),
          _buildSettingsCard(
            context,
            icon: Icons.branding_watermark,
            title: 'Marcas de Ensamblaje',
            subtitle: 'Configurar marcas para componentes de ensamblaje',
            color: const Color(0xFFF97316),
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(
                  builder: (context) => const AssemblyBrandsSettingsScreen()),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: Colors.grey[600],
          letterSpacing: 0.5,
        ),
      ),
    );
  }

  Widget _buildSettingsCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, color: color, size: 24),
        ),
        title: Text(
          title,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
        ),
        trailing: Icon(Icons.chevron_right, color: Colors.grey[400]),
        onTap: onTap,
      ),
    );
  }
}
