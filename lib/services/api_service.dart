
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../config.dart';
import '../models/sensor_data.dart';

class ApiException implements Exception {
  ApiException(this.message, {this.unauthorized = false});

  final String message;
  final bool unauthorized;

  @override
  String toString() => message;
}

class ApiService {
  ApiService(this.baseUrl, {http.Client? client})
      : _client = client ?? http.Client();

  final String baseUrl;
  final http.Client _client;

  String? token;

  bool get isConfigured => baseUrl.trim().isNotEmpty;

  Future<dynamic> _getJson(String path) async {
    if (!isConfigured) {
      throw ApiException('REST API belum dikonfigurasi');
    }

    try {
      final res = await _client
          .get(
            Uri.parse('$baseUrl$path'),
            headers: {
              'Accept': 'application/json',
              if (token != null) 'Authorization': 'Bearer $token',
            },
          )
          .timeout(AppConfig.apiTimeout);

      if (res.statusCode == 401) {
        throw ApiException(
          'Sesi berakhir, silakan login ulang',
          unauthorized: true,
        );
      }

      if (res.statusCode < 200 || res.statusCode >= 300) {
        throw ApiException('Server membalas HTTP ${res.statusCode}');
      }

      return jsonDecode(utf8.decode(res.bodyBytes));
    } on TimeoutException {
      throw ApiException('Permintaan timeout, server tidak merespons');
    } on SocketException {
      throw ApiException('Tidak ada koneksi jaringan ke server');
    } on http.ClientException catch (e) {
      throw ApiException('Kesalahan jaringan: ${e.message}');
    } on FormatException catch (e) {
      throw ApiException('Respons bukan JSON yang valid: ${e.message}');
    }
  }

  // Mengirim perintah kontrol kipas dan pemanas melalui REST API.
  Future<void> sendRelayCommand({
    required String fan,
    required String heater,
  }) async {
    if (!isConfigured) {
      throw ApiException('REST API belum dikonfigurasi');
    }

    const validValues = ['auto', 'on', 'off'];

    if (!validValues.contains(fan) ||
        !validValues.contains(heater)) {
      throw ApiException('Nilai perintah relay tidak valid');
    }

    try {
      final res = await _client
          .post(
            Uri.parse('$baseUrl/relay'),
            headers: {
              'Accept': 'application/json',
              'Content-Type': 'application/json',
              if (token != null) 'Authorization': 'Bearer $token',
            },
            body: jsonEncode({
              'fan': fan,
              'heater': heater,
            }),
          )
          .timeout(AppConfig.apiTimeout);

      if (res.statusCode == 401) {
        throw ApiException(
          'Sesi berakhir, silakan login ulang',
          unauthorized: true,
        );
      }

      if (res.statusCode < 200 || res.statusCode >= 300) {
        var message = 'Server membalas HTTP ${res.statusCode}';

        try {
          final body = jsonDecode(utf8.decode(res.bodyBytes));

          if (body is Map<String, dynamic>) {
            message = body['message']?.toString() ??
                body['error']?.toString() ??
                message;
          }
        } catch (_) {
          // Gunakan pesan HTTP jika respons bukan JSON.
        }

        throw ApiException(message);
      }
    } on TimeoutException {
      throw ApiException('Permintaan kontrol timeout');
    } on SocketException {
      throw ApiException('Tidak ada koneksi jaringan ke server');
    } on http.ClientException catch (e) {
      throw ApiException('Kesalahan jaringan: ${e.message}');
    }
  }

