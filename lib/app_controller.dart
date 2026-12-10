
import 'dart:async';
// import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'config.dart';
import 'models/app_settings.dart';
import 'models/device_status.dart';
import 'models/sensor_data.dart';
import 'services/api_service.dart';
import 'services/auth_service.dart';
import 'services/firebase_service.dart';
import 'services/mqtt_service.dart';
import 'services/settings_service.dart';
import 'services/notification_service.dart';

enum ApiState {
  notConfigured,
  idle,
  loading,
  success,
  error,
}

class AppController extends ChangeNotifier {
  AppController({
    SettingsService? settingsService,
    ApiService? api,
    AuthService? auth,
    MqttService? mqttService,
    FirebaseService? firebaseService,
  })  : _settingsService = settingsService ?? SettingsService(),
        api = api ?? ApiService(AppConfig.apiBaseUrl),
        _auth = auth ?? AuthService(AppConfig.apiBaseUrl),
        mqtt = mqttService ?? MqttService(),
        _firebaseService = firebaseService ?? FirebaseService();

  final SettingsService _settingsService;
  final AuthService _auth;

  final ApiService api;
  final MqttService mqtt;
  final FirebaseService _firebaseService;

  final NotificationService _notification =
    NotificationService.instance;

  // Penanda agar notifikasi tidak muncul berulang.
  bool _lowRiceAlertActive = false;
  bool _highHumidityAlertActive = false;

  // ============================================================
  // PENGATURAN DAN LOGIN
  // ============================================================

  AppSettings settings = const AppSettings();

  bool loggedIn = false;
  String? username;

  // ============================================================
  // DATA SENSOR
  // ============================================================

  SensorData? latest;
  SensorData? apiData;
  SensorData? firebaseData;

  DateTime? lastReceived;
  DateTime? firebaseLastReceived;

  String? firebaseError;

  final List<SensorData> history = [];

  bool historyLoading = false;

  ApiState apiState = ApiState.idle;

  String? apiError;

  /// Firebase menjadi sumber utama.
  /// MQTT dan REST API menjadi sumber cadangan.
  SensorData? get displayLatest =>
      firebaseData ?? latest ?? apiData;

  /// Memeriksa apakah data MQTT sudah terlalu lama.
  bool get isStale =>
      lastReceived == null ||
      DateTime.now().difference(lastReceived!) >
          AppConfig.staleAfter;

  /// Memeriksa apakah data Firebase sudah terlalu lama.
  bool get isFirebaseStale =>
      firebaseLastReceived == null ||
      DateTime.now().difference(firebaseLastReceived!) >
          AppConfig.staleAfter;

  // ============================================================
  // KONTROL PERANGKAT
  // ============================================================

  DeviceStatus? device;

  bool fanOn = false;
  bool heaterOn = false;
  bool dispensing = false;
  bool awaitingConfirm = false;

  double dispenseTarget = 100;

  double? _baseline;

  // Menandai dispenser sudah mencapai target.
  bool _dispenseCompleted = false;

  // Mencegah pengiriman perintah tutup berulang kali.
  bool _stoppingAtTarget = false;

  // Menyimpan berat terakhir yang sudah dikeluarkan.
  double? _completedPoured;

  // ============================================================
  // STREAM DAN TIMER
  // ============================================================

  StreamSubscription<SensorData>? _sub;
  StreamSubscription<DeviceStatus>? _statusSub;
  StreamSubscription<SensorData>? _firebaseSub;

  Timer? _ticker;

  bool _disposed = false;
  bool _refreshingApi = false;
  bool _mqttListenersAttached = false;

  // ============================================================
  // INISIALISASI
  // ============================================================

  Future<void> init() async {
    settings = await _settingsService.load();

    loggedIn = await _settingsService.loadLoggedIn();

    api.token = await _settingsService.loadToken();
    username = await _settingsService.loadUsername();

    // Sesi hanya valid jika token masih tersedia.
    if (loggedIn && api.token == null) {
      loggedIn = false;
      await _settingsService.saveLoggedIn(false);
    }

    if (loggedIn) {
      _startServices();
    }

    notifyListeners();
  }

  // ============================================================
  // PENGATURAN
  // ============================================================

  Future<void> updateSettings(AppSettings s) async {
    settings = s;

    notifyListeners();

    await _settingsService.save(s);
  }

  // ============================================================
  // LOGIN
  // ============================================================

  Future<String?> login(String id, String password) async {
    try {
      api.token = await _auth.login(id, password);

      await _settingsService.saveToken(api.token);
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return 'Kesalahan tak terduga: $e';
    }

    loggedIn = true;
    username = id;

    await _settingsService.saveLoggedIn(true);
    await _settingsService.saveUsername(id);

    _startServices();

    notifyListeners();

    return null;
  }

