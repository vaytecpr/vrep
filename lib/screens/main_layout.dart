import 'package:material_ui/material_ui.dart';
import 'package:repsystem/screens/dashboard_screen.dart';
import 'package:repsystem/menus/repair_menu.dart';
import 'package:repsystem/screens/clients_list_screen.dart';
import 'package:repsystem/screens/settings_hub_screen.dart';
import 'package:repsystem/screens/reservation_screen.dart';
import 'package:repsystem/screens/backup_screen.dart';
import 'package:repsystem/auth_service.dart';
import 'package:repsystem/pos/pos_screen.dart';

class MainLayout extends StatelessWidget {
  const MainLayout({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.bolt, color: Color(0xFF4285F4), size: 40),
                    const SizedBox(width: 12),
                    Text(
                      "RepSystem Admin",
                      style:
                          Theme.of(context).textTheme.headlineMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF202124),
                              ),
                    ),
                  ],
                ),
                const SizedBox(height: 48),
                Wrap(
                  spacing: 24,
                  runSpacing: 24,
                  alignment: WrapAlignment.center,
                  children: [
                    _MenuCard(
                      icon: Icons.dashboard,
                      label: "Dashboard",
                      subtitle: "Panel de control y estadísticas",
                      color: const Color(0xFF6366F1),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const DashboardScreen()),
                      ),
                    ),
                    _MenuCard(
                      icon: Icons.build,
                      label: "Reparaciones",
                      subtitle: "Órdenes, inventario y flujo de trabajo",
                      color: const Color(0xFFF59E0B),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const RepairPage(showAppBar: true)),
                      ),
                    ),
                    _MenuCard(
                      icon: Icons.people,
                      label: "Clientes",
                      subtitle: "Gestión de clientes y contactos",
                      color: const Color(0xFF10B981),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const ClientsListScreen()),
                      ),
                    ),
                    _MenuCard(
                      icon: Icons.calendar_month,
                      label: "Reservaciones",
                      subtitle: "Agenda y reservas de servicio",
                      color: const Color(0xFF8B5CF6),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) =>
                                const ReservationManagementScreen()),
                      ),
                    ),
                    _MenuCard(
                      icon: Icons.backup,
                      label: "Data Backup",
                      subtitle: "Respaldo y exportación de datos",
                      color: const Color(0xFF009688),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const BackupScreen()),
                      ),
                    ),
                    _MenuCard(
                      icon: Icons.point_of_sale,
                      label: "POS",
                      subtitle: "Punto de venta y recargas de saldo",
                      color: const Color(0xFF059669),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(builder: (_) => const POSScreen()),
                      ),
                    ),
                    _MenuCard(
                      icon: Icons.settings,
                      label: "Configuración",
                      subtitle: "Ajustes del sistema y preferencias",
                      color: const Color(0xFFEF4444),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                            builder: (_) => const SettingsHubScreen()),
                      ),
                    ),
                    _MenuCard(
                      icon: Icons.logout,
                      label: "Cerrar Sesión",
                      subtitle: "Salir del sistema",
                      color: const Color(0xFF6B7280),
                      onTap: () {
                        showDialog(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: const Text("Cerrar Sesión"),
                            content: const Text(
                                "¿Estás seguro de que deseas cerrar sesión?"),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(ctx),
                                child: const Text("Cancelar"),
                              ),
                              FilledButton(
                                onPressed: () {
                                  AuthService().logout();
                                  Navigator.pop(ctx);
                                  Navigator.pushNamedAndRemoveUntil(
                                    context,
                                    '/login',
                                    (route) => false,
                                  );
                                },
                                child: const Text("Cerrar Sesión"),
                              ),
                            ],
                          ),
                        );
                      },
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

class _MenuCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String subtitle;
  final Color color;
  final VoidCallback onTap;

  const _MenuCard({
    required this.icon,
    required this.label,
    required this.subtitle,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 260,
      height: 200,
      child: Card(
        elevation: 4,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: color.withValues(alpha: 0.3), width: 2),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Icon(icon, color: color, size: 40),
                ),
                const SizedBox(height: 16),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  subtitle,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF5F6368),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
