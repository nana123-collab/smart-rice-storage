import 'dart:convert';

class SensorData {
  const SensorData({
    required this.temperature,
    required this.humidity,
    required this.weight,
    required this.distance,
    required this.timestamp,
  });

  final double temperature;
  final double humidity;
  final double weight;
  final double distance;
  final DateTime timestamp;

  factory SensorData.fromJson(Map<String, dynamic> j) {
    double req(String k) {
      final v = j[k];
      if (v is num) return v.toDouble();
      if (v is String) {
        final p = double.tryParse(v);
        if (p != null) return p;
      }
      throw FormatException('Field "$k" tidak ada atau bukan angka');
    }

    final ts = j['updated_at'] ??
    j['timestamp'] ??
    j['created_at'];
    final time = (ts is String ? DateTime.tryParse(ts)?.toLocal() : null) ?? DateTime.now();
    return SensorData(
      temperature: req('temperature'),
      humidity: req('humidity'),
      weight: req('weight'),
      distance: req('distance'),
      timestamp: time,
    );
  }

  /// Melempar [FormatException] jika payload bukan JSON objek yang valid.
  factory SensorData.parse(String raw) {
    final d = jsonDecode(raw);
    if (d is! Map<String, dynamic>) throw const FormatException('Payload harus berupa objek JSON');
    return SensorData.fromJson(d);
  }

  String get timeLabel => formatTime(timestamp);
}

String formatTime(DateTime t) {
  String p(int n) => n.toString().padLeft(2, '0');
  return '${p(t.day)}/${p(t.month)}/${t.year} ${p(t.hour)}:${p(t.minute)}:${p(t.second)}';
}
