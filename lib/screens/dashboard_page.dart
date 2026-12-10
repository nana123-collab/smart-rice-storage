
import 'package:flutter/material.dart';

import '../app_controller.dart';
import '../config.dart';
import '../models/sensor_data.dart';
import '../models/status.dart';
import '../services/mqtt_service.dart';
import '../widgets/humidity_gauge.dart';
import '../widgets/section_header.dart';
import '../widgets/sensor_card.dart';
import '../widgets/sensor_chart.dart';

// ============================================================
// KONFIGURASI KAPASITAS WADAH BERAS
// ============================================================


class DashboardPage extends StatefulWidget {
  const DashboardPage({
    super.key,
    required this.controller,
  });

  final AppController controller;

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  bool _showTemp = true;

  // Format angka sensor.
  String _fmt(double? value, [int decimals = 1]) {
    return value == null
        ? '--'
        : value.toStringAsFixed(decimals);
  }

  // Menghitung persentase isi wadah berdasarkan jarak.
  double _fillPercent(double? distance) {
    if (distance == null) return 0;

    const double distanceFull = 0.0;
    const double distanceEmpty = 23.5;

    final percent = ((distanceEmpty - distance) /
            (distanceEmpty - distanceFull))
        .clamp(0.0, 1.0);

    return percent * 100;
  }

  // ============================================================
  // STATUS KONEKSI MQTT
  // ============================================================

//  Widget _mqttStatus(AppController c) {
//    final status = c.mqtt.status.value;

//    final (icon, label, color) = switch (status) {
//      LinkStatus.connected => (
//          Icons.cloud_done,
//          'MQTT terhubung',
//          Colors.green,
//        ),
//      LinkStatus.connecting => (
//          Icons.sync,
//          'MQTT menghubungkan...',
//          Colors.orange,
//        ),
//      LinkStatus.failed => (
//          Icons.cloud_off,
//          'MQTT gagal',
//          Colors.red,
//        ),
//      LinkStatus.disconnected => (
//          Icons.cloud_off,
//          'MQTT terputus',
//          Colors.red,
//        ),
//      LinkStatus.idle => (
//          Icons.cloud_queue,
//          'MQTT belum aktif',
//          Colors.grey,
//        ),
//    };

//    return Chip(
//      avatar: Icon(icon, size: 18, color: color),
//      label: Text(label),
//      visualDensity: VisualDensity.compact,
//    );
//  }

  // ============================================================
  // STATUS REST API
  // ============================================================

//  Widget _apiStatus(AppController c) {
//    final status = c.apiState;

//    final (icon, label, color) = switch (status) {
//      ApiState.success => (
//          Icons.check_circle_outline,
//          'REST API aktif',
//          Colors.green,
//        ),
//      ApiState.loading => (
//          Icons.sync,
//          'REST API memuat...',
//          Colors.orange,
//        ),
//      ApiState.error => (
//          Icons.error_outline,
//          'REST API error',
//          Colors.red,
//        ),
//      ApiState.notConfigured => (
//          Icons.settings_outlined,
//          'Server belum diatur',
//          Colors.grey,
//        ),
//      ApiState.idle => (
//          Icons.cloud_queue,
//          'REST API belum aktif',
//          Colors.grey,
//        ),
//    };

//    return Chip(
//      avatar: Icon(icon, size: 18, color: color),
//      label: Text(label),
//      visualDensity: VisualDensity.compact,
//    );
//  }

  // ============================================================
  // DASHBOARD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;

    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final cs = Theme.of(context).colorScheme;
        final settings = c.settings;

        // Mengutamakan data MQTT, REST API sebagai cadangan.
        final d = c.displayLatest;

        // Status suhu dan kelembapan.
        final t = tempStatus(d?.temperature);
        final h = humidityStatus(
          d?.humidity,
          settings.maxHumidity,
        );

        // Mengambil jarak sensor ke beras dalam cm.
        final riceDistance = d?.distance;

