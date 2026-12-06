import 'package:material_ui/material_ui.dart';
import 'package:repsystem/theme.dart';

class OrderSummaryForm extends StatelessWidget {
  final Map<String, dynamic> data;
  final VoidCallback onBack;
  final VoidCallback onFinish;

  const OrderSummaryForm({
    super.key,
    required this.data,
    required this.onBack,
    required this.onFinish,
  });

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final bool isMobile = size.width < 750;
    final int totalSteps = (data['dataBackup'] == true) ? 7 : 6;

    return Container(
      width: isMobile ? size.width * 0.95 : 800,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.5),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          // Cabecera del Resumen
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
            decoration: const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.borderGrey)),
            ),
            child: Row(
              children: [
                const Icon(Icons.assignment_turned_in_outlined,
                    color: AppColors.googleBlue),
                const SizedBox(width: 12),
                const Text(
                  'ORDER SUMMARY',
                  style: TextStyle(
                      color: AppColors.textPrimary,
                      fontWeight: FontWeight.bold,
                      fontSize: 18),
                ),
                const Spacer(),
                Text("Step $totalSteps of $totalSteps",
                    style: const TextStyle(
                        color: AppColors.textSecondary, fontSize: 12)),
              ],
            ),
          ),

          // Contenido con scroll
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(32),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Please review the information below before finalizing the service order.",
                    style:
                        TextStyle(color: AppColors.textSecondary, fontSize: 14),
                  ),
                  const SizedBox(height: 32),

                  // Grid de secciones para Desktop, Columna para Mobile
                  isMobile
                      ? Column(children: _buildSections())
                      : Wrap(
                          spacing: 32,
                          runSpacing: 32,
                          children: _buildSections()
                              .map((w) => SizedBox(width: 350, child: w))
                              .toList(),
                        ),
                ],
              ),
            ),
          ),

          // Footer con botones
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            decoration: const BoxDecoration(
              border: Border(top: BorderSide(color: AppColors.borderGrey)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton.icon(
                  onPressed: onBack,
                  icon: const Icon(Icons.arrow_back),
                  label: const Text("BACK"),
                  style: TextButton.styleFrom(
                      foregroundColor: AppColors.textSecondary),
                ),
                FilledButton.icon(
                  onPressed: onFinish,
                  icon: const Icon(Icons.check_circle),
                  label: const Text("FINISH & SAVE ORDER"),
                  style: FilledButton.styleFrom(
                    backgroundColor:
                        const Color(0xFF2E7D32), // Verde para finalización
                    padding: const EdgeInsets.symmetric(
                        horizontal: 32, vertical: 18),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildSections() {
    return [
      _summaryTile(
        "Customer Information",
        Icons.person_outline,
        [
          "Client ID: ${data['clientId'] ?? 'Pending / New Client'}",
          "Name: ${data['firstName']} ${data['lastName']}",
          "Email: ${data['email']}",
          "Phone: ${data['phoneNumber']}${data['extension']?.isNotEmpty == true ? ' Ext: ${data['extension']}' : ''}",
          "Address: ${data['address1']}",
          "Location: ${data['city']}, ${data['state']} ${data['zipCode']}",
        ],
      ),
      _summaryTile(
        "Device Details",
        Icons.devices_outlined,
        [
          "Type: ${data['deviceType']}",
          "Brand/Model: ${data['brand']} ${data['model']}",
          "Serial: ${data['serial'] ?? 'N/A'}",
          "Password: ${data['password']?.isNotEmpty == true ? data['password'] : 'No password provided'}",
        ],
      ),
      _summaryTile(
        "Service & Condition",
        Icons.build_circle_outlined,
        [
          "Service: ${data['serviceType']}",
          "Problem: ${data['problem']}",
          "Accessories: ${data['accessories'] ?? 'None'}",
          "Condition: ${data['deviceCondition']}",
          "Data Backup Required: ${data['dataBackup'] == true ? 'YES' : 'NO'}",
        ],
      ),
      if (data['dataBackup'] == true)
        _summaryTile(
          "Backup Details",
          Icons.cloud_upload_outlined,
          [
            "Scope: ${data['backupScope']}",
            "Media: ${data['targetMedia']}",
            "Notes: ${data['backupNotes']?.isNotEmpty == true ? data['backupNotes'] : 'None'}",
          ],
        ),
      _buildImagesSummarySection(),
    ];
  }

  Widget _buildImagesSummarySection() {
    final String imagesStr = data['deviceImages']?.toString() ?? '';
    final List<String> images =
        imagesStr.split(',').where((s) => s.isNotEmpty).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Row(
          children: [
            Icon(Icons.image_outlined, size: 20, color: AppColors.googleBlue),
            SizedBox(width: 10),
            Text("Evidence & Photos",
                style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: AppColors.textPrimary)),
          ],
        ),
        const Divider(height: 24),
        if (images.isEmpty)
          const Text("No photos attached",
              style: TextStyle(fontSize: 13, color: AppColors.textSecondary))
        else
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: images
                .map((url) => ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: Image.network(
                        url,
                        width: 80,
                        height: 80,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) => Container(
                            width: 80,
                            height: 80,
                            color: Colors.grey[200],
                            child: const Icon(Icons.broken_image)),
                      ),
                    ))
                .toList(),
          ),
      ],
    );
  }

  Widget _summaryTile(String title, IconData icon, List<String> lines) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 20, color: AppColors.googleBlue),
            const SizedBox(width: 10),
            Text(title,
                style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                    color: AppColors.textPrimary)),
          ],
        ),
        const Divider(height: 24),
        ...lines.map((line) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("• ",
                      style: TextStyle(
                          color: AppColors.googleBlue,
                          fontWeight: FontWeight.bold)),
                  Expanded(
                    child: Text(
                      line,
                      style: const TextStyle(
                          fontSize: 13,
                          color: AppColors.textSecondary,
                          height: 1.4),
                    ),
                  ),
                ],
              ),
            )),
      ],
    );
  }
}
