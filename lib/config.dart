/// Semua konfigurasi koneksi ada di sini. Ubah sesuai kebutuhan.
class AppConfig {
  static const firebaseDatabaseUrl =
        'https://rice-dispenser-f871b-default-rtdb.asia-southeast1.firebasedatabase.app';
  /// Samakan dengan broker dan topic yang dipakai ESP32.
  /// Perintah kontrol ikut lewat broker ini: pakai broker sendiri dengan username/password.
  static const mqttHost = 'test.mosquitto.org';
  static const mqttPort = 1883;
  static const mqttUser = ''; 
  static const mqttPassword = '';
  static const mqttTopic = 'smartricestorage/sensor'; // ESP32 -> app: data sensor
  static const mqttStatusTopic = 'smartricestorage/status'; // ESP32 -> app: status kipas/heater/servo
  static const mqttControlTopic = 'smartricestorage/control'; // app -> ESP32: perintah

  /// Alamat dasar REST API (tanpa garis miring di akhir). Kosongkan jika backend belum ada.
  /// HP Android asli: pakai IP PC, contoh 'http://192.168.1.10:8000/api'.
  static const apiBaseUrl = 'https://ricestorage.my.id/api';
  static const latestPath = '/history';
  static const historyPath = '/history';

  /// Login ke backend: POST {apiBaseUrl}{loginPath} dengan JSON {loginIdField, loginPasswordField}.
  static const loginPath = '/login';
  static const loginIdField = 'username';
  static const loginPasswordField = 'password';

  /// Pendaftaran: POST {apiBaseUrl}{registerPath} dengan JSON yang sama seperti login.
  /// Sukses = HTTP 200/201. Username sudah dipakai = 409. Data tidak valid = 422.
  static const registerPath = '/register';
  static const apiTimeout = Duration(seconds: 10);

  static const staleAfter = Duration(seconds: 30);
  static const maxHistory = 500;
}
