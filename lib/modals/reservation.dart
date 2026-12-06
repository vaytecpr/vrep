import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:repsystem/neworderstepper/phone_formatter.dart';
import 'package:repsystem/theme.dart';

import 'package:repsystem/mysql_direct_service.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;

class ReservationScreen extends StatefulWidget {
  final Map<String, dynamic>? initialData;

  const ReservationScreen({
    super.key,
    this.initialData,
  });

  @override
  State<ReservationScreen> createState() => _ReservationScreenState();
}

class _ReservationScreenState extends State<ReservationScreen> {
  bool repair = false;
  bool pickUp = false;
  bool inHome = false;
  bool inStore = false;

  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;

  String? _selectedClientId;
  List<Map<String, dynamic>> _clientsList = [];

  // Controladores para capturar el texto
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _alternatePhoneController =
      TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _commentsController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchClients();

    // Si recibimos datos, inicializamos los controladores y checkboxes
    if (widget.initialData != null) {
      _nameController.text =
          widget.initialData!['clientName']?.toString() ?? '';
      _phoneController.text =
          widget.initialData!['telephone']?.toString() ?? '';
      _alternatePhoneController.text =
          widget.initialData!['alternatePhone']?.toString() ?? '';
      _emailController.text = widget.initialData!['email']?.toString() ?? '';
      _commentsController.text =
          widget.initialData!['comments']?.toString() ?? '';
      _selectedClientId = widget.initialData!['clientId']?.toString();

      // Convertimos los valores de la DB (0/1) a booleanos
      repair = widget.initialData!['type_repair'].toString() == '1';
      pickUp = widget.initialData!['type_pickup'].toString() == '1';
      inHome = widget.initialData!['method_inhome'].toString() == '1';
      inStore = widget.initialData!['method_instore'].toString() == '1';

      // Cargar fecha y hora si existen en la DB
      if (widget.initialData!['appointmentDate'] != null) {
        _selectedDate = DateTime.tryParse(
            widget.initialData!['appointmentDate'].toString());
      }
      if (widget.initialData!['appointmentTime'] != null) {
        final timeParts =
            widget.initialData!['appointmentTime'].toString().split(':');
        if (timeParts.length >= 2) {
          _selectedTime = TimeOfDay(
              hour: int.parse(timeParts[0]), minute: int.parse(timeParts[1]));
        }
      }
    }
  }

  Future<void> _fetchClients() async {
    try {
      final data = await MySQLDirectService().query("SELECT * FROM clients");
      setState(() {
        _clientsList = data;
      });
    } catch (e) {
      debugPrint("Error fetching clients: $e");
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime(2000), // Permitimos fechas pasadas para edición
      lastDate: DateTime(2030),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(primary: AppColors.googleBlue),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
    if (picked != null) setState(() => _selectedDate = picked);
  }

  Future<void> _selectTime(BuildContext context) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime ?? TimeOfDay.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(primary: AppColors.googleBlue),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
    if (picked != null) setState(() => _selectedTime = picked);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _alternatePhoneController.dispose();
    _emailController.dispose();
    _commentsController.dispose();
    super.dispose();
  }

  Future<void> _submitReservation() async {
    try {
      if (_selectedDate == null || _selectedTime == null) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Please select both Date and Time')));
        return;
      }

      final isUpdate =
          widget.initialData != null && widget.initialData!['reservId'] != null;

      final timeStr = _selectedTime != null
          ? "${_selectedTime!.hour.toString().padLeft(2, '0')}:${_selectedTime!.minute.toString().padLeft(2, '0')}:00"
          : null;

      final Map<String, dynamic> resData = {
        'clientId': _selectedClientId,
        'clientName': _nameController.text,
        'telephone': _phoneController.text,
        'alternatePhone': _alternatePhoneController.text,
        'email': _emailController.text,
        'comments': _commentsController.text,
        'appointmentDate': _selectedDate?.toIso8601String().split('T')[0],
        'appointmentTime': timeStr,
        'type_repair': repair ? 1 : 0,
        'type_pickup': pickUp ? 1 : 0,
        'method_inhome': inHome ? 1 : 0,
        'method_instore': inStore ? 1 : 0,
        'status': "scheduled",
        'createdAt': DateTime.now().toIso8601String(),
      };

      if (isUpdate) {
        await MySQLDirectService().execute(
            "UPDATE reservations SET clientId = :cId, clientName = :cName, telephone = :tel, alternatePhone = :altTel, email = :email, appointmentDate = :aDate, appointmentTime = :aTime, type_repair = :tRepair, type_pickup = :tPickup, method_inhome = :mHome, method_instore = :mStore, comments = :comments, status = :status, updatedAt = NOW() WHERE reservId = :id",
            {
              'cId': resData['clientId'],
              'cName': resData['clientName'],
              'tel': resData['telephone'],
              'altTel': resData['alternatePhone'],
              'email': resData['email'],
              'aDate': resData['appointmentDate'],
              'aTime': resData['appointmentTime'],
              'tRepair': resData['type_repair'],
              'tPickup': resData['type_pickup'],
              'mHome': resData['method_inhome'],
              'mStore': resData['method_instore'],
              'comments': resData['comments'],
              'status': resData['status'],
              'id': widget.initialData!['reservId'],
            });
      } else {
        await MySQLDirectService().execute(
            "INSERT INTO reservations (clientId, clientName, telephone, alternatePhone, email, appointmentDate, appointmentTime, type_repair, type_pickup, method_inhome, method_instore, comments, status, createdAt) VALUES (:cId, :cName, :tel, :altTel, :email, :aDate, :aTime, :tRepair, :tPickup, :mHome, :mStore, :comments, :status, :createdAt)",
            {
              'cId': resData['clientId'],
              'cName': resData['clientName'],
              'tel': resData['telephone'],
              'altTel': resData['alternatePhone'],
              'email': resData['email'],
              'aDate': resData['appointmentDate'],
              'aTime': resData['appointmentTime'],
              'tRepair': resData['type_repair'],
              'tPickup': resData['type_pickup'],
              'mHome': resData['method_inhome'],
              'mStore': resData['method_instore'],
              'comments': resData['comments'],
              'status': resData['status'],
              'createdAt': resData['createdAt'],
            });
      }

      await _sendAutomaticNotification(
        clientName: _nameController.text,
        clientEmail: _emailController.text,
        date: _selectedDate!,
        time: _selectedTime!,
        isUpdate: isUpdate,
      );

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
            content:
                Text(isUpdate ? 'Updated successfully' : 'Saved successfully')),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    }
  }

  Future<void> _sendAutomaticNotification({
    required String clientName,
    required String clientEmail,
    required DateTime date,
    required TimeOfDay time,
    required bool isUpdate,
  }) async {
    // Nota: Aquí usarías la URL de tu servicio (SendGrid, Twilio, o un Webhook propio)
    const String apiUrl = "https://tu-api-de-notificaciones.com/send";

    // Evitamos el error de red si la URL sigue siendo el placeholder de ejemplo
    if (apiUrl.contains("tu-api-de-notificaciones.com")) {
      debugPrint(
          "Simulación: Notificación automática omitida (URL de ejemplo detectada).");
      return;
    }

    try {
      final response = await http.post(
        Uri.parse(apiUrl),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "to": clientEmail,
          "subject": isUpdate
              ? "Reservación Actualizada"
              : "Confirmación de Reservación",
          "message":
              "Hola $clientName, tu cita ha sido ${isUpdate ? 'actualizada' : 'programada'} "
                  "para el día ${date.day}/${date.month}/${date.year} a las ${time.format(context)}.",
        }),
      );

      if (response.statusCode == 200) {
        debugPrint("Notificación enviada con éxito");
      } else {
        debugPrint("Error al enviar notificación: ${response.body}");
      }
    } catch (e) {
      // No bloqueamos el flujo principal si la notificación falla
      debugPrint("Error de red al notificar: $e");

      // Opcional: Notificar al usuario que la reservación se guardó pero el aviso falló
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
                'Reservation saved, but failed to send automatic notification.'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // CAMBIO CLAVE: Usamos Dialog en lugar de Scaffold
    return Dialog(
      backgroundColor:
          Colors.transparent, // Hacemos el fondo del diálogo transparente
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      child: SingleChildScrollView(
        child: Container(
          width: 700,
          // Eliminamos el margen externo para que el Dialog lo maneje
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(4),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.5),
                blurRadius: 15,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // --- HEADER ---
              Container(
                padding: const EdgeInsets.fromLTRB(24, 20, 16, 20),
                decoration: const BoxDecoration(
                  border:
                      Border(bottom: BorderSide(color: AppColors.borderGrey)),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Create Reservation',
                        style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textPrimary)),
                    IconButton(
                      icon: const Icon(Icons.close,
                          color: AppColors.textSecondary),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),

              // --- CUERPO ---
              Padding(
                padding: const EdgeInsets.all(30.0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      flex: 1,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Search Client',
                              style: TextStyle(
                                  color: AppColors.googleBlue,
                                  fontWeight: FontWeight.bold)),
                          const SizedBox(height: 8),
                          SearchAnchor(
                            builder: (BuildContext context,
                                SearchController controller) {
                              return SearchBar(
                                controller: controller,
                                padding:
                                    const WidgetStatePropertyAll<EdgeInsets>(
                                        EdgeInsets.symmetric(horizontal: 16.0)),
                                onTap: () => controller.openView(),
                                onChanged: (_) => controller.openView(),
                                leading: const Icon(Icons.search, size: 20),
                                trailing: [
                                  if (controller.text.isNotEmpty ||
                                      _selectedClientId != null)
                                    IconButton(
                                      icon: const Icon(Icons.clear),
                                      onPressed: () {
                                        controller.clear();
                                        setState(() {
                                          _selectedClientId = null;
                                          _nameController.clear();
                                          _phoneController.clear();
                                          _alternatePhoneController.clear();
                                          _emailController.clear();
                                        });
                                      },
                                    ),
                                ],
                                hintText: _selectedClientId != null
                                    ? _nameController.text
                                    : "Search by name, phone or email...",
                                elevation:
                                    const WidgetStatePropertyAll<double>(0),
                                side: const WidgetStatePropertyAll<BorderSide>(
                                    BorderSide(color: AppColors.borderGrey)),
                                shape: const WidgetStatePropertyAll<
                                        OutlinedBorder>(
                                    RoundedRectangleBorder(
                                        borderRadius: BorderRadius.all(
                                            Radius.circular(4)))),
                              );
                            },
                            suggestionsBuilder: (BuildContext context,
                                SearchController controller) {
                              final String q = controller.text.toLowerCase();
                              final filtered = _clientsList.where((client) {
                                final name =
                                    "${client['firstName']} ${client['lastName']}"
                                        .toLowerCase();
                                final phone = client['primaryPhone']
                                        ?.toString()
                                        .toLowerCase() ??
                                    '';
                                final email =
                                    client['email']?.toString().toLowerCase() ??
                                        '';
                                return name.contains(q) ||
                                    phone.contains(q) ||
                                    email.contains(q);
                              }).toList();

                              if (filtered.isEmpty && q.isNotEmpty) {
                                return [
                                  ListTile(
                                    leading: const Icon(Icons.person_add_alt_1,
                                        color: AppColors.googleBlue),
                                    title: Text("Create '$q' as New Client"),
                                    subtitle: const Text(
                                        "This will add the client to the database upon submission"),
                                    onTap: () {
                                      setState(() {
                                        _selectedClientId = null;
                                        _nameController.text = controller.text;
                                        _phoneController.clear();
                                        _emailController.clear();
                                      });
                                      controller.closeView(controller.text);
                                    },
                                  )
                                ];
                              }

                              return filtered.map((client) {
                                final name =
                                    "${client['firstName']} ${client['lastName']}";
                                return ListTile(
                                  title: Text(name),
                                  subtitle: Text(
                                      "${client['primaryPhone'] ?? ''} - ${client['email'] ?? ''}"),
                                  onTap: () {
                                    setState(() {
                                      _selectedClientId =
                                          client['clientId'].toString();
                                      _nameController.text = name;
                                      _phoneController.text =
                                          client['primaryPhone'] ?? '';
                                      _alternatePhoneController.text =
                                          client['alternatePhone'] ?? '';
                                      _emailController.text =
                                          client['email'] ?? '';
                                    });
                                    controller.closeView(name);
                                  },
                                );
                              }).toList();
                            },
                          ),
                          const SizedBox(height: 20),
                          ReservationTextField(
                              label: 'Client Name',
                              controller: _nameController),
                          ReservationTextField(
                            label: 'Telephone',
                            controller: _phoneController,
                            keyboardType: TextInputType.phone,
                            inputFormatters: [PhoneInputFormatter()],
                          ),
                          ReservationTextField(
                            label: 'Alternate Phone',
                            controller: _alternatePhoneController,
                            keyboardType: TextInputType.phone,
                            inputFormatters: [PhoneInputFormatter()],
                          ),
                          ReservationTextField(
                              label: 'Email', controller: _emailController),
                          ReservationTextField(
                              label: 'Comments',
                              maxLines: 3,
                              controller: _commentsController),
                        ],
                      ),
                    ),
                    const SizedBox(width: 40),
                    Expanded(
                      flex: 1,
                      child: Column(
                        children: [
                          _buildSelectionButton(
                            label: 'Date',
                            value: _selectedDate == null
                                ? 'Select Calendar'
                                : '${_selectedDate!.day}/${_selectedDate!.month}/${_selectedDate!.year}',
                            icon: Icons.calendar_today,
                            onTap: () => _selectDate(context),
                          ),
                          const SizedBox(height: 20),
                          _buildSelectionButton(
                            label: 'Time',
                            value: _selectedTime == null
                                ? 'Select Time'
                                : _selectedTime!.format(context),
                            icon: Icons.access_time,
                            onTap: () => _selectTime(context),
                          ),
                          const SizedBox(height: 20),
                          Row(
                            children: [
                              _buildCheckboxSection('Type', [
                                _checkboxItem('Repair', repair,
                                    (v) => setState(() => repair = v!)),
                                _checkboxItem('Pick-Up', pickUp,
                                    (v) => setState(() => pickUp = v!)),
                              ]),
                              const SizedBox(width: 10),
                              _buildCheckboxSection('Method', [
                                _checkboxItem('In-Home', inHome,
                                    (v) => setState(() => inHome = v!)),
                                _checkboxItem('In-Store', inStore,
                                    (v) => setState(() => inStore = v!)),
                              ]),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // --- FOOTER ---
              Padding(
                padding: const EdgeInsets.only(bottom: 30.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text("Cancel")),
                    const SizedBox(width: 12),
                    FilledButton(
                      onPressed: _submitReservation,
                      child: Text(
                          widget.initialData != null ? 'Update' : 'Submit'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- MÉTODOS DE APOYO (Sin cambios, solo corregido estilo) ---
  Widget _buildSelectionButton(
      {required String label,
      required String value,
      required IconData icon,
      required VoidCallback onTap}) {
    final bool isSelected = !value.contains('Select');
    return InkWell(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: double.infinity,
        height: 70,
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.googleBlue.withValues(alpha: 0.5)
              : Colors.white,
          border: Border.all(
              color: isSelected ? AppColors.googleBlue : AppColors.borderGrey,
              width: isSelected ? 2 : 1),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon,
                color: isSelected
                    ? const Color(0xFF00796B)
                    : Colors.grey.shade400),
            const SizedBox(width: 15),
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label,
                    style:
                        TextStyle(color: Colors.grey.shade600, fontSize: 12)),
                Text(value,
                    style: TextStyle(
                        color: isSelected
                            ? const Color(0xFF00796B)
                            : Colors.grey.shade400,
                        fontSize: 16,
                        fontWeight:
                            isSelected ? FontWeight.bold : FontWeight.normal)),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCheckboxSection(String title, List<Widget> items) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: const TextStyle(fontSize: 16, color: Colors.grey)),
          ...items,
        ],
      ),
    );
  }

  Widget _checkboxItem(
      String label, bool value, void Function(bool?) onChanged) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: InkWell(
        onTap: () => onChanged(!value),
        borderRadius: BorderRadius.circular(8),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            color: value
                ? AppColors.googleBlue.withValues(alpha: 0.5)
                : Colors.white,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: value ? AppColors.googleBlue : AppColors.borderGrey,
              width: 1.5,
            ),
            boxShadow: value
                ? [
                    BoxShadow(
                        color: AppColors.googleBlue.withValues(alpha: 0.5),
                        blurRadius: 4)
                  ]
                : [],
          ),
          child: Row(
            children: [
              Icon(
                value ? Icons.check_box : Icons.check_box_outline_blank,
                color: value ? AppColors.googleBlue : AppColors.textSecondary,
                size: 20,
              ),
              const SizedBox(width: 10),
              Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: value ? FontWeight.bold : FontWeight.normal,
                  color: value ? AppColors.googleBlue : AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// TextField personalizado (Sin cambios)
class ReservationTextField extends StatelessWidget {
  final String label;
  final int maxLines;
  final TextEditingController? controller;
  final TextInputType? keyboardType;
  final List<TextInputFormatter>? inputFormatters;

  const ReservationTextField({
    super.key,
    required this.label,
    this.maxLines = 1,
    this.controller,
    this.keyboardType,
    this.inputFormatters,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: TextFormField(
        controller: controller,
        maxLines: maxLines,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        decoration: InputDecoration(
          labelText: label,
          border: const OutlineInputBorder(),
        ),
      ),
    );
  }
}
