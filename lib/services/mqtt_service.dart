import 'dart:async';
import 'dart:convert';
import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';

class MqttService {
  // --- Singleton Pattern ---
  static final MqttService _instance = MqttService._internal();
  factory MqttService() => _instance;
  MqttService._internal();

  // --- Variables ---
  MqttServerClient? _client;
  
  final _dataStreamController = StreamController<Map<String, dynamic>>.broadcast();
  Stream<Map<String, dynamic>> get dataStream => _dataStreamController.stream;

  bool get isConnected => _client?.connectionStatus?.state == MqttConnectionState.connected;

  // --- Topics ---
  final String _topicSensor = 'esp32/sensor';
  final String _topicStatus = 'esp32/status';
  final String _topicLed1 = 'esp32/led';
  final String _topicLed2 = 'esp32/led2';
  final String _topicRgb = 'esp32/rgb';
  
  final String _topicBuzzer = 'esp32/buzzer';
  final String _topicAlarm = 'esp32/alarm/set';

  // --- Core Function: Connect ---
  Future<bool> connect(String host, String username, String password) async {
    // ... (KODE BAGIAN INI SAMA PERSIS SEPERTI SEBELUMNYA, TIDAK PERLU DIUBAH) ...
    String clientId = 'flutter_app_${DateTime.now().millisecondsSinceEpoch}';
    _client = MqttServerClient(host, clientId);
    _client!.port = 1883;
    _client!.logging(on: false);
    _client!.keepAlivePeriod = 30;
    _client!.onDisconnected = _onDisconnected;
    
    final connMess = MqttConnectMessage()
        .withClientIdentifier(clientId)
        .withWillTopic('clients/flutter')
        .withWillMessage('Flutter App Disconnected')
        .startClean()
        .withWillQos(MqttQos.atLeastOnce);
    
    _client!.connectionMessage = connMess;

    try {
      print('MQTT: Connecting to $host...');
      await _client!.connect(username, password);
    } catch (e) {
      print('MQTT: Connection Exception - $e');
      _client!.disconnect();
      return false;
    }

    if (_client!.connectionStatus!.state == MqttConnectionState.connected) {
      print('MQTT: Connected');
      _subscribeTopics();
      _listenToMessages();
      return true;
    } else {
      _client!.disconnect();
      return false;
    }
  }

  // --- Subscribe ---
  void _subscribeTopics() {
    if (isConnected) {
      _client!.subscribe(_topicSensor, MqttQos.atMostOnce);
      _client!.subscribe(_topicStatus, MqttQos.atMostOnce);
      // Feedback topics
      _client!.subscribe(_topicLed1, MqttQos.atMostOnce);
      _client!.subscribe(_topicLed2, MqttQos.atMostOnce);
      _client!.subscribe(_topicRgb, MqttQos.atMostOnce);
      _client!.subscribe(_topicBuzzer, MqttQos.atMostOnce);
      _client!.subscribe(_topicAlarm, MqttQos.atMostOnce);
      print('MQTT: Subscribed to topics');
    }
  }

  // --- Listen Incoming Data ---
  void _listenToMessages() {
    _client!.updates!.listen((List<MqttReceivedMessage<MqttMessage?>>? c) {
      final recMess = c![0].payload as MqttPublishMessage;
      final payload = MqttPublishPayload.bytesToStringAsString(recMess.payload.message);
      final topic = c[0].topic;

      // Parsing JSON dan kirim ke UI via Stream
      try {
        final Map<String, dynamic> data = json.decode(payload);
        data['source_topic'] = topic; 
        _dataStreamController.add(data);
      } catch (e) {
        print('MQTT: Error parsing JSON - $e');
      }
    });
  }

  // --- Publish Generic ---
  void publish(String topic, Map<String, dynamic> jsonMessage) {
    if (isConnected) {
      final builder = MqttClientPayloadBuilder();
      builder.addString(json.encode(jsonMessage));
      _client!.publishMessage(topic, MqttQos.exactlyOnce, builder.payload!);
    }
  }

  // --- FUNGSI KHUSUS (Helper Methods) ---
  
  // Kirim Warna RGB
  void setRgbColor(int r, int g, int b) {
    publish(_topicRgb, {'r': r, 'g': g, 'b': b});
  }

  // Kirim Perintah Buzzer Manual
  void setBuzzerManual(bool state) {
    publish(_topicBuzzer, {'state': state});
  }

  // Set Alarm
  void setAlarm(int hour, int minute, bool enabled) {
    publish(_topicAlarm, {
      'hour': hour,
      'minute': minute,
      'enabled': enabled
    });
  }

  // --- Disconnect ---
  void disconnect() {
    _client?.disconnect();
  }

  void _onDisconnected() {
    print('MQTT: Disconnected');
  }
}