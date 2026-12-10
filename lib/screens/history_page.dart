
import 'package:flutter/material.dart';
import '../app_controller.dart';
import '../models/sensor_data.dart';
import '../services/export_service.dart';

class HistoryPage extends StatefulWidget {
  const HistoryPage({super.key, required this.controller});

  final AppController controller;

  @override
  State<HistoryPage> createState() => _HistoryPageState();
}

class _HistoryPageState extends State<HistoryPage> {
  bool _newestFirst = true;
  bool _exporting = false;
  final _export = ExportService();

  Future<void> _doExport(List<SensorData> rows) async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _exporting = true);

    try {
      await _export.exportAndShare(rows);
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Gagal mengekspor CSV: $e')),
      );
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _loadFromApi() async {
    final messenger = ScaffoldMessenger.of(context);
    final error = await widget.controller.loadHistoryFromApi();

    if (!mounted) return;

    messenger.showSnackBar(
      SnackBar(
        content: Text(error ?? 'Riwayat berhasil diperbarui'),
      ),
    );
  }

  Future<void> _clearHistory() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hapus Riwayat?'),
        content: const Text(
          'Riwayat yang tampil di aplikasi akan dihapus. ',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      widget.controller.clearHistory();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Riwayat berhasil dibersihkan'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final cs = Theme.of(context).colorScheme;

        final rows = [...widget.controller.history]
          ..sort(
            (a, b) => _newestFirst
                ? b.timestamp.compareTo(a.timestamp)
                : a.timestamp.compareTo(b.timestamp),
          );

        return Scaffold(
          appBar: AppBar(
            title: const Text('Riwayat'),
            actions: [
              IconButton(
                tooltip: 'Perbarui riwayat',
                icon: widget.controller.historyLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.cloud_download_outlined),
                onPressed: widget.controller.historyLoading
                    ? null
                    : _loadFromApi,
              ),
              IconButton(
                tooltip: _newestFirst
                    ? 'Urutkan terlama dulu'
                    : 'Urutkan terbaru dulu',
                icon: Icon(
                  _newestFirst
                      ? Icons.arrow_downward
                      : Icons.arrow_upward,
                ),
                onPressed: () {
                  setState(() {
                    _newestFirst = !_newestFirst;
                  });
                },
              ),
              IconButton(
                tooltip: 'Ekspor CSV',
                icon: _exporting
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      )
                    : const Icon(Icons.ios_share),
                onPressed: _exporting || rows.isEmpty
                    ? null
                    : () => _doExport(rows),
              ),
              IconButton(
                tooltip: 'Hapus Riwayat',
                icon: const Icon(Icons.delete_outline),
                onPressed: rows.isEmpty ? null : _clearHistory,
              ),
            ],
          ),
          body: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${rows.length} catatan riwayat',
                        style: TextStyle(
                          fontSize: 12,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ),
                    Text(
                      _newestFirst ? 'Terbaru' : 'Terlama',
                      style: TextStyle(
                        fontSize: 12,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: rows.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.inbox_outlined,
                              size: 56,
                              color: cs.onSurfaceVariant,
                            ),
                            const SizedBox(height: 8),
                            const Text('Riwayat masih kosong'),
                          ],
                        ),
                      )
                    : ListView.separated(
                        padding: const EdgeInsets.fromLTRB(
                          16,
                          0,
                          16,
                          16,
                        ),
                        itemCount: rows.length,
                        separatorBuilder: (_, _) =>
                            const SizedBox(height: 8),
                        itemBuilder: (_, i) {
                          final r = rows[i];

                          return Card(
                            child: ListTile(
                              leading: Icon(
                                Icons.sensors,
                                color: cs.primary,
                              ),
                              title: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    formatHistoryDate(r.timestamp),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 14,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    formatHistoryTime(r.timestamp),
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: cs.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(
                                  'Suhu ${r.temperature.toStringAsFixed(1)} °C · '
                                  'Kelembapan ${r.humidity.toStringAsFixed(1)}%\n'
                                  'Berat ${r.weight.toStringAsFixed(0)} g · '
                                  'Jarak ${r.distance.toStringAsFixed(1)} cm',
                                ),
                              ),
                              isThreeLine: true,
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

String formatHistoryDate(DateTime date) {
  const days = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];

  const months = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  final day = days[date.weekday - 1];
  final month = months[date.month - 1];

  return '$day, ${date.day} $month ${date.year}';
}

String formatHistoryTime(DateTime date) {
  final hour = date.hour.toString().padLeft(2, '0');
  final minute = date.minute.toString().padLeft(2, '0');

  return '$hour:$minute WIB';
}
