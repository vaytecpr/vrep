import 'dart:convert';
import 'package:material_ui/material_ui.dart';
import 'package:repsystem/theme.dart';
import 'package:repsystem/mysql_direct_service.dart';
import 'package:repsystem/auth_service.dart';
import 'package:repsystem/app_config.dart';
import 'package:repsystem/workflow_stepper/service_detail_step.dart';
import 'package:repsystem/workflow_stepper/final_report_step.dart';
import 'package:repsystem/workflow_stepper/virus_removal_step.dart';
import 'package:repsystem/workflow_stepper/hardware_diagnostic_step.dart';
import 'package:repsystem/workflow_stepper/os_preparation_step.dart';
import 'package:repsystem/workflow_stepper/tune_up_step.dart';
import 'package:repsystem/workflow_stepper/software_installation_step.dart';
import 'package:repsystem/workflow_stepper/hardware_installation_step.dart';
import 'package:repsystem/workflow_stepper/microsoldering_step.dart';
import 'package:repsystem/workflow_stepper/assembly_step.dart';
import 'package:repsystem/workflow_stepper/data_backup_step.dart';
import 'package:repsystem/workflow_stepper/post_op_step.dart';

class RepairWorkflowStepper extends StatefulWidget {
  final String orderId;
  final String deviceName;
  final Map<String, bool>? initialServices;
  final Map<String, dynamic>? initialData;
  final int? initialStep;
  // Cuando es true, el stepper se renderiza sin su propio Dialog/Scaffold, para ser embebido en otro widget.
  final bool isEmbedded;

  const RepairWorkflowStepper({
    super.key,
    required this.orderId,
    required this.deviceName,
    this.initialServices,
    this.initialData,
    this.initialStep,
    this.isEmbedded = false,
  });

  @override
  State<RepairWorkflowStepper> createState() => _RepairWorkflowStepperState();
}

class _RepairWorkflowStepperState extends State<RepairWorkflowStepper> {
  late int _currentStep;
  final bool _isLoading = false;
  final Map<String, dynamic> _workflowData = {};
  List<String> _intakeImages = [];
  bool _hasUnsavedChanges = false;
  bool _isDiscarding = false;
  bool _isFinishing = false;

  @override
  void initState() {
    super.initState();
    _currentStep = widget.initialStep ?? 0;
    _workflowData['orderId'] = widget.orderId;
    _workflowData['deviceName'] = widget.deviceName;
    _workflowData.addAll(widget.initialData ?? {});
    if (widget.initialServices != null && widget.initialServices!.isNotEmpty) {
      _workflowData['selectedServices'] =
          Map<String, bool>.from(widget.initialServices!);
    }
    _loadDraft().then((_) => _loadIntakeImages());
  }

  Future<void> _loadDraft() async {
    try {
      final res = await MySQLDirectService().query(
          "SELECT notes FROM `orders` WHERE orderId = :id",
          {'id': widget.orderId});

      if (res.isEmpty) {
        return;
      }
      final notes = res.first['notes']?.toString() ?? '';
      if (notes.startsWith('DRAFT_WORKFLOW:')) {
        final jsonPart = notes.replaceFirst('DRAFT_WORKFLOW:', '').trim();
        final Map<String, dynamic> draft = jsonDecode(jsonPart);
        setState(() {
          try {
            if (draft['data'] is Map) {
              _workflowData.addAll(Map<String, dynamic>.from(draft['data']));
            }
            if (draft['step'] is int) {
              _currentStep = draft['step'];
            }
          } catch (e) {
            debugPrint('Error applying draft data: $e');
          }
        });
      }
    } catch (e) {
      debugPrint('Error loading draft for order ${widget.orderId}: $e');
    }
  }

