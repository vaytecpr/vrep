import 'package:material_ui/material_ui.dart';
import 'dart:ui';
import 'package:repsystem/neworderstepper/client_search.dart';
import 'package:repsystem/neworderstepper/client_contactpref.dart';
import 'package:repsystem/neworderstepper/device_details.dart';
import 'package:repsystem/neworderstepper/service_conditions.dart';
import 'package:repsystem/neworderstepper/photo_step.dart';
import 'package:repsystem/neworderstepper/data_service.dart';
import 'package:repsystem/neworderstepper/order_summary.dart';
import 'package:repsystem/theme.dart';
import 'package:repsystem/auth_service.dart';
import 'package:repsystem/mysql_direct_service.dart';
import 'package:repsystem/app_config.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NewOrderStepper extends StatefulWidget {
  final Map<String, dynamic>? initialClientData;

  const NewOrderStepper({super.key, this.initialClientData});

  @override
  State<NewOrderStepper> createState() => _NewOrderStepperState();
}

class _NewOrderStepperState extends State<NewOrderStepper> {
  int _currentStep = 0;
  bool _isLoading = false;
  bool _isInfoExpanded = true;

  // Objeto para consolidar toda la información de la nueva orden
  final Map<String, dynamic> _orderData = {};

  @override
  void initState() {
    super.initState();
    _loadExpansionPreference();
    if (widget.initialClientData != null) {
      _orderData.addAll(widget.initialClientData!);
      // Si ya viene con un dispositivo pre-seleccionado, saltamos al paso de diagnóstico
      _currentStep = _orderData.containsKey('deviceId') ? 3 : 2;
    }
  }

