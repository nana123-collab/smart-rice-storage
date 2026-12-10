
import 'package:flutter/material.dart';
import '../app_controller.dart';
import '../models/app_settings.dart';
import '../widgets/section_header.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({
    super.key,
    required this.controller,
  });

  final AppController controller;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  final _form = GlobalKey<FormState>();

  late final TextEditingController _minW = TextEditingController(
    text: _initial.minWeight.toStringAsFixed(0),
  );

  late final TextEditingController _maxH = TextEditingController(
    text: _initial.maxHumidity.toStringAsFixed(0),
  );

  late final TextEditingController _target = TextEditingController(
    text: _initial.targetWeight.toStringAsFixed(0),
  );

  AppSettings get _initial => widget.controller.settings;

  @override
  void dispose() {
    _minW.dispose();
    _maxH.dispose();
    _target.dispose();
    super.dispose();
  }

  String? _range(
    String? value,
    double min,
    double max,
    String unit,
  ) {
    final number = double.tryParse(
      (value ?? '').replaceAll(',', '.'),
    );

    if (number == null) {
      return 'Masukkan angka yang valid';
    }

    if (number < min || number > max) {
      return 'Harus antara ${min.toStringAsFixed(0)} '
          'dan ${max.toStringAsFixed(0)} $unit';
    }

    return null;
  }

  double _num(TextEditingController controller) {
    return double.parse(
      controller.text.replaceAll(',', '.'),
    );
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) {
      return;
    }

    final messenger = ScaffoldMessenger.of(context);

    if (_num(_target) < _num(_minW)) {
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Target berat tidak boleh lebih kecil '
            'dari batas minimum',
          ),
        ),
      );
      return;
    }

    await widget.controller.updateSettings(
      widget.controller.settings.copyWith(
        minWeight: _num(_minW),
        maxHumidity: _num(_maxH),
        targetWeight: _num(_target),
      ),
    );

    if (!mounted) return;

    messenger.showSnackBar(
      const SnackBar(
        content: Text(
          'Pengaturan berhasil disimpan di perangkat ini',
        ),
      ),
    );
  }

  void _changeTheme(ThemeMode mode) {
    final controller = widget.controller;

    controller.updateSettings(
      controller.settings.copyWith(
        themeMode: mode,
      ),
    );
  }

  // ==========================================
  // DIALOG UBAH PASSWORD
  // ==========================================

  Future<void> _showChangePasswordDialog() async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return _ChangePasswordDialog(
          controller: widget.controller,
        );
      },
    );

    if (!mounted) return;

    if (result == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Password berhasil diperbarui'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;

    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final settings = controller.settings;
        final colorScheme = Theme.of(context).colorScheme;

        return Scaffold(
          appBar: AppBar(
            title: const Text('Pengaturan'),
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(
              16,
              0,
              16,
              24,
            ),
            children: [


              // ==========================================
              // AMBANG BATAS
              // ==========================================

              const SectionHeader('Ambang batas'),

              Form(
                key: _form,
                child: Column(
                  children: [
                    TextFormField(
                      controller: _minW,
                      keyboardType:
                          const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Batas minimum sisa beras (cm)',
                        helperText: 'Rentang pengaturan: 1–23,5 cm',
                        prefixIcon: Icon(
                          Icons.straighten_outlined,
                        ),
                      ),
                      validator: (value) => _range(
                        value,
                        1,
                        23.5,
                        'cm',
                      ),
                    ),

                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _maxH,
                      keyboardType:
                          const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText:
                            'Batas kelembapan maksimum (%RH)',
                        prefixIcon: Icon(
                          Icons.water_drop_outlined,
                        ),
                      ),
                      validator: (value) => _range(
                        value,
                        40,
                        100,
                        '%',
                      ),
                    ),

                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _target,
                      keyboardType:
                          const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Target berat beras (g)',
                        helperText: 'Rentang pengaturan: 100–400 gram',
                        prefixIcon: Icon(
                          Icons.flag_outlined,
                        ),
                      ),
                      validator: (value) => _range(
                        value,
                        100,
                        400,
                        'g',
                      ),
                    ),

                    const SizedBox(height: 16),

                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: _save,
                        icon: const Icon(
                          Icons.save_outlined,
                        ),
                        label: const Text(
                          'Simpan ambang batas',
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              // ==========================================
              // NOTIFIKASI
              // ==========================================

              const SectionHeader('Notifikasi'),

              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                secondary: const Icon(
                  Icons.notifications_outlined,
                ),
                title: const Text('Notifikasi'),
                subtitle: const Text(
                  'Aktifkan atau nonaktifkan pemberitahuan',
                ),
                value: settings.notifications,
                onChanged: (value) {
                  controller.updateSettings(
                    settings.copyWith(
                      notifications: value,
                    ),
                  );
                },
              ),

              // ==========================================
              // TEMA APLIKASI
              // ==========================================

              const SizedBox(height: 16),

              const SectionHeader('Tampilan aplikasi'),

              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Icon(
                            Icons.palette_outlined,
                            color: colorScheme.primary,
                            size: 24,
                          ),

                          const SizedBox(width: 12),

                          const Expanded(
                            child: Text(
                              'Tema aplikasi',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 8),

                      Text(
                        'Sesuaikan tampilan aplikasi dengan '
                        'preferensi kamu.',
                        style: Theme.of(context)
                            .textTheme
                            .bodyMedium,
                      ),

                      const SizedBox(height: 16),

                      SizedBox(
                        width: double.infinity,
                        child: SegmentedButton<ThemeMode>(
                          segments: const [
                            ButtonSegment<ThemeMode>(
                              value: ThemeMode.light,
                              label: Text('Terang'),
                              icon: Icon(
                                Icons.light_mode_outlined,
                              ),
                            ),
                            ButtonSegment<ThemeMode>(
                              value: ThemeMode.dark,
                              label: Text('Gelap'),
                              icon: Icon(
                                Icons.dark_mode_outlined,
                              ),
                            ),
                            ButtonSegment<ThemeMode>(
                              value: ThemeMode.system,
                              label: Text('Sistem'),
                              icon: Icon(
                                Icons.phone_android,
                              ),
                            ),
                          ],
                          selected: {settings.themeMode},
                          onSelectionChanged: (values) {
                            _changeTheme(values.first);
                          },
                        ),
                      ),

                      const SizedBox(height: 8),

                      Text(
                        settings.themeMode == ThemeMode.light
                            ? 'Tema terang sedang digunakan.'
                            : settings.themeMode == ThemeMode.dark
                                ? 'Tema gelap sedang digunakan.'
                                : 'Tema mengikuti pengaturan '
                                    'perangkat.',
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall,
                      ),
                    ],
                  ),
                ),
              ),

              // ==========================================
              // AKUN
              // ==========================================

              const SizedBox(height: 16),

              const SectionHeader('Akun'),

              Card(
                child: ListTile(
                  leading: Icon(
                    Icons.password_outlined,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  title: const Text('Ubah Password'),
                  subtitle: const Text(
                    'Perbarui password akun yang sedang digunakan',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: _showChangePasswordDialog,
                ),
              ),

              const SizedBox(height: 16),

              // ==========================================
              // TOMBOL KELUAR
              // ==========================================

              OutlinedButton.icon(
                onPressed: controller.logout,
                icon: const Icon(
                  Icons.logout,
                ),
                label: const Text('Keluar'),
              ),

              const SizedBox(height: 16),
            ],
          ),
        );
      },
    );
  }
}

