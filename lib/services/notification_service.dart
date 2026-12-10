
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  NotificationService._();

  static final NotificationService instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  static const AndroidNotificationChannel _channel =
      AndroidNotificationChannel(
    'smart_rice_storage_alerts',
    'Smart Rice Storage',
    description: 'Pemberitahuan kondisi penyimpanan dan dispenser beras',
    importance: Importance.high,
  );

  Future<bool> initialize() async {
    if (_initialized) return true;

    const androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const initializationSettings = InitializationSettings(
      android: androidSettings,
    );

    final result = await _plugin.initialize(
      settings: initializationSettings,
    );

    _initialized = result ?? false;

    if (!_initialized) return false;

    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    await android?.createNotificationChannel(_channel);

    final permission = await android?.requestNotificationsPermission();

    return permission ?? true;
  }

  Future<void> show({
    required int id,
    required String title,
    required String body,
  }) async {
    if (!_initialized) return;

    const androidDetails = AndroidNotificationDetails(
      'smart_rice_storage_alerts',
      'Smart Rice Storage',
      channelDescription:
          'Pemberitahuan kondisi penyimpanan dan dispenser beras',
      importance: Importance.high,
      priority: Priority.high,
      playSound: true,
    );

    const details = NotificationDetails(
      android: androidDetails,
    );

    await _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: details,
    );
  }

  Future<void> notifyLowRice(double distance) async {
    await show(
      id: 1001,
      title: 'Stok Beras Menipis',
      body:
          'Sisa beras hampir habis. Jarak sensor ke permukaan beras: ${distance.toStringAsFixed(1)} cm.',
    );
  }

  Future<void> notifyHighHumidity(double humidity) async {
    await show(
      id: 1002,
      title: 'Kelembapan Terlalu Tinggi',
      body:
          'Kelembapan penyimpanan mencapai ${humidity.toStringAsFixed(1)}% RH. Periksa kondisi tempat penyimpanan beras.',
    );
  }

  Future<void> notifyDispenseComplete({
    required double poured,
    required double target,
  }) async {
    await show(
      id: 1003,
      title: 'Pengeluaran Beras Selesai',
      body:
          'Beras yang dikeluarkan ${poured.toStringAsFixed(1)} gram dari target ${target.toStringAsFixed(1)} gram.',
    );
  }
}
