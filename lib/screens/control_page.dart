
import 'package:flutter/material.dart';
import '../app_controller.dart';
import '../models/status.dart';
import '../widgets/section_header.dart';
import '../widgets/sensor_card.dart';

class ControlPage extends StatefulWidget {
  const ControlPage({super.key, required this.controller});

  final AppController controller;

  @override
  State<ControlPage> createState() => _ControlPageState();
}

class _ControlPageState extends State<ControlPage> {
  late double _target = widget.controller.dispenseTarget;

  void _report(String? err, String ok) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(err ?? ok),
      ),
    );
  }

  // Menjalankan perintah dan menampilkan hasilnya.
  Future<void> _runApiControl(
    Future<String?> action,
    String successMessage,
  ) async {
    final err = await action;

    if (!mounted) return;

    _report(err, successMessage);
  }

  String _sub(AppController c, bool on) {
    if (c.awaitingConfirm) {
      return 'Sedang menunggu respons';
    }

    if (c.device == null) {
      return 'Belum ada informasi dari perangkat';
    }

    return on ? 'Sedang menyala' : 'Sedang mati';
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;

    return ListenableBuilder(
      listenable: c,
      builder: (context, _) {
        final cs = Theme.of(context).colorScheme;
        final t = Theme.of(context).textTheme;

        // Kipas dan heater mengikuti mode operasi.
        final apiEnabled = c.canControl;

        // Servo dapat digunakan secara mandiri.
        final servoEnabled = c.loggedIn && c.api.isConfigured;

        final auto = c.settings.autoMode;
        final poured = c.poured;

        final progress = poured == null
            ? 0.0
            : (poured / c.dispenseTarget).clamp(0.0, 1.0);

        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 36, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionHeader('Mode operasi'),

              SizedBox(
                width: double.infinity,
                child: SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(
                      value: true,
                      label: Text('Otomatis'),
                      icon: Icon(Icons.auto_mode),
                    ),
                    ButtonSegment(
                      value: false,
                      label: Text('Manual'),
                      icon: Icon(Icons.touch_app_outlined),
                    ),
                  ],
                  selected: {auto},
                  onSelectionChanged: (v) async {
                    final err = await c.setMode(v.first);

                    if (mounted) {
                      _report(
                        err,
                        v.first
                            ? 'Mode otomatis berhasil diaktifkan'
                            : 'Mode manual berhasil diaktifkan',
                      );
                    }
                  },
                ),
              ),

              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Pengaturan ini berlaku untuk kipas dan pemanas. '
                  'Dispenser beras dapat digunakan secara terpisah.',
                  style: t.bodySmall?.copyWith(
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ),

              const SectionHeader('Kipas dan pemanas'),

              Card(
                child: Column(
                  children: [
                    SwitchListTile(
                      secondary: const Icon(Icons.air),
                      title: const Text('Kipas'),
                      subtitle: Text(_sub(c, c.fanOn)),
                      value: c.fanOn,
                      onChanged: apiEnabled
                          ? (v) => _runApiControl(
                                c.setFan(v),
                                v
                                    ? 'Kipas berhasil dinyalakan'
                                    : 'Kipas berhasil dimatikan',
                              )
                          : null,
                    ),

                    const Divider(height: 1),

                    SwitchListTile(
                      secondary: const Icon(
                        Icons.local_fire_department_outlined,
                      ),
                      title: const Text('Pemanas'),
                      subtitle: Text(_sub(c, c.heaterOn)),
                      value: c.heaterOn,
                      onChanged: apiEnabled
                          ? (v) => _runApiControl(
                                c.setHeater(v),
                                v
                                    ? 'Pemanas berhasil dinyalakan'
                                    : 'Pemanas berhasil dimatikan',
                              )
                          : null,
                    ),
                  ],
                ),
              ),

              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Pastikan pemanas selalu dalam pengawasan saat digunakan.',
                  style: t.bodySmall?.copyWith(
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ),

              const SectionHeader('Dispenser beras'),

              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          const Icon(Icons.rice_bowl_outlined),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: Text('Servo dispenser'),
                          ),
                          StatusChip(
                            c.dispensing ? Level.warn : Level.none,
                            c.dispensing ? 'Mengeluarkan beras' : 'Tertutup',
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      Text(
                        'Jumlah beras yang keluar',
                        style: t.bodySmall,
                      ),

                      Text.rich(
                        TextSpan(
                          children: [
                            TextSpan(
                              text: poured == null
                                  ? '--'
                                  : poured.toStringAsFixed(0),
                              style: t.displaySmall?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            TextSpan(
                              text: ' g',
                              style: t.titleMedium,
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 8),

                      LinearProgressIndicator(
                        value: progress,
                        minHeight: 8,
                        borderRadius: BorderRadius.circular(8),
                      ),

                      const SizedBox(height: 4),

                      Text(
                        'Target ${c.dispenseTarget.round()} g · '
                        'Sisa beras: '
                        '${c.latest == null ? '--' : '${c.latest!.weight.toStringAsFixed(0)} g'}',
                        style: t.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),

                      const SizedBox(height: 16),

                      Text(
                        'Tentukan jumlah beras: ${_target.round()} g',
                        style: t.titleSmall,
                      ),

                      Slider(
                        value: _target,
                        min: 10,
                        max: 400,
                        divisions: 99,
                        label: '${_target.round()} g',
                        onChanged: c.dispensing
                            ? null
                            : (v) {
                                setState(() {
                                  _target = v;
                                });
                              },
                      ),

                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              onPressed: servoEnabled && !c.dispensing
                                  ? () => _runApiControl(
                                        c.startDispense(
                                          _target.roundToDouble(),
                                        ),
                                        'Dispenser mulai mengeluarkan beras',
                                      )
                                  : null,
                              icon: const Icon(Icons.play_arrow),
                              label: const Text('Mulai'),
                            ),
                          ),

                          const SizedBox(width: 8),

                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: servoEnabled && c.dispensing
                                  ? () => _runApiControl(
                                        c.stopDispense(),
                                        'Dispenser berhasil dihentikan',
                                      )
                                  : null,
                              icon: const Icon(Icons.stop),
                              label: const Text('Berhenti'),
                            ),
                          ),
                        ],
                      ),

                      if (!servoEnabled)
                        Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            'Dispenser belum dapat digunakan. '
                            'Silakan masuk ke akun terlebih dahulu.',
                            style: t.bodySmall?.copyWith(
                              color: cs.error,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