// ==========================================
// WIDGET DIALOG UBAH PASSWORD
// ==========================================

class _ChangePasswordDialog extends StatefulWidget {
  const _ChangePasswordDialog({
    required this.controller,
  });

  final AppController controller;

  @override
  State<_ChangePasswordDialog> createState() =>
      _ChangePasswordDialogState();
}

class _ChangePasswordDialogState
    extends State<_ChangePasswordDialog> {
  final _formKey = GlobalKey<FormState>();

  final _oldPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _oldPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();

    super.dispose();
  }

  // ==========================================
  // PROSES SIMPAN PASSWORD
  // ==========================================

  Future<void> _submit() async {
    if (_saving) return;

    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
    });

    final error = await widget.controller.changePassword(
      oldPassword: _oldPasswordController.text,
      newPassword: _newPasswordController.text,
    );

    if (!mounted) return;

    if (error != null) {
      setState(() {
        _saving = false;
        _error = error;
      });
      return;
    }

    Navigator.of(context).pop(true);
  }

  // ==========================================
  // TAMPILAN DIALOG
  // ==========================================

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return PopScope(
      canPop: !_saving,
      child: AlertDialog(
        title: const Text('Ubah Password'),

        content: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // PASSWORD LAMA

                TextFormField(
                  controller: _oldPasswordController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Password lama',
                    prefixIcon: Icon(
                      Icons.lock_outline,
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Masukkan password lama';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 16),

                // PASSWORD BARU

                TextFormField(
                  controller: _newPasswordController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Password baru',
                    prefixIcon: Icon(
                      Icons.lock_reset,
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Masukkan password baru';
                    }

                    if (value.length < 6) {
                      return 'Password minimal 6 karakter';
                    }

                    if (value == _oldPasswordController.text) {
                      return 'Password baru harus berbeda';
                    }

                    return null;
                  },
                ),

                const SizedBox(height: 16),

                // KONFIRMASI PASSWORD

                TextFormField(
                  controller: _confirmPasswordController,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Konfirmasi password baru',
                    prefixIcon: Icon(
                      Icons.lock_clock_outlined,
                    ),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Ulangi password baru';
                    }

                    if (value != _newPasswordController.text) {
                      return 'Konfirmasi password tidak cocok';
                    }

                    return null;
                  },
                ),

                // PESAN ERROR

                if (_error != null) ...[
                  const SizedBox(height: 12),

                  Text(
                    _error!,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: colorScheme.error,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),

        actions: [
          TextButton(
            onPressed: _saving
                ? null
                : () {
                    Navigator.of(context).pop(false);
                  },
            child: const Text('Batal'),
          ),

          FilledButton(
            onPressed: _saving ? null : _submit,
            child: _saving
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                    ),
                  )
                : const Text('Simpan'),
          ),
        ],
      ),
    );
  }
}
