import 'dart:convert';

/// Status alat yang dilaporkan ESP32, contoh:
/// {"fan":true,"heater":false,"servo":"dispensing","dispensed":120.5}
/// "servo": "idle" | "dispensing" ("dispensed" opsional, gram).
class DeviceStatus {
  const DeviceStatus({required this.fan, required this.heater, required this.dispensing, this.dispensed});

  final bool fan;
  final bool heater;
  final bool dispensing;
  final double? dispensed;

  static bool _bool(dynamic v) =>
      v == true || v == 1 || (v is String && const ['on', 'true', '1'].contains(v.toLowerCase()));

  factory DeviceStatus.parse(String raw) {
    final d = jsonDecode(raw);
    if (d is! Map<String, dynamic>) {
      throw const FormatException('Status alat harus berupa objek JSON');
    }
    final servo = d['servo'];
    final dispensed = d['dispensed'];
    return DeviceStatus(
      fan: _bool(d['fan']),
      heater: _bool(d['heater']),
      dispensing: servo is String ? const ['open', 'dispensing'].contains(servo.toLowerCase()) : _bool(servo),
      dispensed: dispensed is num ? dispensed.toDouble() : null,
    );
  }
}
