
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';

import '../config.dart';
import '../models/sensor_data.dart';

class FirebaseService {
  late final FirebaseDatabase _database;

  FirebaseService() {
    _database = FirebaseDatabase.instanceFor(
      app: Firebase.app(),
      databaseURL: AppConfig.firebaseDatabaseUrl,
    );
  }

  Stream<SensorData> watchCurrentSensor() {
    return _database
        .ref('current_sensor')
        .onValue
        .map((event) {
      final value = event.snapshot.value;

      if (value == null) {
        throw const FormatException(
          'Data current_sensor belum tersedia di Firebase',
        );
      }

      if (value is! Map) {
        throw const FormatException(
          'Format current_sensor bukan objek JSON',
        );
      }

      final data = Map<String, dynamic>.from(value);

      return SensorData.fromJson(data);
    });
  }
}
