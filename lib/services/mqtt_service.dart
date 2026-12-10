import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';
import '../config.dart';
import '../models/device_status.dart';
import '../models/sensor_data.dart';

enum LinkStatus { idle, connecting, connected, disconnected, failed }

class MqttService {
  final status = ValueNotifier<LinkStatus>(LinkStatus.idle);
  final error = ValueNotifier<String?>(null);
  final _data = StreamController<SensorData>.broadcast();
  final _device = StreamController<DeviceStatus>.broadcast();
  MqttServerClient? _client;
  StreamSubscription<List<MqttReceivedMessage<MqttMessage>>>? _sub;
  String _statusTopic = '';

  Stream<SensorData> get data => _data.stream;
  Stream<DeviceStatus> get deviceStatus => _device.stream;

  Future<void> connect(String host, int port, String sensorTopic, String statusTopic) async {
    _teardown();
    _statusTopic = statusTopic;
    status.value = LinkStatus.connecting;
    error.value = null;
    final id = 'smart_rice_${DateTime.now().millisecondsSinceEpoch}';
    final msg = MqttConnectMessage().withClientIdentifier(id).startClean();
    if (AppConfig.mqttUser.isNotEmpty) {
      msg.authenticateAs(AppConfig.mqttUser, AppConfig.mqttPassword);
    }
    final c = MqttServerClient.withPort(host, id, port)
      ..keepAlivePeriod = 30
      ..autoReconnect = true
      ..resubscribeOnAutoReconnect = true
      ..logging(on: false)
      ..connectionMessage = msg;
    c.onConnected = () => _set(c, LinkStatus.connected);
    c.onAutoReconnect = () => _set(c, LinkStatus.connecting);
    c.onAutoReconnected = () => _set(c, LinkStatus.connected);
    c.onDisconnected = () => _set(c, LinkStatus.disconnected);
    _client = c;
    try {
      await c.connect();
    } catch (e) {
      c.disconnect();
      if (identical(_client, c)) {
        error.value = 'Gagal terhubung ke $host:$port ($e)';
        status.value = LinkStatus.failed;
      }
      return;
    }
    if (!identical(_client, c)) {
      return;
    }
    if (c.connectionStatus?.state != MqttConnectionState.connected) {
      error.value = 'Broker menolak koneksi';
      status.value = LinkStatus.failed;
      return;
    }
    status.value = LinkStatus.connected;
    c.subscribe(sensorTopic, MqttQos.atLeastOnce);
    c.subscribe(statusTopic, MqttQos.atLeastOnce);
    _sub = c.updates?.listen(_onMessages);
  }

  /// Mengirim pesan ke broker. Melempar [StateError] jika belum terhubung.
  void publish(String topic, String payload) {
    final c = _client;
    if (c == null || status.value != LinkStatus.connected) {
      throw StateError('MQTT belum terhubung, perintah tidak terkirim');
    }
    final b = MqttClientPayloadBuilder()..addString(payload);
    c.publishMessage(topic, MqttQos.atLeastOnce, b.payload!);
  }

  void _set(MqttServerClient c, LinkStatus s) {
    if (identical(_client, c)) {
      status.value = s;
    }
  }

  void _onMessages(List<MqttReceivedMessage<MqttMessage>> msgs) {
    for (final m in msgs) {
      final pub = m.payload;
      if (pub is! MqttPublishMessage) {
        continue;
      }
      try {
        final raw = MqttPublishPayload.bytesToStringAsString(pub.payload.message);
        if (m.topic == _statusTopic) {
          _device.add(DeviceStatus.parse(raw));
        } else {
          _data.add(SensorData.parse(raw));
        }
        error.value = null;
      } on FormatException catch (e) {
        error.value = 'Pesan tidak valid diabaikan: ${e.message}';
      } catch (e) {
        error.value = 'Gagal memproses pesan: $e';
      }
    }
  }

  void _teardown() {
    _sub?.cancel();
    _sub = null;
    final c = _client;
    _client = null;
    if (c != null) {
      c.autoReconnect = false;
      c.disconnect();
    }
  }

  Future<void> disconnect() async {
    _teardown();
    status.value = LinkStatus.disconnected;
  }

  void dispose() {
    _teardown();
    _data.close();
    _device.close();
    status.dispose();
    error.dispose();
  }
}