        // Mengambil maksimal 30 data terakhir untuk grafik.
        final recent = c.history.length > 30
            ? c.history.sublist(c.history.length - 30)
            : c.history;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Beranda'),
          ),
          body: RefreshIndicator(
            onRefresh: () async {
              await c.refreshApi();
              await c.loadHistoryFromApi();
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
              children: [
                // ==========================================
                // STATUS KONEKSI
                // ==========================================

                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                 //    _mqttStatus(c),
                 //   _apiStatus(c),
                  ],
                ),

                const SizedBox(height: 8),

                // Waktu data terakhir diterima.
                Text(
                  d == null
                      ? 'Belum ada data sensor diterima'
                      : 'Data terakhir: ${formatTime(d.timestamp)}',
                  style: TextStyle(
                    color: cs.onSurfaceVariant,
                  ),
                ),

                // Pesan error MQTT.
                if (c.mqtt.error.value != null) ...[
                  const SizedBox(height: 6),
                  Text(
                    c.mqtt.error.value!,
                    style: TextStyle(
                      color: Colors.red.shade700,
                      fontSize: 12,
                    ),
                  ),
                ],

                // Tombol menghubungkan ulang MQTT.
                if (c.mqtt.status.value == LinkStatus.failed ||
                    c.mqtt.status.value == LinkStatus.disconnected)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      onPressed: c.reconnect,
                      icon: const Icon(Icons.refresh),
                      label: const Text('Hubungkan ulang MQTT'),
                    ),
                  ),

                const SizedBox(height: 12),

                // ==========================================
                // RINGKASAN KONDISI PENYIMPANAN
                // ==========================================

               _summary(
                  context,
                  d,
                  t.$1,
                  h.$1,
                  riceDistance,
                  c.isStale,
                ),

                // ==========================================
                // SENSOR SUHU DAN KELEMBAPAN
                // ==========================================

                const SectionHeader('Sensor'),

                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: SensorCard(
                          icon: Icons.thermostat,
                          label: 'Suhu',
                          value: _fmt(d?.temperature),
                          unit: '°C',
                          level: t.$1,
                          status: t.$2,
                        ),
                      ),

                      const SizedBox(width: 12),

                      Expanded(
                        child: SensorCard(
                          icon: Icons.water_drop_outlined,
                          label: 'Kelembapan',
                          value: _fmt(d?.humidity),
                          unit: '%RH',
                          level: h.$1,
                          status: h.$2,
                          visual: HumidityGauge(
                            value: d?.humidity,
                            level: h.$1,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 12),

              // ==========================================
              // BERAT BERAS KELUAR DAN JARAK PERMUKAAN BERAS
              // ==========================================

              IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      child: SensorCard(
                        icon: Icons.scale_outlined,
                        label: 'Berat Beras Keluar',
                        value: _fmt(d?.weight, 0),
                        unit: 'gram',
                        level: d == null
                            ? Level.none
                            : Level.ok,
                        status: d == null
                            ? 'Menunggu data'
                            : 'Berhasil ditimbang',
                        note: 'Berat beras yang keluar dari dispenser.',
                      ),
                    ),

                    const SizedBox(width: 12),

                    Expanded(
                    child: SensorCard(
                      icon: Icons.inventory_2_outlined,
                      label: 'Jarak Permukaan Beras',
                      value: _fmt(d?.distance, 1),
                      unit: 'cm',
                      level: d == null
                          ? Level.none
                          : Level.ok,
                      status: d == null
                          ? 'Menunggu data'
                          : 'Isi wadah: ${_fillPercent(d.distance).toStringAsFixed(0)}%',
                      note: 'Persentase perkiraan isi wadah berdasarkan jarak terukur.',
                    ),
                  ),
                  ],
                ),
              ),
                
                // ==========================================
                // GRAFIK SENSOR
                // ==========================================

                const SectionHeader('Grafik'),

                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        SegmentedButton<bool>(
                          segments: const [
                            ButtonSegment(
                              value: true,
                              label: Text('Suhu'),
                              icon: Icon(Icons.thermostat),
                            ),
                            ButtonSegment(
                              value: false,
                              label: Text('Kelembapan'),
                              icon: Icon(
                                Icons.water_drop_outlined,
                              ),
                            ),
                          ],
                          selected: {_showTemp},
                          onSelectionChanged: (value) {
                            setState(() {
                              _showTemp = value.first;
                            });
                          },
                        ),

                        const SizedBox(height: 16),

                        if (recent.isEmpty)
                          const Padding(
                            padding: EdgeInsets.all(24),
                            child: Text(
                              'Belum ada data untuk ditampilkan.',
                            ),
                          )
                        else
                          SensorChart(
                            values: [
                              for (final r in recent)
                                _showTemp
                                    ? r.temperature
                                    : r.humidity,
                            ],
                            color: _showTemp
                                ? Colors.orange
                                : cs.primary,
                          ),
                      ],
                    ),
                  ),
                ),

                // ==========================================
                // DATA REST API
                // ==========================================

                ///const SectionHeader('Data Masuk'),

               /// _apiCard(context, c),
              ],
            ),
          ),
        );
      },
    );
  }

  // ============================================================
  // RINGKASAN KONDISI PENYIMPANAN
  // ============================================================

  Widget _summary(
  BuildContext context,
  SensorData? d,
  Level temperatureLevel,
  Level humidityLevel,
  double? riceDistance,
  bool isStale,
) {
  final String title;
  final String body;
  final Level level;

  if (d == null) {
    level = Level.none;
    title = 'Menunggu data sensor';
    body = 'Dashboard akan terisi setelah data sensor tersedia.';
  } else if (temperatureLevel == Level.bad ||
      humidityLevel == Level.bad) {
    level = Level.bad;
    title = 'Risiko jamur tinggi';
    body =
        'Suhu atau kelembapan melewati batas aman. '
        'Periksa kondisi wadah penyimpanan.';
  } else if (riceDistance == null) {
    level = Level.warn;
    title = 'Data jarak belum tersedia';
    body = 'Periksa pembacaan sensor ultrasonik.';
  } else if (temperatureLevel == Level.warn ||
      humidityLevel == Level.warn) {
    level = Level.warn;
    title = 'Perlu perhatian';
    body =
        'Kondisi suhu atau kelembapan mendekati batas.';
  } else {
    level = Level.ok;
    title = 'Kondisi penyimpanan aman';
    body =
        'Suhu dan kelembapan dalam kondisi normal. '
        'Jarak beras terukur ${riceDistance.toStringAsFixed(1)} cm.';
  }

  return Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Icon(
            level == Level.bad
                ? Icons.warning_amber_rounded
                : level == Level.ok
                    ? Icons.verified_outlined
                    : Icons.eco_outlined,
            size: 36,
            color: level.color,
          ),

          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                ),

                const SizedBox(height: 4),

                Text(body),

                if (d != null && isStale) ...[
                  const SizedBox(height: 8),
                  Text(
                    'Sensor tidak mengirim data lebih dari '
                    '${AppConfig.staleAfter.inSeconds} detik.',
                    style: TextStyle(
                      color: Level.warn.color,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

  // ============================================================
  // KARTU DATA REST API
  // ============================================================

  //Widget _apiCard(BuildContext context, AppController c) {
    //final d = c.apiData;

    //final Widget body = switch (c.apiState) {
    //  ApiState.loading => const Center(
    //      child: Padding(
    //        padding: EdgeInsets.all(8),
    //        child: CircularProgressIndicator(),
    //      ),
    //    ),

    //  ApiState.notConfigured => const Text(
    //      'Alamat server belum diatur '
    //      '(apiBaseUrl di lib/config.dart).',
    //    ),

    //  ApiState.error => Text(
    //      c.apiError ?? 'Terjadi kesalahan',
    //      style: TextStyle(
    //        color: Level.bad.color,
    //      ),
    //    ),

    //  ApiState.success when d != null => Text(
    //      '${formatTime(d.timestamp)}\n'
    //      'Suhu ${d.temperature.toStringAsFixed(1)} °C · '
    //      'RH ${d.humidity.toStringAsFixed(1)}% · '
    //      'Berat keluar ${d.weight.toStringAsFixed(0)} gram · '
    //      'Jarak ultrasonik ${d.distance.toStringAsFixed(1)} cm',
    //    ),

    //  _ => const Text(
    //      'Tarik layar ke bawah atau tekan Muat ulang '
    //      'untuk mengambil data.',
    //    ),
    //};

  //  return Card(
  //    child: Padding(
  //      padding: const EdgeInsets.all(16),
  //      child: Column(
  //        crossAxisAlignment: CrossAxisAlignment.start,
  //        children: [
  //          body,

  //          const SizedBox(height: 8),

  //          Align(
  //            alignment: Alignment.centerRight,
  //            child: TextButton.icon(
  //              onPressed: c.apiState == ApiState.loading
  //                  ? null
  //                  : c.refreshApi,
  //              icon: const Icon(Icons.refresh),
  //              label: const Text('Muat ulang'),
  //            ),
  //          ],
  //        ),
  //      ),
    //    );;
  }
//}
