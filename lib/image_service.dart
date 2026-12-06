import 'dart:convert';
import 'dart:developer';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:file_picker/file_picker.dart';
import 'db_config.dart';

class ImageService {
  /// Solo selecciona la imagen y devuelve la ruta local.
  static Future<String?> pickLocalImage() async {
    try {
      FilePickerResult? result = await FilePicker.platform.pickFiles(
        type: FileType.image,
        allowMultiple: false,
      );

      if (result == null || result.files.single.path == null) {
        log("Selección de imagen cancelada.");
        return null;
      }

      return result.files.single.path;
    } catch (e) {
      log("Error al seleccionar imagen: $e");
      return null;
    }
  }

  /// Sube un archivo existente dada su ruta local.
  static Future<String?> uploadImage(String filePath) async {
    try {
      var request = http.MultipartRequest(
        'POST',
        Uri.parse('${DbConfig.imageServerUrl}/upload'),
      );

      // 3. Adjuntar el archivo
      // El campo debe llamarse 'image' para que coincida con upload.single('image') en Node.js
      request.files.add(
        await http.MultipartFile.fromPath(
          'image', 
          filePath,
          // Forzamos el content-type basado en la extensión para ayudar al servidor
          contentType: filePath.toLowerCase().endsWith('.png') 
            ? MediaType('image', 'png') 
            : MediaType('image', 'jpeg'),
        ),
      );

      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);
        log("Imagen subida correctamente: ${data['url']}");
        return data['url'];
      } else {
        log("Error en servidor (${response.statusCode}): ${response.body}");
        return null;
      }
    } catch (e) {
      log("Excepción al subir imagen: $e");
      return null;
    }
  }

  /// Método original simplificado que combina ambos
  static Future<String?> pickAndUploadImage() async {
    String? path = await pickLocalImage();
    if (path == null) return null;
    return await uploadImage(path);
  }
}