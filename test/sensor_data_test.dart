import 'package:flutter_test/flutter_test.dart';
import 'package:smart_rice_storage/models/sensor_data.dart';
import 'package:smart_rice_storage/services/export_service.dart';

void main() {
  const payload =
      '{"temperature":29.5,"humidity":65.0,"weight":1250.0,"distance":8.5,"timestamp":"2026-10-25T10:30:00Z"}';

  test('parse payload valid', () {
    final d = SensorData.parse(payload);
    expect(d.temperature, 29.5);
    expect(d.weight, 1250.0);
    expect(d.timestamp.toUtc().hour, 10);
  });

  test('payload tidak valid melempar FormatException', () {
    expect(() => SensorData.parse('bukan json'), throwsFormatException);
    expect(() => SensorData.parse('[1,2]'), throwsFormatException);
    expect(() => SensorData.parse('{"temperature":1}'), throwsFormatException);
  });

  test('CSV: header, baris, dan escape', () {
    final csv = ExportService.toCsv([SensorData.parse(payload)]);
    expect(csv.startsWith('\uFEFFtimestamp,'), isTrue);
    expect(csv, contains('2026-10-25T10:30:00.000Z,29.5,65.0,1250.0,8.5'));
    expect(ExportService.escape('a,"b"'), '"a,""b"""');
  });
}
