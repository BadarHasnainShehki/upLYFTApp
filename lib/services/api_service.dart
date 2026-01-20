import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  static const String baseUrl = 'http://20.77.43.99:8001';

  Future<ApiResult<ConfigResponse>> submitConfig({
    required String email,
    required String password,
    required String wifiSsid,
    required String wifiPassword,
  }) async {
    try {
      print('Attempting to connect to: $baseUrl/api/config');

      final requestBody = {
        'email': email,
        'password': password,
        'wifi_ssid': wifiSsid,
        'wifi_password': wifiPassword,
      };

      print('Request body: ${jsonEncode(requestBody)}');

      final response = await http.post(
        Uri.parse('$baseUrl/api/config'),
        headers: {
          'accept': 'application/json',
          'Content-Type': 'application/json',
        },
        body: jsonEncode(requestBody),
      ).timeout(
        const Duration(seconds: 30),
        onTimeout: () {
          throw Exception('Connection timeout - please check your internet connection');
        },
      );

      print('Response status: ${response.statusCode}');
      print('Response body: ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        return ApiResult.success(ConfigResponse.fromJson(data));
      } else {
        return ApiResult.error('Server returned status ${response.statusCode}: ${response.body}');
      }
    } catch (e) {
      print('API Error: $e');
      return ApiResult.error('Network error: ${e.toString()}');
    }
  }
}

class ApiResult<T> {
  final T? data;
  final String? error;
  final bool isSuccess;

  ApiResult.success(this.data)
      : error = null,
        isSuccess = true;

  ApiResult.error(this.error)
      : data = null,
        isSuccess = false;
}

class ConfigResponse {
  final String qrCodeUrl;
  final String deviceId;
  final String userName;
  final int userId;

  ConfigResponse({
    required this.qrCodeUrl,
    required this.deviceId,
    required this.userName,
    required this.userId,
  });

  factory ConfigResponse.fromJson(Map<String, dynamic> json) {
    return ConfigResponse(
      qrCodeUrl: json['qr_code_url'] as String,
      deviceId: json['device_id'] as String,
      userName: json['user_name'] as String,
      userId: json['user_id'] as int,
    );
  }

  Map<String, dynamic> toProvisioningData(String wifiSsid, String wifiPassword) {
    return {
      'user_name': userName,
      'user_id': userId.toString(),
      'wifi_ssid': wifiSsid,
      'wifi_password': wifiPassword,
      'device_id': deviceId,
    };
  }
}