  // Mengatur target berat beras dan memulai proses dispensing.
Future<void> setTargetWeight(double grams) async {
  if (!isConfigured) {
    throw ApiException('REST API belum dikonfigurasi');
  }

  if (grams <= 0) {
    throw ApiException('Target berat harus lebih dari 0 gram');
  }

  try {
    final res = await _client
        .post(
          Uri.parse('$baseUrl/config'),
          headers: {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
            if (token != null) 'Authorization': 'Bearer $token',
          },
          body: jsonEncode({
            'key_name': 'target_weight',
            'value_text': grams.round().toString(),
          }),
        )
        .timeout(AppConfig.apiTimeout);

    if (res.statusCode == 401) {
      throw ApiException(
        'Sesi berakhir, silakan login ulang',
        unauthorized: true,
      );
    }

    if (res.statusCode < 200 || res.statusCode >= 300) {
      var message = 'Server membalas HTTP ${res.statusCode}';

      try {
        final body = jsonDecode(utf8.decode(res.bodyBytes));

        if (body is Map<String, dynamic>) {
          message = body['message']?.toString() ??
              body['error']?.toString() ??
              message;
        }
      } catch (_) {
        // Gunakan pesan HTTP jika respons bukan JSON.
      }

      throw ApiException(message);
    }

    // Periksa apakah backend berhasil mempublikasikan perintah MQTT.
    try {
      final body = jsonDecode(utf8.decode(res.bodyBytes));

      if (body is Map<String, dynamic> &&
          body['mqttPublished'] == false) {
        throw ApiException(
          'Target berhasil disimpan, tetapi MQTT tidak terhubung',
        );
      }
    } catch (e) {
      if (e is ApiException) rethrow;
      // Respons non-JSON tidak mengubah status HTTP yang berhasil.
    }
  } on TimeoutException {
    throw ApiException('Permintaan dispenser timeout');
  } on SocketException {
    throw ApiException('Tidak ada koneksi jaringan ke server');
  } on http.ClientException catch (e) {
    throw ApiException('Kesalahan jaringan: ${e.message}');
  }
}

// Menghentikan proses dispenser melalui backend.
Future<void> stopDispenser() async {
  if (!isConfigured) {
    throw ApiException('REST API belum dikonfigurasi');
  }

  try {
    final res = await _client
        .post(
          Uri.parse('$baseUrl/relay'),
          headers: {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
            if (token != null) 'Authorization': 'Bearer $token',
          },
          body: jsonEncode({
            'dispenser_mode': 'close',
          }),
        )
        .timeout(AppConfig.apiTimeout);

    if (res.statusCode == 401) {
      throw ApiException(
        'Sesi berakhir, silakan login ulang',
        unauthorized: true,
      );
    }

    if (res.statusCode < 200 || res.statusCode >= 300) {
      var message = 'Server membalas HTTP ${res.statusCode}';

      try {
        final body = jsonDecode(utf8.decode(res.bodyBytes));

        if (body is Map<String, dynamic>) {
          message = body['message']?.toString() ??
              body['error']?.toString() ??
              message;
        }
      } catch (_) {
        // Gunakan pesan HTTP jika respons bukan JSON.
      }

      throw ApiException(message);
    }
  } on TimeoutException {
    throw ApiException('Permintaan penghentian timeout');
  } on SocketException {
    throw ApiException('Tidak ada koneksi jaringan ke server');
  } on http.ClientException catch (e) {
    throw ApiException('Kesalahan jaringan: ${e.message}');
  }
}

  Future<SensorData> fetchLatest() async {
    final body = await _getJson(AppConfig.latestPath);

    if (body is! Map<String, dynamic>) {
      throw ApiException('Format respons tidak dikenali');
    }

    final data = body['data'];

    if (data is List) {
      if (data.isEmpty) {
        throw ApiException('Belum ada data sensor');
      }

      final first = data.first;

      if (first is! Map<String, dynamic>) {
        throw ApiException('Format data sensor tidak dikenali');
      }

      return SensorData.fromJson(first);
    }

    try {
      return SensorData.fromJson(
        data is Map<String, dynamic> ? data : body,
      );
    } on FormatException catch (e) {
      throw ApiException('Data tidak valid: ${e.message}');
    }
  }

  Future<List<SensorData>> fetchHistory() async {
    final body = await _getJson(AppConfig.historyPath);

    final list = body is List
        ? body
        : (body is Map<String, dynamic> && body['data'] is List
            ? body['data'] as List
            : null);

    if (list == null) {
      throw ApiException(
        'Format riwayat tidak dikenali '
        '(harus array atau {"data":[...]})',
      );
    }

    try {
      return [
        for (final e in list)
          if (e is Map<String, dynamic>) SensorData.fromJson(e),
      ];
    } on FormatException catch (e) {
      throw ApiException('Data riwayat tidak valid: ${e.message}');
    }
  }

  void dispose() => _client.close();
}