  Future<void> _loadExpansionPreference() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _isInfoExpanded = prefs.getBool('stepper_info_expanded') ?? true;
      });
    }
  }

  int _getTotalSteps() {
    // Agregamos el paso de fotos siempre. Total con backup: 7, sin backup: 6
    return (_orderData['dataBackup'] == true) ? 7 : 6;
  }

  Future<void> _nextStep(Map<String, dynamic> stepData) async {
    // Normalizar datos si estamos en el paso de búsqueda de cliente (Paso 0)
    if (_currentStep == 0) {
      // A veces los resultados de la base de datos vienen con la llave 'id' en lugar de 'clientId'
      final clientId = stepData['clientId'] ?? stepData['id'];

      // Solo limpiamos la orden si realmente vamos a registrar un cliente nuevo desde cero
      if (clientId == null && stepData['firstName'] == null) {
        _orderData.clear();
      } else if (clientId != null) {
        // Si se seleccionó un cliente existente, aseguramos que el ID esté presente
        stepData['clientId'] = clientId;
        // Mapeamos campos de la base de datos a los nombres de variables usados en el Stepper/Resumen
        if (stepData.containsKey('primaryPhone')) {
          stepData['phoneNumber'] = stepData['primaryPhone'];
        }
        if (stepData.containsKey('address')) {
          stepData['address1'] = stepData['address'];
        }
      }
    }

    _orderData.addAll(stepData);

    if (_currentStep == 0 && _orderData['clientId'] != null) {
      setState(() => _isLoading = true);
      try {
        final devices = await MySQLDirectService().query(
            "SELECT * FROM devices WHERE clientId = :cId",
            {'cId': _orderData['clientId']});
        _orderData['clientDevices'] = devices;
      } catch (e) {
        debugPrint("Error fetching client devices: $e");
      }

      // Si el resultado de búsqueda traía nombres, los aseguramos en el objeto global
      if (stepData['firstName'] != null) {
        _orderData['firstName'] = stepData['firstName'];
      }
      if (stepData['lastName'] != null) {
        _orderData['lastName'] = stepData['lastName'];
      }

      // Siempre agregamos los datos del paso actual
      _orderData.addAll(stepData);

      setState(() {
        _isLoading = false;
        _currentStep = 2;
      });
    } else if (_currentStep == 2 && stepData['deviceId'] != null) {
      // Si seleccionó un dispositivo existente, recuperamos sus detalles para la orden
      final int dId = int.tryParse(stepData['deviceId'].toString()) ?? 0;
      if (dId != 0 && _orderData['clientDevices'] != null) {
        final device = (_orderData['clientDevices'] as List).firstWhere(
          (d) => d['deviceId'] == dId,
          orElse: () => null,
        );
        if (device != null) {
          _orderData['brand'] = device['brand'];
          _orderData['model'] = device['model'];
          _orderData['serial'] = device['serialNumber'];
        }
      }
      _orderData.addAll(stepData);
      setState(() => _currentStep++);
    } else if (_currentStep < _getTotalSteps() - 1) {
      setState(() {
        _currentStep++;
      });
    }
  }

  void _backStep() {
    setState(() {
      if (_currentStep == 2 && _orderData['clientId'] != null) {
        _currentStep = 0;
      } else if (_currentStep > 0) {
        _currentStep--;
      }
    });
  }

  Future<void> _finishOrder() async {
    setState(() => _isLoading = true);
    try {
      final clientId = _orderData['clientId'] ?? await _ensureClientExists();
      // Validate that clientId was actually created before proceeding
      if (clientId.isEmpty) {
        throw Exception(
            "Failed to create or find client. Cannot proceed with order.");
      }

      int deviceId = _orderData['deviceId'] ?? 0;
      final orderId = await _generateNextOrderId();

      // NUEVA LÓGICA: Evitar duplicados de dispositivos por Número de Serie
      if (deviceId == 0 &&
          (_orderData['serial']?.toString().isNotEmpty ?? false)) {
        final existingDevice = await MySQLDirectService().query(
          "SELECT deviceId FROM devices WHERE clientId = :cId AND serialNumber = :sn LIMIT 1",
          {'cId': clientId, 'sn': _orderData['serial']},
        );
        if (existingDevice.isNotEmpty) {
          deviceId =
              int.tryParse(existingDevice.first['deviceId'].toString()) ?? 0;
        }
      }

      // 1. Si el dispositivo es nuevo (no seleccionado de la lista), lo creamos primero para obtener su ID
      if (deviceId == 0) {
        await MySQLDirectService().execute(
          "INSERT INTO devices (clientId, deviceType, brand, model, serialNumber, description, deviceCondition, problem, password, createdAt, updatedAt) "
          "VALUES (:cId, :dType, :brand, :model, :serial, :desc, 'unknown', :prob, :pwd, NOW(), NOW())",
          {
            'cId': clientId,
            'dType': _orderData['deviceType'] ?? '',
            'brand': _orderData['brand'] ?? '',
            'model': _orderData['model'] ?? '',
            'serial': _orderData['serial'] ?? '',
            'desc': _orderData['problem'] ?? '',
            'prob': _orderData['problem'] ?? '',
            'pwd': _orderData['password'] ?? '',
          },
        );

        final lastDev =
            await MySQLDirectService().query("SELECT LAST_INSERT_ID() AS id");
        if (lastDev.isNotEmpty) {
          deviceId = int.tryParse(lastDev.first['id'].toString()) ?? 0;
        }
      }

      // 2. Preparamos los nombres de referencia y ejecutamos el INSERT perfectamente alineado
      final String dName =
          "${_orderData['brand'] ?? ''} ${_orderData['model'] ?? ''}".trim();
      final String cName =
          "${_orderData['firstName'] ?? ''} ${_orderData['lastName'] ?? ''}"
              .trim();

      // Fallbacks de seguridad si el objeto _orderData no tiene los campos esperados
      final String finalDeviceName = dName.isNotEmpty
          ? dName
          : (_orderData['deviceType'] ?? "Unknown Device");
      final String finalCustomerName =
          cName.isNotEmpty ? cName : "Unknown Client";

      final result = await MySQLDirectService().execute(
        "INSERT INTO `orders` ("
        "  clientId, deviceId, technicianId, orderNumber, deviceName, customerName, "
        "  problem, deviceCondition, serviceType, `status`, hasBackup, backupNotes, "
        "  accessories, backupScope, targetMedia, `deviceImage`, createdAt, updatedAt"
        ") VALUES ("
        "  :cId, :dId, :tId, :oNum, :dName, :custName, "
        "  :prob, :dCond, :sType, 'pending', :hasBackup, :backupNotes, "
        "  :accessories, :backupScope, :targetMedia, :images, NOW(), NOW()"
        ")",
        {
          'cId': clientId,
          'dId': deviceId == 0 ? null : deviceId,
          'tId': AuthService().currentUser?.userId,
          'oNum': orderId,
          'dName': finalDeviceName,
          'custName': finalCustomerName,
          'prob': _orderData['problem'] ?? '',
          'dCond': _orderData['deviceCondition'] ?? '',
          'sType': _orderData['serviceType'] ?? 'repair',
          'hasBackup': _orderData['dataBackup'] == true ? 1 : 0,
          'backupNotes': _orderData['backupNotes'] ?? '',
          'accessories': _orderData['accessories'] ?? '',
          'backupScope': _orderData['backupScope'] ?? '',
          'targetMedia': _orderData['targetMedia'] ?? '',
          'images':
              _orderData['deviceImages']?.toString().split(',').first ?? '',
          'status': 'pending',
        },
      );

      // 3. Insertamos las múltiples fotos en la tabla secundaria
      final int newOrderId = result.lastInsertID.toInt();
      if (newOrderId > 0) {
        final List<String> images = _orderData['deviceImages']
                ?.toString()
                .split(',')
                .where((s) => s.isNotEmpty)
                .toList() ??
            [];
        for (var imageUrl in images) {
          await MySQLDirectService().execute(
            "INSERT INTO order_images (orderId, imageUrl) VALUES (:oId, :url)",
            {'oId': newOrderId, 'url': imageUrl},
          );
        }
      }

      // Éxito: mostrar mensaje, esperar que se vea, luego cerrar
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Service Order created successfully"),
          duration: Duration(seconds: 2),
        ),
      );
      await Future.delayed(const Duration(milliseconds: 600));
      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Error creating order: $e")),
      );
    }
  }

  Future<String> _generateNextOrderId() async {
    try {
      final result = await MySQLDirectService().query(
          "SELECT orderNumber FROM `orders` WHERE orderNumber LIKE 'VT-%' ORDER BY orderNumber DESC LIMIT 1");

      int nextNumber = 1;
      if (result.isNotEmpty) {
        final lastId = result.first['orderNumber']?.toString() ?? '';
        final numberStr = lastId.replaceAll(RegExp(r'VT-?'), '');
        if (numberStr.isNotEmpty && int.tryParse(numberStr) != null) {
          nextNumber = int.parse(numberStr) + 1;
        }
      }
      return 'VT-${nextNumber.toString().padLeft(3, '0')}';
    } catch (e) {
      debugPrint("Error generating order ID: $e");
      // Fallback a timestamp si hay error
      return 'VT-${DateTime.now().millisecondsSinceEpoch.toString().substring(7)}';
    }
  }

  Future<String> _ensureClientExists() async {
    try {
      final last = await MySQLDirectService().query(
          "SELECT clientId FROM clients WHERE clientId LIKE 'VTC-%' ORDER BY clientId DESC LIMIT 1");
      int nextNumber = 1;
      if (last.isNotEmpty) {
        final lastId = last.first['clientId']?.toString() ?? '';
        final numberStr = lastId.replaceAll(RegExp(r'VTC-?'), '');
        if (numberStr.isNotEmpty && int.tryParse(numberStr) != null) {
          nextNumber = int.parse(numberStr) + 1;
        }
      }
      final newId = 'VTC-${nextNumber.toString().padLeft(3, '0')}';

      await MySQLDirectService().execute(
        "INSERT INTO clients (clientId, firstName, lastName, primaryPhone, alternatePhone, email, addressc, city, statec, zipCode, createdAt) "
        "VALUES (:id, :fName, :lName, :pPhone, :aPhone, :email, :addr, :city, :state, :zip, NOW())",
        {
          'id': newId,
          'fName': _orderData['firstName'] ?? '',
          'lName': _orderData['lastName'] ?? '',
          'pPhone': _orderData['phoneNumber'] ?? '',
          'aPhone': _orderData['alternatePhone'] ?? '',
          'email': _orderData['email'] ?? '',
          'addr': _orderData['address1'] ?? '',
          'city': _orderData['city'] ?? '',
          'state': _orderData['state'] ?? '',
          'zip': _orderData['zipCode'] ?? '',
        },
      );
      return newId;
    } catch (e) {
      debugPrint("Error creating client in _ensureClientExists: $e");
      // Rethrow so _finishOrder() catches it and shows the error via SnackBar
      // instead of returning a fake ID that would cause FK violations
      rethrow;
    }
  }

  Widget _buildClientSummary(bool isTablet) {
    if (_currentStep == 0) {
      return const SizedBox.shrink(key: ValueKey('summary_hidden'));
    }

    final String firstName = _orderData['firstName']?.toString() ?? '';
    final String lastName = _orderData['lastName']?.toString() ?? '';
    final String name = "$firstName $lastName".trim();
    final bool isExisting = _orderData['clientId'] != null;
    final bool isMobile = !isTablet;

    return Container(
      key: const ValueKey('summary_visible'),
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: isTablet ? 1200 : 900),
          child: Column(
            children: [
              // El "Header" ahora es una tarjeta independiente como en el Perfil del Cliente
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                      color: AppColors.borderGrey.withValues(alpha: 0.5)),
                ),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 32,
                      backgroundColor:
                          AppColors.googleBlue.withValues(alpha: 0.1),
                      child: Text(firstName.isNotEmpty ? firstName[0] : "?",
                          style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.bold,
                              color: AppColors.googleBlue)),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Text(
                                name.isEmpty ? "Client Registration" : name,
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 20,
                                    color: AppColors.textPrimary),
                              ),
                              if (isExisting) ...[
                                const SizedBox(width: 12),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 2),
                                  decoration: BoxDecoration(
                                    color: Colors.green.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: const Text("SELECTED",
                                      style: TextStyle(
                                          fontSize: 10,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.green)),
                                ),
                              ],
                            ],
                          ),
                          const SizedBox(height: 4),
                          Row(
                            children: [
                              const Icon(Icons.phone,
                                  size: 14, color: Colors.grey),
                              const SizedBox(width: 6),
                              Text(
                                  _orderData['phoneNumber'] ??
                                      _orderData['primaryPhone'] ??
                                      "N/A",
                                  style: const TextStyle(fontSize: 13)),
                              const SizedBox(width: 16),
                              const Icon(Icons.email,
                                  size: 14, color: Colors.grey),
                              const SizedBox(width: 6),
                              Text(_orderData['email'] ?? "No email",
                                  style: const TextStyle(fontSize: 13)),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (isExisting)
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          const Text("CLIENTE ID",
                              style: TextStyle(
                                  fontSize: 10,
                                  color: Colors.grey,
                                  fontWeight: FontWeight.bold)),
                          Text(_orderData['clientId'] ?? "",
                              style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.textSecondary)),
                        ],
                      ),
                    const SizedBox(width: 16),
                    if (_currentStep < _getTotalSteps() - 1 && !_isInfoExpanded)
                      IconButton(
                        onPressed: () => setState(() => _currentStep = 0),
                        icon: const Icon(Icons.change_circle_outlined,
                            size: 24, color: AppColors.googleBlue),
                        tooltip: "Change Client",
                      ),
                    IconButton(
                      icon: Icon(_isInfoExpanded
                          ? Icons.keyboard_arrow_up
                          : Icons.keyboard_arrow_down),
                      onPressed: () async {
                        setState(() => _isInfoExpanded = !_isInfoExpanded);
                        final prefs = await SharedPreferences.getInstance();
                        await prefs.setBool(
                            'stepper_info_expanded', _isInfoExpanded);
                      },
                      tooltip: _isInfoExpanded
                          ? "Colapsar información"
                          : "Expandir información",
                      color: AppColors.googleBlue,
                    ),
                  ],
                ),
              ),
              // Tarjetas de info detallada colapsables
              AnimatedSize(
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeInOut,
                child: _isInfoExpanded
                    ? Column(
                        children: [
                          const SizedBox(height: 16),
                          IntrinsicHeight(
                            child: isMobile
                                ? Column(children: _buildInfoCards(_orderData))
                                : Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.stretch,
                                    children: _buildInfoCards(_orderData,
                                        expanded: true),
                                  ),
                          ),
                        ],
                      )
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildInfoCards(Map<String, dynamic> data,
      {bool expanded = false}) {
    final cards = [
      _buildInfoSection("Información Personal", Icons.person_outline, [
        "Nombre: ${data['firstName'] ?? 'N/A'}",
        "Apellido: ${data['lastName'] ?? 'N/A'}",
        "Teléfono: ${data['phoneNumber'] ?? data['primaryPhone'] ?? 'N/A'}",
        "Teléfono Alt: ${data['alternatePhone'] ?? 'N/A'}",
        "Email: ${data['email'] ?? 'N/A'}",
      ]),
      if (expanded) const SizedBox(width: 20) else const SizedBox(height: 16),
      _buildInfoSection("Ubicación y Dirección", Icons.location_on_outlined, [
        "Calle: ${data['address1'] ?? data['address'] ?? 'N/A'}",
        "Ciudad: ${data['city'] ?? 'N/A'}",
        "Estado: ${data['state'] ?? 'N/A'}",
        "Código Postal: ${data['zipCode'] ?? 'N/A'}",
      ]),
    ];

    if (expanded) {
      return [
        Expanded(child: cards[0]),
        cards[1], // SizedBox
        Expanded(child: cards[2]),
      ];
    }
    return cards;
  }

  Widget _buildInfoSection(String title, IconData icon, List<String> lines) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.borderGrey.withValues(alpha: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 20, color: AppColors.googleBlue),
              const SizedBox(width: 10),
              Text(title,
                  style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.googleBlue)),
            ],
          ),
          const Divider(height: 24),
          ...lines.map((line) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Text(line,
                    style: const TextStyle(
                        fontSize: 14, color: AppColors.textPrimary)),
              )),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final bool isTablet = size.width > 900;

    return Scaffold(
      backgroundColor: AppColors.surfaceGrey,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 1,
        title: Text("New ${AppConfig().label('device')} Service Order",
            style: const TextStyle(
                color: AppColors.textPrimary, fontWeight: FontWeight.bold)),
        leading: IconButton(
          icon: const Icon(Icons.close, color: AppColors.textSecondary),
          onPressed: () => Navigator.pop(context),
        ),
      ),
      body: Column(
        children: [
          // 1. Resumen del Cliente al inicio (estilo Perfil)
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: _buildClientSummary(isTablet),
          ),
          // 2. Indicador de pasos (estilo TabBar)
          Container(
            padding: const EdgeInsets.symmetric(vertical: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              border: Border(
                bottom: BorderSide(
                    color: AppColors.borderGrey.withValues(alpha: 0.5)),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                  _getTotalSteps(),
                  (index) => Container(
                        margin: const EdgeInsets.symmetric(horizontal: 6),
                        width: isTablet ? 100 : 60,
                        height: 6,
                        decoration: BoxDecoration(
                          color: _currentStep >= index
                              ? const Color(0xFFEF6C00)
                              : AppColors.borderGrey,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      )),
            ),
          ),
          Expanded(
            child: Stack(
              children: [
                _buildCenteredStep(
                    _getStepWidget(), ValueKey(_currentStep), isTablet),
                if (_isLoading) _buildLoadingOverlay(isTablet),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _getStepWidget() {
    switch (_currentStep) {
      case 0:
        return ClientSearchStep(
          onNext: _nextStep,
          onCancel: () => Navigator.pop(context),
        );
      case 1:
        return ContactPreferencesForm(
          initialData: _orderData,
          onChanged: (data) => setState(() => _orderData.addAll(data)),
          onNext: _nextStep,
          onCancel: () => Navigator.pop(context),
        );
      case 2:
        return DeviceDetailsForm(
          onNext: _nextStep,
          onBack: _backStep,
          initialDevices: _orderData['clientDevices'] != null
              ? List<Map<String, dynamic>>.from(_orderData['clientDevices'])
              : null,
        );
      case 3:
        return ServiceConditionsForm(
          onNext: _nextStep,
          onBack: _backStep,
        );
      case 4:
        return PhotoStepForm(
          initialImages: _orderData['deviceImages']
                  ?.toString()
                  .split(',')
                  .where((s) => s.isNotEmpty)
                  .toList() ??
              [],
          onNext: (images) => _nextStep({'deviceImages': images.join(',')}),
          onBack: _backStep,
        );
      default:
        if (_currentStep == 5 && _orderData['dataBackup'] == true) {
          return DataServiceForm(
            onNext: _nextStep,
            onBack: _backStep,
          );
        }
        // Cualquier paso final (5 sin backup o 6 con backup) muestra el resumen
        return OrderSummaryForm(
          data: _orderData,
          onBack: _backStep,
          onFinish: _finishOrder,
        );
    }
  }

  Widget _buildCenteredStep(Widget child, Key key, bool isTablet) {
    return Container(
      key: key,
      alignment: Alignment.center,
      padding:
          EdgeInsets.symmetric(vertical: 40, horizontal: isTablet ? 40 : 20),
      child: ConstrainedBox(
        constraints:
            BoxConstraints(maxWidth: isTablet ? 1200 : 900, maxHeight: 850),
        child: child,
      ),
    );
  }

  Widget _buildLoadingOverlay(bool isTablet) {
    return Positioned.fill(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
        child: Container(
          color: Colors.white.withValues(alpha: 0.5),
          child: Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 32),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                      color: Colors.black.withValues(alpha: 0.1),
                      blurRadius: 30),
                ],
              ),
              child: const Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(color: Color(0xFFEF6C00)),
                  SizedBox(height: 24),
                  Text("Processing...",
                      style: TextStyle(fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
