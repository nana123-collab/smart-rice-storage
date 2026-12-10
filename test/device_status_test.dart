import 'package:flutter_test/flutter_test.dart';
import 'package:smart_rice_storage/models/device_status.dart';

void main() {
  test('parse status alat', () {
    final s = DeviceStatus.parse('{"fan":true,"heater":0,"servo":"dispensing","dispensed":120.5}');
    expect(s.fan, isTrue);
    expect(s.heater, isFalse);
    expect(s.dispensing, isTrue);
    expect(s.dispensed, 120.5);
  });

  test('status tanpa dispensed dan payload rusak', () {
    expect(DeviceStatus.parse('{"fan":"on","servo":"idle"}').dispensed, isNull);
    expect(() => DeviceStatus.parse('[1]'), throwsFormatException);
  });
}
