import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class RepairReportGenerator {
  static Future<void> generateAndPrint({
    required String orderId,
    required String deviceName,
    required Map<String, dynamic> workflowData,
    required String technicianName,
    required List<String> selectedServices,
    required String finalStatus,
    required String finalResult,
  }) async {
    final pdf = pw.Document();

    // Construir el contenido técnico
    StringBuffer technicalNotes = StringBuffer("REPORTE TÉCNICO - DETALLE DE SERVICIOS\n\n");
    StringBuffer allParts = StringBuffer();

    for (var service in selectedServices) {
      final details = workflowData['details_$service'] ?? {};
      final notes = details is Map ? (details['notes'] ?? 'Sin observaciones.') : 'Sin observaciones.';
      final parts = details is Map ? (details['parts'] ?? '') : '';
      
      technicalNotes.writeln('● $service:');
      technicalNotes.writeln('   $notes');
      technicalNotes.writeln('');

      if (parts.isNotEmpty) {
        if (allParts.isNotEmpty) allParts.write(', ');
        allParts.write(parts);
      }
    }

    // Añadir Post Op
    if (workflowData['postOpResults'] != null) {
      technicalNotes.writeln('● POST OP - CONTROL DE CALIDAD COMPLETADO\n');
    }

    // Fecha actual
    final now = DateTime.now();
    final dateStr = '${now.day}/${now.month}/${now.year} ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(40),
        build: (pw.Context ctx) => [
          // Encabezado
          pw.Container(
            padding: const pw.EdgeInsets.only(bottom: 20),
            decoration: const pw.BoxDecoration(
              border: pw.Border(
                bottom: pw.BorderSide(color: PdfColors.blue, width: 2),
              ),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'VAYTEC REPSYSTEM',
                          style: const pw.TextStyle(
                            fontSize: 24,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColors.blue,
                          ),
                        ),
                        pw.Text(
                          'Sistema de Gestión de Reparaciones',
                          style: const pw.TextStyle(
                            fontSize: 10,
                            color: PdfColors.grey,
                          ),
                        ),
                      ],
                    ),
                    pw.Container(
                      padding: const pw.EdgeInsets.all(8),
                      decoration: pw.BoxDecoration(
                        border: pw.Border.all(color: PdfColors.grey300),
                        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(4)),
                      ),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.end,
                        children: [
                          pw.Text(
                            'REPORTE DE SERVICIO',
                            style: const pw.TextStyle(
                              fontSize: 14,
                              fontWeight: pw.FontWeight.bold,
                              color: PdfColors.blue,
                            ),
                          ),
                          pw.Text(
                            'Orden #$orderId',
                            style: const pw.TextStyle(fontSize: 10),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 20),

          // Información General
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: const pw.BoxDecoration(
              color: PdfColors.grey100,
              borderRadius: pw.BorderRadius.all(pw.Radius.circular(4)),
            ),
            child: pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    _infoRow('Dispositivo:', deviceName),
                    _infoRow('Técnico:', technicianName),
                    _infoRow('Fecha:', dateStr),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    _infoRow('Estado Final:', finalStatus.toUpperCase()),
                    _infoRow('Servicios:', '${selectedServices.length}'),
                  ],
                ),
              ],
            ),
          ),
          pw.SizedBox(height: 24),

          // Servicios Realizados
          pw.Text(
            'SERVICIOS REALIZADOS',
            style: const pw.TextStyle(
              fontSize: 14,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.blue,
            ),
          ),
          pw.SizedBox(height: 12),

          // Tabla de servicios
          pw.TableHelper.fromTextArray(
            headerStyle: const pw.TextStyle(
              fontSize: 10,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.white,
            ),
            headerDecoration: const pw.BoxDecoration(
              color: PdfColors.blue,
            ),
            cellStyle: const pw.TextStyle(fontSize: 9),
            border: pw.TableBorder.all(color: PdfColors.grey300, width: 0.5),
            headers: ['Servicio', 'Observaciones', 'Partes Usadas'],
            data: selectedServices.map((service) {
              final details = workflowData['details_$service'] ?? {};
              final notes = details is Map ? (details['notes'] ?? '-') : '-';
              final parts = details is Map ? (details['parts']?.toString() ?? '-') : '-';
              return [service, notes, parts];
            }).toList(),
          ),
          pw.SizedBox(height: 24),

          // Post Op si existe
          if (workflowData['postOpResults'] != null) ...[
            pw.Text(
              'CONTROL DE CALIDAD (POST OP)',
              style: const pw.TextStyle(
                fontSize: 14,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.blue,
              ),
            ),
            pw.SizedBox(height: 8),
            pw.Text(
              '✓ Control de calidad completado exitosamente.',
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.green),
            ),
            pw.SizedBox(height: 16),
          ],

          // Resultado Final
          pw.Text(
            'RESULTADO FINAL',
            style: const pw.TextStyle(
              fontSize: 14,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.blue,
            ),
          ),
          pw.SizedBox(height: 8),
          pw.Container(
            padding: const pw.EdgeInsets.all(12),
            decoration: const pw.BoxDecoration(
              color: PdfColors.yellow50,
              borderRadius: pw.BorderRadius.all(pw.Radius.circular(4)),
            ),
            child: pw.Text(
              finalResult.isNotEmpty ? finalResult : 'Sin observaciones finales.',
              style: const pw.TextStyle(fontSize: 10),
            ),
          ),
          pw.SizedBox(height: 40),

          // Partes utilizadas
          if (allParts.isNotEmpty) ...[
            pw.Text(
              'PARTES Y COMPONENTES UTILIZADOS',
              style: const pw.TextStyle(
                fontSize: 14,
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.blue,
              ),
            ),
            pw.SizedBox(height: 8),
            pw.Text(
              allParts.toString(),
              style: const pw.TextStyle(fontSize: 10),
            ),
            pw.SizedBox(height: 24),
          ],

          // Firmas
          pw.Divider(thickness: 0.5),
          pw.SizedBox(height: 40),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
            children: [
              pw.Column(
                children: [
                  pw.Text(
                    '____________________________',
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    'Firma del Técnico',
                    style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey),
                  ),
                ],
              ),
              pw.Column(
                children: [
                  pw.Text(
                    '____________________________',
                    style: const pw.TextStyle(fontSize: 10),
                  ),
                  pw.SizedBox(height: 4),
                  pw.Text(
                    'Firma del Cliente',
                    style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );

    // Imprimir
    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
      name: 'Reporte_$orderId',
    );
  }

  static pw.Widget _infoRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.only(bottom: 4),
      child: pw.Row(
        mainAxisSize: pw.MainAxisSize.min,
        children: [
          pw.Text(
            '$label ',
            style: const pw.TextStyle(
              fontSize: 10,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.grey700,
            ),
          ),
          pw.Text(
            value,
            style: const pw.TextStyle(fontSize: 10),
          ),
        ],
      ),
    );
  }
}