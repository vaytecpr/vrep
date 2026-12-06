import 'dart:io';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:repsystem/db_config.dart';

class ImageUploadService {
  static Future<String?> uploadImage(File imageFile) async {
    try {
      var request = http.MultipartRequest(
        'POST', 
        Uri.parse('${DbConfig.imageServerUrl}/upload')
      );
      
      request.files.add(
        await http.MultipartFile.fromPath('image', imageFile.path)
      );

      var streamedResponse = await request.send();
      var response = await http.Response.fromStream(streamedResponse);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return data['url']; // Esta es la URL que guardaremos en orders.deviceImages
      }
      return null;
    } catch (e) {
      return null;
    }
  }
}