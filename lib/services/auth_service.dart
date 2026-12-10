import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../config.dart';
import 'api_service.dart';

/// Login dan pendaftaran ke backend.
class AuthService {
  AuthService(this.baseUrl, {http.Client? client}) : _client = client ?? http.Client();
  final String baseUrl;
  final http.Client _client;

  /// Mencari token pada bentuk respons yang umum:
  /// {"token":..}, {"access_token":..}, {"data":{"token":..}}, {"data":{"access_token":..}}.
  static String? extractToken(dynamic body) {
    if (body is! Map<String, dynamic>) {
      return null;
    }
    for (final m in [body, if (body['data'] is Map<String, dynamic>) body['data'] as Map<String, dynamic>]) {
      for (final k in ['token', 'access_token']) {
        final v = m[k];
        if (v is String && v.isNotEmpty) {
          return v;
        }
      }
    }
    return null;
  }

  static String? _message(dynamic body) {
    final m = body is Map<String, dynamic> ? body['message'] : null;
    return m is String && m.isNotEmpty ? m : null;
  }

  Future<({int status, dynamic body})> _post(String path, Map<String, String> data) async {
    if (baseUrl.trim().isEmpty) {
      throw ApiException('Alamat server belum diatur (apiBaseUrl di config.dart)');
    }
    try {
      final res = await _client
          .post(
            Uri.parse('$baseUrl$path'),
            headers: {'Accept': 'application/json', 'Content-Type': 'application/json'},
            body: jsonEncode(data),
          )
          .timeout(AppConfig.apiTimeout);
      dynamic body;
      try {
        body = jsonDecode(utf8.decode(res.bodyBytes));
      } on FormatException {
        body = null;
      }
      return (status: res.statusCode, body: body);
    } on TimeoutException {
      throw ApiException('Server tidak merespons');
    } on SocketException {
      throw ApiException('Tidak ada koneksi ke server');
    } on http.ClientException catch (e) {
      throw ApiException('Kesalahan jaringan: ${e.message}');
    }
  }

  Future<String> login(String id, String password) async {
    final r = await _post(AppConfig.loginPath, {
      AppConfig.loginIdField: id,
      AppConfig.loginPasswordField: password,
    });
    if (r.status == 401 || r.status == 422) {
      throw ApiException(_message(r.body) ?? 'Username/email atau password salah');
    }
    if (r.status < 200 || r.status >= 300) {
      throw ApiException('Server membalas HTTP ${r.status}');
    }
    final token = extractToken(r.body);
    if (token == null) {
      throw ApiException('Respons login tidak berisi token');
    }
    return token;
  }

  Future<void> changePassword({
  required String username,
  required String oldPassword,
  required String newPassword,
}) async {
  final r = await _post('/change-password', {
    'username': username,
    'old_password': oldPassword,
    'new_password': newPassword,
  });

  if (r.status == 401) {
    throw ApiException(
      _message(r.body) ?? 'Password lama salah',
    );
  }

  if (r.status == 404) {
    throw ApiException(
      _message(r.body) ?? 'Username tidak ditemukan',
    );
  }

  if (r.status == 422) {
    throw ApiException(
      _message(r.body) ?? 'Data password tidak valid',
    );
  }

  if (r.status < 200 || r.status >= 300) {
    throw ApiException(
      _message(r.body) ?? 'Server membalas HTTP ${r.status}',
    );
  }
}

  Future<void> register(String id, String password) async {
    final r = await _post(AppConfig.registerPath, {
      AppConfig.loginIdField: id,
      AppConfig.loginPasswordField: password,
    });
    if (r.status == 409) {
      throw ApiException(_message(r.body) ?? 'Username sudah dipakai');
    }
    if (r.status == 422) {
      throw ApiException(_message(r.body) ?? 'Data pendaftaran tidak valid');
    }
    if (r.status == 404) {
      throw ApiException('Fitur pendaftaran belum tersedia di server');
    }
    if (r.status < 200 || r.status >= 300) {
      throw ApiException(_message(r.body) ?? 'Server membalas HTTP ${r.status}');
    }
  }
}