  // ============================================================
  // UBAH PASSWORD
  // ============================================================

  Future<String?> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    if (username == null || username!.isEmpty) {
      return 'Username tidak ditemukan. Silakan login kembali.';
    }

    try {
      await _auth.changePassword(
        username: username!,
        oldPassword: oldPassword,
        newPassword: newPassword,
      );

      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return 'Kesalahan tak terduga: $e';
    }
  }

  // ============================================================
  // REGISTER
  // ============================================================

  Future<String?> register(String id, String password) async {
    try {
      await _auth.register(id, password);

      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return 'Kesalahan tak terduga: $e';
    }
  }

  // ============================================================
  // LOGOUT
  // ============================================================

  Future<void> logout() async {
    await _stopServices();

    loggedIn = false;
    username = null;

    await _settingsService.saveUsername(null);

    api.token = null;

    latest = null;
    apiData = null;
    firebaseData = null;

    lastReceived = null;
    firebaseLastReceived = null;
    firebaseError = null;

    history.clear();

    device = null;

    fanOn = false;
    heaterOn = false;
    dispensing = false;
    awaitingConfirm = false;

    _baseline = null;
    _dispenseCompleted = false;
    _stoppingAtTarget = false;
    _completedPoured = null;

    await _settingsService.saveToken(null);
    await _settingsService.saveLoggedIn(false);

    notifyListeners();
  }

  // ============================================================
  // MENJALANKAN SERVICE
  // ============================================================

  void _startServices() {
    unawaited(_notification.initialize());

    // Berlangganan data sensor MQTT.
    _sub ??= mqtt.data.listen(_onData);

    // Berlangganan status perangkat MQTT.
    _statusSub ??= mqtt.deviceStatus.listen(_onStatus);

    // Berlangganan data sensor Firebase.
    _firebaseSub ??= _firebaseService
        .watchCurrentSensor()
        .listen(
          _onFirebaseData,
          onError: _onFirebaseError,
        );

    // Memantau perubahan status dan error MQTT.
    if (!_mqttListenersAttached) {
      mqtt.status.addListener(notifyListeners);
      mqtt.error.addListener(notifyListeners);
      _mqttListenersAttached = true;
    }

    // Mengambil data REST API setiap 15 detik.
    _ticker ??= Timer.periodic(
      const Duration(seconds: 15),
      (_) => refreshApi(),
    );

    // Menghubungkan MQTT.
    unawaited(reconnect());

    // Mengambil data REST API dan riwayat.
    unawaited(refreshApi());
    unawaited(loadHistoryFromApi());
  }

  // ============================================================
  // MENGHENTIKAN SERVICE
  // ============================================================

  Future<void> _stopServices() async {
    _ticker?.cancel();
    _ticker = null;

    await _sub?.cancel();
    _sub = null;

    await _statusSub?.cancel();
    _statusSub = null;

    await _firebaseSub?.cancel();
    _firebaseSub = null;

    if (_mqttListenersAttached) {
      mqtt.status.removeListener(notifyListeners);
      mqtt.error.removeListener(notifyListeners);
      _mqttListenersAttached = false;
    }

    await mqtt.disconnect();
  }

  // ============================================================
  // RECONNECT MQTT
  // ============================================================

  Future<void> reconnect() async {
    await mqtt.connect(
      AppConfig.mqttHost,
      AppConfig.mqttPort,
      AppConfig.mqttTopic,
      AppConfig.mqttStatusTopic,
    );
  }

  // ============================================================
  // CEK DISPENSER SELESAI BERDASARKAN BERAT GELAS
  // ============================================================

  Future<void> _checkDispenseCompletion(
    SensorData data,
  ) async {
    if (!dispensing ||
        _baseline == null ||
        _stoppingAtTarget ||
        _dispenseCompleted) {
      return;
    }

    // Berat beras yang sudah masuk ke gelas.
    final pouredWeight = data.weight - _baseline!;

    // Simpan berat terakhir.
    if (pouredWeight >= 0) {
      _completedPoured = pouredWeight;
    }

    // Belum mencapai target.
    if (pouredWeight < dispenseTarget) return;

    // Kirim notifikasi jika fitur diaktifkan.
    if (settings.notifications) {
      unawaited(
        _notification.notifyDispenseComplete(
          poured: pouredWeight,
          target: dispenseTarget,
        ),
      );
    }

    // Tandai proses penutupan sedang berlangsung.
    _stoppingAtTarget = true;
    _dispenseCompleted = true;

    // Perbarui tampilan agar tombol Hentikan nonaktif.
    dispensing = false;
    awaitingConfirm = true;

    notifyListeners();

    try {
      // Kirim perintah tutup servo melalui backend.
      await api.stopDispenser();

      // Perintah penutupan berhasil dikirim.
      awaitingConfirm = false;
      _baseline = null;
      device = null;
      apiError = null;
    } on ApiException catch (e) {
      // Jika API gagal, izinkan percobaan berikutnya.
      _dispenseCompleted = false;
      dispensing = true;
      awaitingConfirm = false;

      apiError = e.message;
    } catch (e) {
      _dispenseCompleted = false;
      dispensing = true;
      awaitingConfirm = false;

      apiError = 'Gagal menutup dispenser otomatis: $e';
    } finally {
      _stoppingAtTarget = false;
      notifyListeners();
    }
  }

  void _checkSensorNotifications(SensorData data) {
  if (!settings.notifications) {
    _lowRiceAlertActive = false;
    _highHumidityAlertActive = false;
    return;
  }

  // ==========================================
  // PERINGATAN STOK BERAS
  // ==========================================

  final lowRice = data.distance >= settings.minWeight;

  if (lowRice && !_lowRiceAlertActive) {
    _lowRiceAlertActive = true;

    unawaited(
      _notification.notifyLowRice(data.distance),
    );
  } else if (!lowRice) {
    _lowRiceAlertActive = false;
  }

  // ==========================================
  // PERINGATAN KELEMBAPAN
  // ==========================================

  final highHumidity =
      data.humidity >= settings.maxHumidity;

  if (highHumidity && !_highHumidityAlertActive) {
    _highHumidityAlertActive = true;

    unawaited(
      _notification.notifyHighHumidity(data.humidity),
    );
  } else if (!highHumidity) {
    _highHumidityAlertActive = false;
  }
}

  // ============================================================
  // MENERIMA DATA SENSOR FIREBASE
  // ============================================================

  void _onFirebaseData(SensorData data) {
  firebaseData = data;
  firebaseLastReceived = DateTime.now();
  firebaseError = null;

  _checkSensorNotifications(data);

  unawaited(_checkDispenseCompletion(data));

  notifyListeners();
}

  // ============================================================
  // ERROR FIREBASE
  // ============================================================

  void _onFirebaseError(Object error) {
    firebaseError = error.toString();

    notifyListeners();
  }

  // ============================================================
  // MENERIMA DATA SENSOR MQTT
  // ============================================================

  void _onData(SensorData data) {
    latest = data;
    lastReceived = DateTime.now();

    // Periksa target berat dari data MQTT.
    unawaited(_checkDispenseCompletion(data));

    notifyListeners();
  }

  // ============================================================
  // MENERIMA STATUS PERANGKAT MQTT
  // ============================================================

  void _onStatus(DeviceStatus s) {
    device = s;

    fanOn = s.fan;
    heaterOn = s.heater;

    // Jangan aktifkan kembali dispenser jika target sudah tercapai.
    dispensing = _dispenseCompleted ? false : s.dispensing;

    // Jangan mengubah status selama perintah penutupan berjalan.
    if (!_stoppingAtTarget) {
      awaitingConfirm = false;
    }

    notifyListeners();
  }

  // ============================================================
  // STATUS KONTROL
  // ============================================================

  bool get canControl =>
      loggedIn &&
      api.isConfigured &&
      !settings.autoMode;

  // ============================================================
  // MENGHITUNG BERAT BERAS YANG DITUANG
  // ============================================================

  double? get poured {
    final base = _baseline;
    final now = displayLatest?.weight;

    if (base != null && now != null) {
      return math.max(0, now - base);
    }

    return _completedPoured ?? device?.dispensed;
  }

  // ============================================================
  // KONTROL FAN
  // ============================================================

  Future<String?> setFan(bool on) async {
    try {
      await api.sendRelayCommand(
        fan: on ? 'on' : 'off',
        heater: heaterOn ? 'on' : 'off',
      );

      fanOn = on;
      awaitingConfirm = true;

      notifyListeners();

      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return 'Gagal mengontrol fan: $e';
    }
  }

  // ============================================================
  // KONTROL HEATER
  // ============================================================

  Future<String?> setHeater(bool on) async {
    try {
      await api.sendRelayCommand(
        fan: fanOn ? 'on' : 'off',
        heater: on ? 'on' : 'off',
      );

      heaterOn = on;
      awaitingConfirm = true;

      notifyListeners();

      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return 'Gagal mengontrol heater: $e';
    }
  }

  // ============================================================
  // MENJALANKAN DISPENSER
  // ============================================================

  Future<String?> startDispense(double grams) async {
    if (grams <= 0) {
      return 'Target berat harus lebih dari 0 gram';
    }

    try {
      // Catat berat awal gelas sebelum dispenser berjalan.
      final initialWeight = displayLatest?.weight;

      if (initialWeight == null) {
        return 'Data berat gelas belum tersedia';
      }

      // Kirim target ke backend.
      await api.setTargetWeight(grams);

      // Reset status proses sebelumnya.
      _dispenseCompleted = false;
      _stoppingAtTarget = false;
      _completedPoured = null;

      dispensing = true;
      dispenseTarget = grams;
      _baseline = initialWeight;

      device = null;
      awaitingConfirm = true;

      notifyListeners();

      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return 'Gagal menjalankan dispenser: $e';
    }
  }

  // ============================================================
  // MENGHENTIKAN DISPENSER
  // ============================================================

  Future<String?> stopDispense() async {
    try {
      await api.stopDispenser();

      dispensing = false;
      awaitingConfirm = true;

      _baseline = null;
      _dispenseCompleted = true;
      _stoppingAtTarget = false;

      notifyListeners();

      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return 'Gagal menghentikan dispenser: $e';
    }
  }

  // ============================================================
  // MENGUBAH MODE OTOMATIS / MANUAL
  // ============================================================

  Future<String?> setMode(bool auto) async {
    try {
      final fanCommand = auto ? 'auto' : (fanOn ? 'on' : 'off');
      final heaterCommand = auto ? 'auto' : (heaterOn ? 'on' : 'off');

      await api.sendRelayCommand(
        fan: fanCommand,
        heater: heaterCommand,
      );

      await updateSettings(
        settings.copyWith(autoMode: auto),
      );

      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (e) {
      return 'Gagal mengubah mode: $e';
    }
  }

  // ============================================================
  // MENGAMBIL DATA TERBARU DARI REST API
  // ============================================================

  Future<void> refreshApi() async {
    if (!api.isConfigured) {
      apiState = ApiState.notConfigured;
      notifyListeners();
      return;
    }

    // Mencegah permintaan API bertumpuk.
    if (_refreshingApi) {
      return;
    }

    _refreshingApi = true;

    apiState = ApiState.loading;
    apiError = null;

    notifyListeners();

    try {
      final result = await api.fetchLatest();

      // REST API menjadi sumber cadangan.
      apiData = result;

      apiState = ApiState.success;
    } on ApiException catch (e) {
      if (e.unauthorized) {
        await logout();
        return;
      }

      apiError = e.message;
      apiState = ApiState.error;
    } catch (e) {
      apiError = 'Kesalahan tak terduga: $e';
      apiState = ApiState.error;
    } finally {
      _refreshingApi = false;
      notifyListeners();
    }
  }

  // ============================================================
  // MENGAMBIL RIWAYAT DARI REST API
  // ============================================================

  Future<String?> loadHistoryFromApi() async {
    if (!api.isConfigured) {
      return 'Data belum dapat dimuat';
    }

    historyLoading = true;
    notifyListeners();

    try {
      // Mengambil riwayat dari API.
      final rows = await api.fetchHistory();

      // Mengganti daftar riwayat dengan data terbaru dari API.
      history
        ..clear()
        ..addAll(rows);

      // Mengurutkan data berdasarkan waktu.
      history.sort(
        (a, b) => a.timestamp.compareTo(b.timestamp),
      );

      // Membatasi jumlah riwayat.
      while (history.length > AppConfig.maxHistory) {
        history.removeAt(0);
      }

      return null;
    } on ApiException catch (e) {
      if (e.unauthorized) {
        await logout();
      }

      return e.message;
    } catch (e) {
      return 'Gagal memuat riwayat: $e';
    } finally {
      historyLoading = false;
      notifyListeners();
    }
  }

  // ============================================================
  // MENGHAPUS RIWAYAT DARI TAMPILAN
  // ============================================================

  void clearHistory() {
    history.clear();
    notifyListeners();
  }

  // ============================================================
  // NOTIFY LISTENERS
  // ============================================================

  @override
  void notifyListeners() {
    if (!_disposed) {
      super.notifyListeners();
    }
  }

  // ============================================================
  // DISPOSE
  // ============================================================

  @override
  void dispose() {
    _disposed = true;

    _ticker?.cancel();

    _sub?.cancel();
    _statusSub?.cancel();
    _firebaseSub?.cancel();

    if (_mqttListenersAttached) {
      mqtt.status.removeListener(notifyListeners);
      mqtt.error.removeListener(notifyListeners);
      _mqttListenersAttached = false;
    }

    mqtt.dispose();
    api.dispose();

    super.dispose();
  }
}