  Future<void> _loadIntakeImages() async {
    try {
      // Cargamos tanto la imagen principal como la galería de la orden
      final mainImgRes = await MySQLDirectService().query(
          "SELECT deviceImage FROM `orders` WHERE orderId = :id",
          {'id': widget.orderId});
      final galleryRes = await MySQLDirectService().query(
          "SELECT imageUrl FROM `order_images` WHERE orderId = :id",
          {'id': widget.orderId});

      setState(() {
        _intakeImages =
            galleryRes.map((e) => e['imageUrl'].toString()).toList();
        final mainImg =
            mainImgRes.isNotEmpty ? mainImgRes.first['deviceImage'] : null;
        if (mainImg != null && !_intakeImages.contains(mainImg)) {
          _intakeImages.insert(0, mainImg.toString());
        }
      });
    } catch (e) {
      debugPrint("Error loading intake images for workflow: $e");
    }
  }

  List<String> _getSelectedServiceNames() {
    final dynamic servicesObj = _workflowData['selectedServices'];
    if (servicesObj is Map) {
      return servicesObj.entries
          .where((e) => e.value == true)
          .map((e) => e.key.toString())
          .toList();
    }
    return [];
  }

  List<String> _getStepLabels() {
    final List<String> labels = [];
    labels.addAll(AppConfig().services);
    labels.add("Post Op");
    labels.add("Finalize");
    return labels;
  }

  bool _isStepCompleted(int index, List<String> labels) {
    final label = labels[index];
    final norm = label.toLowerCase();

    if (norm.contains("finalize")) return false;
    if (norm.contains("post op")) {
      return _workflowData.containsKey('postOpResults');
    }

    // Para los servicios dinámicos, verificamos si existe la llave de detalles o notas
    return _workflowData.containsKey('details_$label') ||
        _workflowData.containsKey('notes_$label');
  }

  void _saveStepData(Map<String, dynamic> stepData) {
    setState(() {
      _workflowData.addAll(stepData);
    });
    _hasUnsavedChanges = true; // Mark as having unsaved changes
    // Save immediately to database instead of just draft
    _saveDraft();
  }

  void _backStep() {
    setState(() {
      if (_currentStep > 0) {
        _currentStep--;
      }
    });
    _hasUnsavedChanges = false;
    _saveDraft();
  }

  Future<void> _saveDraft() async {
    if (_isDiscarding) {
      return;
    }
    try {
      final draft = {
        'step': _currentStep,
        'data': _workflowData,
        'isDraft': true,
      };
      final jsonDraft = jsonEncode(draft);

      await MySQLDirectService().execute(
          "UPDATE orders SET notes = :notes, updatedAt = NOW() WHERE orderId = :id",
          {
            'notes': "DRAFT_WORKFLOW: $jsonDraft",
            'id': widget.orderId,
          });
      _hasUnsavedChanges = false;
    } catch (e) {
      debugPrint("Error saving draft: $e");
    }
  }

