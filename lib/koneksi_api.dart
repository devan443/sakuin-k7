import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

class SakuinApiException implements Exception {
  const SakuinApiException(this.message);
  final String message;
  @override
  String toString() => message;
}

class SakuinApi {
  // Untuk Chrome dan Windows Desktop: localhost menuju Apache di PC yang sama.
  // Untuk emulator Android: 10.0.2.2 menuju localhost PC pengembang.
  // Jika menggunakan HP fisik, tentukan IP laptop dengan --dart-define:
  // --dart-define=SAKUIN_API_URL=http://192.168.1.10/sakuin_api/api.php
  static const customApiUrl = String.fromEnvironment('SAKUIN_API_URL');

  String get apiUrl {
    if (customApiUrl.isNotEmpty) return customApiUrl;
    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      return 'http://10.0.2.2/sakuin_api/api.php';
    }
    return 'http://localhost/sakuin_api/api.php';
  }

  Future<Map<String, dynamic>> request(
    String action,
    Map<String, dynamic> params, {
    String? token,
    Duration timeout = const Duration(seconds: 15),
  }) async {
    final payload = <String, dynamic>{
      ...params,
      'action': action,
      if (token != null) 'access_token': token,
    };

    late http.Response response;
    try {
      response = await http
          .post(
            Uri.parse(apiUrl),
            headers: <String, String>{
              'Content-Type': 'application/json; charset=utf-8',
              if (token != null) 'Authorization': 'Bearer $token',
              if (token != null) 'X-Sakuin-Token': token,
            },
            body: jsonEncode(payload),
          )
          .timeout(timeout);
    } on TimeoutException {
      throw const SakuinApiException(
        'Server terlalu lama merespons. Pastikan Apache dan MariaDB aktif.',
      );
    } on http.ClientException {
      throw const SakuinApiException(
        'Tidak dapat menjangkau API SAKUIN. Periksa XAMPP dan alamat server.',
      );
    }

    Map<String, dynamic> body;
    try {
      body = Map<String, dynamic>.from(jsonDecode(response.body) as Map);
    } catch (_) {
      throw SakuinApiException(
        'Respons server bukan JSON (HTTP ${response.statusCode}). Periksa api.php.',
      );
    }

    if (response.statusCode >= 400 || body['ok'] != true) {
      throw SakuinApiException(
        '${body['error'] ?? 'Permintaan gagal (HTTP ${response.statusCode}).'}',
      );
    }
    return body;
  }
}
