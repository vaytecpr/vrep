import 'package:material_ui/material_ui.dart';
import 'package:repsystem/theme.dart';
import 'package:repsystem/app_config.dart';

class WorkflowServiceSelectionStep extends StatefulWidget {
  final Function(Map<String, dynamic>) onNext;
  final VoidCallback? onSaveAndExit;
  final VoidCallback? onChanged;
  final Map<String, dynamic> initialData;
  final int stepIndex;
  final int totalSteps;

  const WorkflowServiceSelectionStep({
    super.key,
    required this.onNext,
    this.onSaveAndExit,
    this.onChanged,
    required this.initialData,
    this.stepIndex = 1,
    this.totalSteps = 1,
  });

  @override
  State<WorkflowServiceSelectionStep> createState() =>
      _WorkflowServiceSelectionStepState();
}

class _WorkflowServiceSelectionStepState
    extends State<WorkflowServiceSelectionStep> {
  late Map<String, bool> _services;

  @override
  void initState() {
    super.initState();
    // Cargamos servicios previos o inicializamos por defecto
    _services = {};
    final dynamic saved = widget.initialData['selectedServices'];
    if (saved is Map) {
      saved.forEach((key, value) {
        _services[key.toString()] = value == true;
      });
    }

    // Aseguramos que los servicios por defecto estén en el mapa si no existen
    for (var service in AppConfig().services) {
      _services.putIfAbsent(service, () => false);
    }
  }

  bool get _allSelected =>
      _services.values.isNotEmpty && _services.values.every((v) => v == true);

  void _toggleAllServices() {
    final bool target = !_allSelected;
    setState(() {
      _services.updateAll((key, value) => target);
      widget.onChanged?.call();
    });
  }

  @override
  Widget build(BuildContext context) {
    final selectedCount = _services.values.where((v) => v).length;

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "STEP ${widget.stepIndex} OF ${widget.totalSteps}: WORKFLOW SETUP",
            style: const TextStyle(
                fontWeight: FontWeight.w900,
                letterSpacing: 0.5,
                color: AppColors.googleBlue),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  selectedCount == 0
                      ? "Choose the specific tasks to be performed for this order:"
                      : "You have configured $selectedCount service${selectedCount > 1 ? 's' : ''} for this repair.",
                  style: const TextStyle(
                      color: AppColors.textSecondary, fontSize: 14),
                ),
              ),
              TextButton.icon(
                onPressed: _toggleAllServices,
                icon: Icon(
                    _allSelected
                        ? Icons.deselect_outlined
                        : Icons.select_all_outlined,
                    size: 20),
                label: Text(_allSelected ? "DESELECT ALL" : "SELECT ALL",
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 32),
          Expanded(child: _buildServicePageView()),
          const SizedBox(height: 24),
          const Divider(),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              OutlinedButton.icon(
                onPressed: widget.onSaveAndExit ?? () => Navigator.pop(context),
                icon: const Icon(Icons.save_outlined),
                label: const Text("GUARDAR Y SALIR"),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.textSecondary,
                  side: BorderSide(
                      color: AppColors.borderGrey.withValues(alpha: 0.5)),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
              FilledButton.icon(
                onPressed: () {
                  widget.onNext({
                    'selectedServices': _services,
                  });
                },
                icon: const Icon(Icons.arrow_forward),
                label: const Text("CONTINUE TO DIAGNOSIS"),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.googleBlue,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildServicePageView() {
    final services = _services.keys.toList();
    return GridView.builder(
      padding: const EdgeInsets.only(bottom: 20),
      gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
        maxCrossAxisExtent:
            170, // Ancho máximo antes de crear una nueva columna
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 1.1, // Relación ancho/alto para mantenerlas compactas
      ),
      itemCount: services.length,
      itemBuilder: (context, index) => _buildServiceCard(services[index]),
    );
  }

  Widget _buildServiceCard(String label) {
    final bool selected = _services[label] == true;

    IconData icon = Icons.miscellaneous_services;
    final l = label.toLowerCase();
    if (l.contains('virus') || l.contains('malware')) {
      icon = Icons.coronavirus;
    } else if (l.contains('backup') || l.contains('respaldo')) {
      icon = Icons.backup;
    } else if (l.contains('hardware') ||
        l.contains('pieza') ||
        l.contains('instal')) {
      icon = Icons.memory;
    } else if (l.contains('software') ||
        l.contains('programa') ||
        l.contains('install')) {
      icon = Icons.download;
    } else if (l.contains('os') ||
        l.contains('system') ||
        l.contains('sistema')) {
      icon = Icons.desktop_windows;
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () {
          setState(() {
            _services[label] = !selected;
            widget.onChanged?.call();
          });
        },
        child: Container(
          decoration: BoxDecoration(
            color: selected ? null : Colors.white,
            gradient: selected
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      AppColors.googleBlue.withValues(alpha: 0.18),
                      AppColors.googleBlue.withValues(alpha: 0.04),
                    ],
                  )
                : null,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: selected
                  ? AppColors.googleBlue
                  : AppColors.borderGrey.withValues(alpha: 0.5),
              width: selected ? 2 : 1,
            ),
          ),
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                decoration: BoxDecoration(
                  color: selected
                      ? AppColors.googleBlue
                      : Colors.grey.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                padding: const EdgeInsets.all(8),
                child: Icon(icon,
                    color: selected ? Colors.white : Colors.grey[700],
                    size: 20),
              ),
              const SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  color:
                      selected ? AppColors.googleBlue : AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              AnimatedOpacity(
                opacity: selected ? 1 : 0,
                duration: const Duration(milliseconds: 180),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: AppColors.googleBlue,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text(
                    'Selected',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 9,
                        fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
