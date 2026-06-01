// ignore_for_file: avoid_print

import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:image_picker/image_picker.dart';

class AiService {
  static const String baseUrl = "http://52.64.72.250:8000";
  //static const String baseUrl = "http://localhost:8000";
  //static const String baseUrl = "http://3.25.134.60:8000";

  static Future<Map<String, dynamic>?> analyzeRoom({
    required XFile imageFile,
    required String furnitureType,
    String mode = "default",
  }) async {
    try {
      var request = http.MultipartRequest(
        "POST",
        Uri.parse("$baseUrl/analyze-room"),
      );

      request.fields['furniture_type'] = furnitureType;
      request.fields['mode'] = mode;

      if (kIsWeb) {
        final bytes = await imageFile.readAsBytes();

        request.files.add(
          http.MultipartFile.fromBytes(
            'image',
            bytes,
            filename: "room.jpg",
            contentType: MediaType('image', 'jpeg'),
          ),
        );
      } else {
        request.files.add(
          await http.MultipartFile.fromPath('image', imageFile.path),
        );
      }

      final response = await request.send();
      final respStr = await response.stream.bytesToString();

      if (response.statusCode == 200 && respStr.isNotEmpty) {
        final data = jsonDecode(respStr);

        return {
          "recommendations": data["recommendations"] ?? [],
          "room_type": data["room_type"] ?? "living_room",
          "style": data["style"] ?? "modern",
          "color_family": data["color_family"] ?? "medium",
          "space": data["space"] ?? "large",
          "no_fit": data["no_fit"] ?? false,
          "message": data["message"],
          "requested_furniture": data["requested_furniture"],
          "hue_family": data["hue_family"],
          "already_present": data["already_present"] ?? false,
          "detected_items": data["detected_items"] ?? [],
          "pairing_suggestions": data["pairing_suggestions"] ?? [],
          "needs_mode_choice": data["needs_mode_choice"] ?? false,
          "mode": data["mode"],
          "no_inventory": data["no_inventory"] ?? false,
        };
      } else {
        print("Backend Error: $respStr");
        print("CALLING API: $baseUrl/analyze-room");
        return null;
      }
    } catch (e) {
      print("AI Error: $e");
      return null;
    }
  }
}
