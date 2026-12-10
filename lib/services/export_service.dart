
import 'export_helper_io.dart'
    if (dart.library.html) 'export_helper_web.dart' as platform;

import '../models/sensor_data.dart';

class ExportService {
  static const fileName = 'smart_rice_storage_history.csv';

  static String escape(Object v) {
    final s = '$v';

    return s.contains(RegExp(r'[",\r\n]'))
        ? '"${s.replaceAll('"', '""')}"'
        : s;
  }

  /// CSV dengan BOM UTF-8 agar terbaca benar di Excel.
  static String toCsv(List<SensorData> rows) {
    final b = StringBuffer('\uFEFF')
      ..write(
        'timestamp,temperature_c,humidity_rh,weight_g,distance_cm\r\n',
      );

    for (final r in rows) {
      b
        ..write(
          [
            r.timestamp.toUtc().toIso8601String(),
            r.temperature,
            r.humidity,
            r.weight,
            r.distance,
          ].map(escape).join(','),
        )
        ..write('\r\n');
    }

    return b.toString();
  }

  Future<void> exportAndShare(List<SensorData> rows) async {
    if (rows.isEmpty) {
      throw Exception('Riwayat masih kosong');
    }

    final csv = toCsv(rows);

    await platform.exportCsv(csv, fileName);
  }
}