  Future<void> _finishWorkflow() async {
    _isFinishing = true;
    _hasUnsavedChanges = false;

    // Guardar borrador con status final antes de cerrar
    await _saveDraft();

    // Guardar datos del Final Report (finalStatus y finalResult)
    final finalStatus = _workflowData['finalStatus']?.toString() ?? 'completed';
    final finalResult = _workflowData['finalResult']?.toString() ?? '';

    // Cerrar el modal del Final Report y el workflow inmediatamente
    // para que el usuario no vea el estado de carga
    if (!mounted) return;
    final navigator = Navigator.of(context, rootNavigator: true);
    navigator.pop(); // Cierra el dialog del Final Report
    navigator.pop(true); // Vuelve a la pantalla de reparaciones

    // Ejecutar las operaciones de BD en segundo plano
    List<String> selectedServices = [];
    String allParts = "";
    // ignore: unused_local_variable
    bool dbSuccess = false;

    try {
      // Resolver el orderId numérico (widget.orderId puede ser orderNumber como "VT-001")
      String numericOrderId = widget.orderId;
      if (RegExp(r'^VT-?\d+').hasMatch(widget.orderId)) {
        final orderRes = await MySQLDirectService().query(
            "SELECT orderId FROM `orders` WHERE orderNumber = :onr LIMIT 1",
            {'onr': widget.orderId});
        if (orderRes.isNotEmpty) {
          numericOrderId = orderRes.first['orderId'].toString();
        } else {
          debugPrint(
              "Could not resolve orderNumber ${widget.orderId} to numeric orderId");
          throw Exception("Order not found: ${widget.orderId}");
        }
      }

      selectedServices = _getSelectedServiceNames();

      // Construir el reporte técnico uniendo todos los pasos dinámicos
      String technicalNotes = "TECHNICAL REPORT SUMMARY:\n\n";

      for (var service in selectedServices) {
        final details = _workflowData['details_$service'] ?? {};
        final notes = details['notes'] ?? 'No notes provided.';
        final parts = details['parts'] ?? '';

        technicalNotes += "● $service:\n   $notes\n\n";
        if (parts.isNotEmpty) {
          allParts += (allParts.isEmpty ? "" : ", ") + parts;
        }
      }

      // Añadir Post Op al reporte final
      if (_workflowData['postOpResults'] != null) {
        technicalNotes += "● POST OP QUALITY CHECK COMPLETED\n\n";
      }

      // Mapear el finalStatus al ENUM de repairs (completed, partial, failed, pending_parts)
      final String rawFinalStatus = finalStatus.toLowerCase();
      String repairStatus;
      switch (rawFinalStatus) {
        case 'completed':
        case 'delivered':
          repairStatus = 'completed';
          break;
        case 'on_hold':
          repairStatus = 'pending_parts';
          break;
        case 'cancelled':
          repairStatus = 'failed';
          break;
        default:
          repairStatus = 'partial';
      }

      // Resolver technicianId válido para la FK
      String resolvedTechId = AuthService().currentUser?.userId ?? '';
      if (resolvedTechId.isEmpty) {
        final adminRes = await MySQLDirectService()
            .query("SELECT userId FROM users WHERE role = 'admin' LIMIT 1");
        if (adminRes.isNotEmpty) {
          resolvedTechId = adminRes.first['userId'].toString();
        } else {
          // Fallback: cualquier usuario activo
          final anyUserRes = await MySQLDirectService()
              .query("SELECT userId FROM users WHERE isActive = 1 LIMIT 1");
          if (anyUserRes.isNotEmpty) {
            resolvedTechId = anyUserRes.first['userId'].toString();
          } else {
            throw Exception(
                "No active users found in the system. Cannot assign technician to repair.");
          }
        }
      }

      // 1. Insertar en el historial de reparaciones (usando numericOrderId)
      await MySQLDirectService().execute(
          "INSERT INTO repairs (orderId, technicianId, repairType, description, repairStatus, result, repairDate) "
          "VALUES (:oId, :tId, :type, :desc, :stat, :res, NOW())",
          {
            'oId': numericOrderId,
            'tId': resolvedTechId,
            'type': selectedServices.isNotEmpty
                ? selectedServices.first
                : 'General',
            'desc': technicalNotes,
            'stat': repairStatus,
            'res': finalResult,
          });

      // 2. Actualizar la orden principal (usando widget.orderId que puede ser orderNumber o numeric)
      String updateWhere = "orderId = :oId";
      Map<String, dynamic> updateParams = {'oId': numericOrderId};
      // Si el orderId original ya no es numérico, intentamos también por orderNumber
      if (RegExp(r'^VT-?\d+').hasMatch(widget.orderId)) {
        updateWhere = "orderNumber = :oNum";
        updateParams = {'oNum': widget.orderId};
      }
      await MySQLDirectService().execute(
          "UPDATE orders SET status = :stat, partsUsed = :parts, notes = :notes, updatedAt = NOW() WHERE $updateWhere",
          {
            'stat': finalStatus,
            'parts': allParts,
            'notes': technicalNotes.length > 500
                ? technicalNotes.substring(0, 500)
                : technicalNotes,
            ...updateParams,
          });

      // 3. Save child records for each service
      await _saveChildRecords(selectedServices);

      _hasUnsavedChanges = false;
      dbSuccess = true;
      debugPrint("Workflow completed successfully for order ${widget.orderId}");
    } catch (e) {
      debugPrint("Error saving workflow: $e");
      // Re-throw to allow caller to handle - but we already closed dialogs
      // Try to show error via snackbar if context is still available
      try {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
                content: Text("Error saving workflow: $e"),
                backgroundColor: Colors.red),
          );
        }
      } catch (_) {}
    }

    // Nota: La impresión del reporte se hace desde la card de reparación
    // en la pantalla de Reparaciones, cuando la orden está completada.
  }

  Future<void> _saveChildRecords(List<String> selectedServices) async {
    // Save microsoldering data and other service details to their respective tables
    for (var service in selectedServices) {
      final details = _workflowData['details_$service'];
      if (details != null) {
        // Handle specific service types that need child records
        if (service.toLowerCase().contains('microsoldering')) {
          await _saveMicrosolderingDetails(service, details);
        }
        // Add other service-specific saving logic here as needed
      }
    }
  }

  Future<void> _saveMicrosolderingDetails(
      String serviceName, Map<String, dynamic> details) async {
    try {
      // Check if we already have a record for this microsoldering task
      final existing = await MySQLDirectService().query(
          "SELECT id FROM microsoldering_details WHERE orderId = :orderId AND service_name = :serviceName LIMIT 1",
          {
            'orderId': widget.orderId,
            'serviceName': serviceName,
          });

      if (existing.isNotEmpty) {
        // Update existing record
        await MySQLDirectService().execute(
            "UPDATE microsoldering_details SET difficulty = :difficulty, component = :component, capacity = :capacity, quantity = :quantity, notes = :notes, raw_notes = :rawNotes WHERE id = :id",
            {
              'difficulty': details['difficulty'],
              'component': details['component'],
              'capacity': details['capacity'],
              'quantity': details['quantity'],
              'notes': details['notes'],
              'rawNotes': details['raw_notes'],
              'id': existing.first['id']
            });
      } else {
        // Insert new record
        await MySQLDirectService().execute(
            "INSERT INTO microsoldering_details (orderId, service_name, difficulty, component, capacity, quantity, notes, raw_notes, created_at) VALUES (:orderId, :serviceName, :difficulty, :component, :capacity, :quantity, :notes, :rawNotes, NOW())",
            {
              'orderId': widget.orderId,
              'serviceName': serviceName,
              'difficulty': details['difficulty'],
              'component': details['component'],
              'capacity': details['capacity'],
              'quantity': details['quantity'],
              'notes': details['notes'],
              'rawNotes': details['raw_notes']
            });
      }
    } catch (e) {
      debugPrint("Error saving microsoldering details: $e");
    }
  }

  Future<void> _confirmExit() async {
    if (!_hasUnsavedChanges) {
      Navigator.pop(context);
      return;
    }

    final result = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text("Unsaved Changes"),
        content: const Text(
            "You have changes in the final report. Do you want to save your progress before leaving?"),
        actions: [
          TextButton(
            onPressed: () {
              _isDiscarding = true;
              Navigator.pop(dialogContext, 'exit');
            },
            child: const Text("DISCARD", style: TextStyle(color: Colors.red)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, 'cancel'),
            child: const Text("CANCEL"),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, 'save'),
            child: const Text("SAVE & EXIT"),
          ),
        ],
      ),
    );

    if (result == 'save') {
      await _saveDraft();
      if (mounted) {
        Navigator.pop(context);
      }
    } else if (result == 'exit') {
      if (mounted) {
        Navigator.pop(context);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.isEmbedded) {
      // Si está embebido, solo devuelve el contenido para que el padre lo gestione.
      return _buildContent();
    }

    _getStepLabels();

    return PopScope(
      canPop: !_hasUnsavedChanges,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) {
          return;
        }
        await _confirmExit();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text("Gestión de Reparación: ${widget.deviceName}",
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold)),
              const Text("WORKFLOW DASHBOARD",
                  style: TextStyle(
                      fontSize: 10,
                      color: AppColors.googleBlue,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1)),
            ],
          ),
          backgroundColor: Colors.white,
          elevation: 1,
          automaticallyImplyLeading: false,
          actions: [
            TextButton.icon(
              onPressed: () async {
                final navigator = Navigator.of(context);
                await _saveDraft();
                if (mounted) {
                  navigator.pop();
                }
              },
              icon: const Icon(Icons.save_outlined, size: 20),
              label: const Text("Save Draft",
                  style: TextStyle(fontWeight: FontWeight.w900, fontSize: 13)),
            ),
            const SizedBox(width: 8),
            IconButton(
              onPressed: _confirmExit,
              icon: const Icon(Icons.close),
            ),
          ],
        ),
        body: _buildContent(),
      ),
    );
  }

  Widget _buildContent() {
    final labels = _getStepLabels();
    return Column(
      children: [
        // Galería de Referencia (Fotos de Ingreso)
        if (_intakeImages.isNotEmpty) _buildIntakeImagesBar(),

        // Dashboard de Tarjetas en lugar de Stepper
        Expanded(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator())
              : Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: GridView.builder(
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                      maxCrossAxisExtent: 280,
                      childAspectRatio: 1.3,
                      crossAxisSpacing: 20,
                      mainAxisSpacing: 20,
                    ),
                    itemCount: labels.length,
                    itemBuilder: (context, index) {
                      final label = labels[index];
                      final isCompleted = _isStepCompleted(index, labels);
                      final isFinalize =
                          label.toLowerCase().contains("finalize");
                      final isPostOp =
                          label.toLowerCase().contains("post op") ||
                              label.toLowerCase().contains("quality check");

                      // Determinar si el servicio está seleccionado (los pasos fijos siempre lo están)
                      bool isSelected = true;
                      if (!isPostOp && !isFinalize) {
                        final services = _workflowData['selectedServices'];
                        isSelected = services is Map && services[label] == true;
                      }

                      return _buildStepCard(
                          index, label, isCompleted, isFinalize, isSelected);
                    },
                  ),
                ),
        ),
      ],
    );
  }

  void _toggleService(String label) {
    setState(() {
      // Creamos una copia del mapa actual para asegurar que el estado se actualice correctamente
      final services =
          Map<String, dynamic>.from(_workflowData['selectedServices'] ?? {});
      final bool currentVal = services[label] == true;
      services[label] = !currentVal;
      _workflowData['selectedServices'] = services;
    });
    // Guardamos automáticamente el borrador con la nueva selección
    _saveDraft();
  }

  Widget _buildStepCard(int index, String label, bool isCompleted,
      bool isFinalize, bool isSelected) {
    // Si no está seleccionado, usamos un gris muy tenue. Si está seleccionado pero no completo, usamos gris oscuro o azul.
    Color mainColor = !isSelected
        ? Colors.grey.shade300
        : (isFinalize
            ? AppColors.googleBlue
            : (isCompleted ? Colors.green : Colors.grey.shade600));

    final isPostOp = label.toLowerCase().contains("post op") ||
        label.toLowerCase().contains("quality check");
    final canToggle = !isPostOp && !isFinalize;

    // Obtener lista de fotos para el badge y la galería
    List<String> serviceImages = [];
    if (isSelected) {
      if (isPostOp) {
        final imgs = _workflowData['postOpImages'];
        if (imgs is List) {
          serviceImages = List<String>.from(imgs);
        } else if (imgs is String && imgs.isNotEmpty) {
          serviceImages =
              imgs.split(',').where((s) => s.trim().isNotEmpty).toList();
        }
      } else if (!isFinalize) {
        final details = _workflowData['details_$label'];
        if (details is Map && details['images'] != null) {
          final imgs = details['images'];
          if (imgs is List) {
            serviceImages = List<String>.from(imgs);
          } else if (imgs is String && imgs.isNotEmpty) {
            serviceImages =
                imgs.split(',').where((s) => s.trim().isNotEmpty).toList();
          }
        }
      }
    }
    int imageCount = serviceImages.length;

    // Determinar si el servicio tiene un estado "exitoso" para el color del badge
    bool isServiceSuccess = false;
    if (label.toLowerCase().contains("virus")) {
      final details = _workflowData['details_$label'];
      isServiceSuccess = details is Map && details['scan_complete'] == true;
    } else if (label.toLowerCase().contains("hardware")) {
      final details = _workflowData['details_$label'];
      isServiceSuccess = details is Map &&
          (details['serial_number']?.toString().trim().isNotEmpty ?? false);
    } else if (label.toLowerCase().contains("os")) {
      final details = _workflowData['details_$label'];
      isServiceSuccess = details is Map &&
          (details['os_version']?.toString().isNotEmpty ?? false) &&
          (details['serial_number']?.toString().trim().isNotEmpty ?? false);
    }

    // Lógica específica para Microsoldering
    if (label.toLowerCase().contains("microsoldering")) {
      final details = _workflowData['details_$label'];
      isServiceSuccess = details is Map && details['difficulty'] != null;
    }

    Color badgeColor = isServiceSuccess ? Colors.green : AppColors.googleBlue;
    if (label.toLowerCase().contains("microsoldering")) {
      final details = _workflowData['details_$label'];
      if (details is Map && details['difficulty'] == 'Alto') {
        badgeColor = Colors.red;
      } else if (details is Map && details['difficulty'] == 'Medio') {
        badgeColor = Colors.orange;
      }
    }

    bool shouldBlink = false;
    if (label.toLowerCase().contains("microsoldering")) {
      final details = _workflowData['details_$label'];
      if (details is Map &&
          details['difficulty'] == 'Alto' &&
          imageCount == 0) {
        shouldBlink = true;
      }
    }

    return InkWell(
      onTap: isSelected ? () => _openStepModal(index) : null,
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
              color: (isSelected && isCompleted)
                  ? Colors.green
                  : AppColors.borderGrey,
              width: (isSelected && isCompleted) ? 2 : 1),
          boxShadow: [
            BoxShadow(
                color: mainColor.withValues(alpha: 0.1),
                blurRadius: 10,
                offset: const Offset(0, 4)),
          ],
        ),
        child: Stack(
          children: [
            if (canToggle)
              Positioned(
                top: 4,
                right: 4,
                child: IconButton(
                  onPressed: () => _toggleService(label),
                  icon: Icon(
                    isSelected ? Icons.check_box : Icons.add_box_outlined,
                    color: isSelected ? Colors.green : Colors.grey,
                    size: 22,
                  ),
                  tooltip:
                      isSelected ? "Quitar de la orden" : "Agregar a la orden",
                ),
              ),
            if (imageCount > 0 || isServiceSuccess)
              Positioned(
                top: 10,
                left: 10,
                child: _wrapBlink(
                  shouldBlink,
                  GestureDetector(
                    onTap: imageCount > 0
                        ? () => _openImageViewer(
                            serviceImages, 0, 'service_img_${label}_')
                        : null,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: badgeColor,
                        borderRadius: BorderRadius.circular(10),
                        boxShadow: [
                          BoxShadow(
                              color: Colors.black.withValues(alpha: 0.2),
                              blurRadius: 4,
                              offset: const Offset(0, 2)),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                              (isServiceSuccess && imageCount == 0)
                                  ? Icons.check
                                  : Icons.photo_library_outlined,
                              color: Colors.white,
                              size: 12),
                          if (imageCount > 0) ...[
                            const SizedBox(width: 4),
                            Text("$imageCount",
                                style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold)),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: mainColor.withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      !isSelected
                          ? Icons.remove_circle_outline
                          : (isFinalize
                              ? Icons.assignment_turned_in
                              : (isCompleted
                                  ? Icons.check_circle
                                  : Icons.edit_note)),
                      color: isSelected ? mainColor : Colors.grey.shade400,
                      size: 30,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    label.toUpperCase(),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: !isSelected
                            ? Colors.grey
                            : (isFinalize
                                ? AppColors.googleBlue
                                : AppColors.textPrimary)),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    !isSelected
                        ? "NO SELECCIONADO"
                        : (isCompleted
                            ? "COMPLETADO"
                            : (isFinalize ? "LISTO" : "PENDIENTE")),
                    style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        color: isSelected ? mainColor : Colors.grey.shade400),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _wrapBlink(bool condition, Widget child) {
    if (condition) return _BlinkingBadge(child: child);
    return child;
  }

  void _openStepModal(int index) {
    setState(() => _currentStep = index);

    showDialog(
      context: context,
      barrierDismissible: true,
      builder: (dialogContext) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        insetPadding: const EdgeInsets.symmetric(horizontal: 40, vertical: 40),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 800, maxHeight: 900),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: Scaffold(
              appBar: AppBar(
                title: Text(_getStepLabels()[index].toUpperCase(),
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.bold)),
                automaticallyImplyLeading: false,
                actions: [
                  TextButton.icon(
                    onPressed: () async {
                      // Nota: El guardado aquí depende de que el widget hijo sincronice datos
                      // o use handleNext. Para FinalReportStep se maneja abajo.
                      await _saveDraft();
                      if (dialogContext.mounted) Navigator.pop(dialogContext);
                    },
                    icon: const Icon(Icons.save_outlined, size: 18),
                    label:
                        const Text("GUARDAR", style: TextStyle(fontSize: 12)),
                  ),
                  IconButton(
                      onPressed: () => Navigator.pop(dialogContext),
                      icon: const Icon(Icons.close))
                ],
              ),
              body: _getStepWidget(isModal: true),
            ),
          ),
        ),
      ),
    );
  }

  // Actualizamos el selector de widgets para manejar el cierre del modal
  Widget _getStepWidget({bool isModal = false}) {
    final labels = _getStepLabels();
    final currentLabel = labels[_currentStep];
    final normalizedLabel = currentLabel.toLowerCase().trim();

    // Wrapper para que al dar "Next" o "Back" dentro del modal, este se cierre
    void handleNext(Map<String, dynamic> data) {
      _saveStepData(data);
      if (isModal) Navigator.pop(context);
    }

    void handleBack() {
      if (isModal) {
        Navigator.pop(context);
      } else {
        _backStep();
      }
    }

    if (_currentStep == labels.length - 1 ||
        normalizedLabel.contains("finalize")) {
      return WorkflowFinalReportStep(
        onFinish: _finishWorkflow,
        onBack: handleBack,
        data: _workflowData,
        stepIndex: _currentStep + 1,
        totalSteps: labels.length,
        onSaveAndExit: (data) async {
          _workflowData
              .addAll(data); // Sincroniza los cambios locales antes de guardar
          await _saveDraft();
          if (mounted) Navigator.pop(context);
        },
      );
    } else if (normalizedLabel == "post op" ||
        normalizedLabel == "quality check") {
      return WorkflowPostOpStep(
        onNext: handleNext,
        onBack: handleBack,
        initialData: _workflowData,
      );
    } else {
      // Para los pasos dinámicos de servicios
      if (normalizedLabel.contains("virus")) {
        return WorkflowVirusRemovalStep(
          onNext: handleNext,
          onBack: handleBack,
          initialData: _workflowData,
          serviceName: currentLabel,
        );
      }
      if (normalizedLabel.contains("diagnostic")) {
        return WorkflowHardwareDiagnosticStep(
          onNext: handleNext,
          onBack: handleBack,
          initialData: _workflowData,
          serviceName: currentLabel,
        );
      }
      if (normalizedLabel.contains("os preparation") ||
          normalizedLabel.contains("os prep") ||
          normalizedLabel.contains("os installation") ||
          normalizedLabel.contains("os install")) {
        return WorkflowOSPreparationStep(
          onNext: handleNext,
          onBack: handleBack,
          initialData: _workflowData,
          serviceName: currentLabel,
        );
      }
      if (normalizedLabel.contains("tune up")) {
        return WorkflowTuneUpStep(
          onNext: handleNext,
          onBack: handleBack,
          initialData: _workflowData,
          serviceName: currentLabel,
        );
      }
      if (normalizedLabel.contains("software")) {
        return WorkflowSoftwareInstallationStep(
          onNext: handleNext,
          onBack: handleBack,
          initialData: _workflowData,
          serviceName: currentLabel,
        );
      }
      if (normalizedLabel.contains("hardware")) {
        return WorkflowHardwareInstallationStep(
          onNext: handleNext,
          onBack: handleBack,
          initialData: _workflowData,
          serviceName: currentLabel,
        );
      }
      if (normalizedLabel.contains("microsoldering")) {
        return WorkflowMicrosolderingStep(
          onNext: handleNext,
          onBack: handleBack,
          initialData: _workflowData,
          serviceName: currentLabel,
        );
      }
      if (normalizedLabel.contains("data backup") ||
          normalizedLabel.contains("backup")) {
        return WorkflowDataBackupStep(
          onNext: handleNext,
          onBack: handleBack,
          initialData: _workflowData,
          serviceName: currentLabel,
        );
      }
      if (normalizedLabel.contains("assembly")) {
        return WorkflowAssemblyStep(
          onNext: handleNext,
          onBack: handleBack,
          initialData: _workflowData,
          serviceName: currentLabel,
        );
      }
      return WorkflowServiceDetailStep(
        serviceName: currentLabel,
        onNext: handleNext,
        onBack: handleBack,
        initialData: _workflowData,
      );
    }
  }

  Widget _buildIntakeImagesBar() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        border: const Border(bottom: BorderSide(color: AppColors.borderGrey)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("INTAKE EVIDENCE (REFERENCE)",
              style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey,
                  letterSpacing: 1)),
          const SizedBox(height: 8),
          SizedBox(
            height: 60,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: _intakeImages.length,
              itemBuilder: (context, index) => Padding(
                padding: const EdgeInsets.only(right: 8.0),
                child: GestureDetector(
                  onTap: () =>
                      _openImageViewer(_intakeImages, index, 'intake_img_'),
                  child: Hero(
                    tag: 'intake_img_${_intakeImages[index]}',
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: Image.network(
                        _intakeImages[index],
                        width: 60,
                        height: 60,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Container(
                            width: 60,
                            height: 60,
                            color: Colors.grey[200],
                            child: const Icon(Icons.broken_image, size: 20)),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _openImageViewer(
      List<String> images, int startIndex, String heroPrefix) {
    final controller = PageController(initialPage: startIndex);
    showDialog(
        context: context,
        builder: (viewerContext) {
          return Dialog(
            backgroundColor: Colors.black87,
            insetPadding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              height: 600,
              child: Stack(
                children: [
                  PageView.builder(
                    controller: controller,
                    itemCount: images.length,
                    itemBuilder: (builderContext, index) {
                      final url = images[index];
                      return InteractiveViewer(
                        child: Center(
                          child: Hero(
                            tag: '$heroPrefix$url',
                            child: Image.network(
                              url,
                              fit: BoxFit.contain,
                              errorBuilder: (context, error, stackTrace) =>
                                  Container(
                                      color: Colors.grey[900],
                                      child: const Icon(Icons.broken_image,
                                          color: Colors.white, size: 48)),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                  Positioned(
                    right: 8,
                    top: 8,
                    child: IconButton(
                      icon: const Icon(Icons.close, color: Colors.white),
                      onPressed: () => Navigator.of(viewerContext).pop(),
                    ),
                  ),
                ],
              ),
            ),
          );
        });
  }

  @override
  void dispose() {
    // Sólo guardar borrador si NO estamos finalizando (evita pisar datos finales)
    if (!_isFinishing && !_isDiscarding) {
      _saveDraft();
    }
    super.dispose();
  }
}

class _BlinkingBadge extends StatefulWidget {
  final Widget child;
  const _BlinkingBadge({required this.child});

  @override
  State<_BlinkingBadge> createState() => _BlinkingBadgeState();
}

class _BlinkingBadgeState extends State<_BlinkingBadge>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 700),
      vsync: this,
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(opacity: _controller, child: widget.child);
  }
}
