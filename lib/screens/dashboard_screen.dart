import 'dart:async';
import 'package:flutter/material.dart';
import '../services/mqtt_service.dart';
import 'login_screen.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/firestore_service.dart';
import '../widgets/history_chart.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart'; 

class DashboardScreen extends StatefulWidget {
  @override
  _DashboardScreenState createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  // --- Device Management ---
  String selectedDevice = 'esp32-1';
  List<String> availableDevices = ['esp32-1'];

  // --- Variabel State Sensor ---
  double temperature = 0.0;
  double humidity = 0.0;
  
  String deviceStatus = 'Offline';
  int uptimeSeconds = 0;
  int wifiRssi = 0;
  int freeHeap = 0;

  // --- State Kontrol ---
  bool led1State = false;
  bool led2State = false;
  
  // State RGB
  Color currentRgbColor = Colors.black; // Default mati
  
  // State Alarm & Buzzer
  bool isBuzzerRinging = false; // Status buzzer lagi bunyi atau tidak
  TimeOfDay alarmTime = TimeOfDay(hour: 0, minute: 0); // Jadwal alarm
  bool isAlarmEnabled = false;

  // --- Logic Variables ---
  StreamSubscription? _mqttSubscription;
  Timer? _uptimeTimer;
  final MqttService _mqttService = MqttService();
  final FirestoreService _firestoreService = FirestoreService();
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _startListeningToMqtt();
    _startUptimeTimer();
  }

  @override
  void dispose() {
    _mqttSubscription?.cancel();
    _uptimeTimer?.cancel();
    _scrollController.dispose();
    super.dispose();
  }

  // --- LOGIC: Listen Data ---
  void _startListeningToMqtt() {
    _mqttSubscription = _mqttService.dataStream.listen((data) {
      if (mounted) {
        setState(() {
          _processIncomingData(data);
        });
      }
    });
  }

  void _processIncomingData(Map<String, dynamic> data) {
    String incomingDeviceName = data['device'] ?? 'unknown';
    
    if (incomingDeviceName != 'unknown' && !availableDevices.contains(incomingDeviceName)) {
      availableDevices.add(incomingDeviceName);
    }

    if (incomingDeviceName != selectedDevice) {
      return;
    }

    String topic = data['source_topic'];

    if (topic.contains('sensor')) {
      temperature = (data['temperature'] ?? 0).toDouble();
      humidity = (data['humidity'] ?? 0).toDouble();
    } 
    // UPDATE: Parsing Status yang lebih kompleks
    else if (topic.contains('status')) {
      String rawStatus = data['status'] ?? 'offline';
      deviceStatus = rawStatus[0].toUpperCase() + rawStatus.substring(1);
      
      if (data.containsKey('uptime')) uptimeSeconds = data['uptime'];
      wifiRssi = data['wifi_rssi'] ?? 0;
      freeHeap = data['free_heap'] ?? 0;

      // Parsing LED
      if (data.containsKey('led1')) led1State = data['led1'];
      if (data.containsKey('led2')) led2State = data['led2'];
      
      // Parsing RGB (Format JSON: {"r":255, "g":0, "b":0})
      if (data.containsKey('rgb')) {
        int r = data['rgb']['r'];
        int g = data['rgb']['g'];
        int b = data['rgb']['b'];
        currentRgbColor = Color.fromARGB(255, r, g, b);
      }

      // Parsing Alarm & Buzzer
      if (data.containsKey('buzzer')) isBuzzerRinging = data['buzzer'];
      if (data.containsKey('alarm')) {
        // --- PERBAIKAN DI SINI ---
        int h = data['alarm']['hour'] ?? 0;
        int m = data['alarm']['minute'] ?? 0;

        // Validasi: Jika jam/menit -1 (belum diset dari ESP32), paksa jadi 0
        if (h < 0 || h > 23) h = 0;
        if (m < 0 || m > 59) m = 0;

        alarmTime = TimeOfDay(hour: h, minute: m);
        
        isAlarmEnabled = data['alarm']['enabled'] ?? false;
      }
    }
  }

  void _startUptimeTimer() {
    _uptimeTimer = Timer.periodic(Duration(seconds: 1), (timer) {
      if (deviceStatus == 'Online') {
        setState(() {
          uptimeSeconds++;
        });
      }
    });
  }

  String _formatUptime(int seconds) {
    Duration d = Duration(seconds: seconds);
    String twoDigits(int n) => n.toString().padLeft(2, "0");
    return "${twoDigits(d.inHours)}:${twoDigits(d.inMinutes.remainder(60))}:${twoDigits(d.inSeconds.remainder(60))}";
  }

  // --- LOGIC: CONTROL ACTIONS ---
  
  void _toggleLed(int ledIndex, bool value) {
    // Optimistic Update
    setState(() {
      if (ledIndex == 1) led1State = value;
      if (ledIndex == 2) led2State = value;
    });
    
    if (ledIndex == 1) _mqttService.publish('esp32/led', {'led': value});
    else _mqttService.publish('esp32/led2', {'led2': value});
  }

  // Fungsi Kirim RGB
  void _updateRgbColor(Color color) {
    // Kita kirim data mentah (0-255). 
    // Untuk mengatur intensitas, user cukup memilih warna yang lebih gelap di ColorPicker.
    _mqttService.setRgbColor(color.red, color.green, color.blue);
    setState(() {
      currentRgbColor = color;
    });
  }

  // Fungsi Matikan RGB
  void _turnOffRgb() {
    _mqttService.setRgbColor(0, 0, 0); // Kirim Hitam (Mati)
  }

  // Fungsi Alarm & Buzzer
  void _toggleBuzzerManual() {
    // Toggle kebalikan dari state sekarang
    _mqttService.setBuzzerManual(!isBuzzerRinging);
  }

  void _saveAlarm(TimeOfDay time, bool enabled) {
    _mqttService.setAlarm(time.hour, time.minute, enabled);
    // Kita update lokal dulu biar responsif
    setState(() {
      alarmTime = time;
      isAlarmEnabled = enabled;
    });
  }

  void _handleLogout() {
    _mqttService.disconnect();
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => LoginScreen()),
    );
  }

  // --- UI BUILD ---
  @override
  Widget build(BuildContext context) {
    Color statusColor = deviceStatus == 'Online' ? Colors.green : Colors.red;

    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        backgroundColor: Colors.blue[900],
        foregroundColor: Colors.white,
        title: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            dropdownColor: Colors.blue[800],
            value: selectedDevice,
            icon: Icon(Icons.arrow_drop_down, color: Colors.white),
            style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
            onChanged: (String? newValue) {
              setState(() {
                selectedDevice = newValue!;
                deviceStatus = 'Waiting...';
              });
            },
            items: availableDevices.map<DropdownMenuItem<String>>((String value) {
              return DropdownMenuItem<String>(
                value: value,
                child: Row(children: [
                    Icon(Icons.devices, color: Colors.white70, size: 18),
                    SizedBox(width: 8),
                    Text(value),
                ]),
              );
            }).toList(),
          ),
        ),
        actions: [
          IconButton(icon: Icon(Icons.exit_to_app), onPressed: _handleLogout)
        ],
      ),
      body: SingleChildScrollView(
        controller: _scrollController, 
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // CARD STATUS
            _buildStatusCard(statusColor),
            SizedBox(height: 16),
            
            // CARD SENSOR
            _buildSensorCard(),
            SizedBox(height: 16),
            
            // CARD LED CONTROL
            _buildControlCard(),
            SizedBox(height: 16),

            // CARD RGB CONTROL (BARU)
            _buildRgbCard(),
            SizedBox(height: 16),

            // CARD ALARM & BUZZER (BARU)
            _buildAlarmCard(),
            SizedBox(height: 24),

            // CHART
            Text("Analitik Data ($selectedDevice)", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            SizedBox(height: 10),
            
            _buildHistoryChart(),
            SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  // --- WIDGETS ---
  // Card RGB (Smart Lamp)
  Widget _buildRgbCard() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.color_lens, color: Colors.purple),
                SizedBox(width: 10),
                Text("Smart RGB Lamp", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                Spacer(),
                // Indikator Warna
                Container(
                  width: 24, height: 24,
                  decoration: BoxDecoration(
                    color: currentRgbColor,
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.grey),
                  ),
                ),
              ],
            ),
            SizedBox(height: 15),
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.blue[50]),
                    child: Text("Pilih Warna", style: TextStyle(color: Colors.blue[900])),
                    onPressed: () {
                      // Munculkan Color Picker
                      showDialog(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: Text('Pilih Warna Lampu'),
                          content: SingleChildScrollView(
                            child: ColorPicker(
                              pickerColor: currentRgbColor,
                              onColorChanged: (color) {
                                // Kita kirim saat user geser (realtime) atau bisa di tombol 'Select'
                                _updateRgbColor(color);
                              },
                              enableAlpha: false, // ESP32 kita gak pake alpha channel
                              displayThumbColor: true,
                            ),
                          ),
                          actions: [
                            TextButton(
                              child: Text('Selesai'),
                              onPressed: () => Navigator.of(context).pop(),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(backgroundColor: Colors.red[50]),
                    child: Text("Matikan", style: TextStyle(color: Colors.red)),
                    onPressed: _turnOffRgb,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // Card Alarm & Buzzer
  Widget _buildAlarmCard() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
             Row(
              children: [
                Icon(Icons.access_alarm, color: Colors.orange),
                SizedBox(width: 10),
                Text("Alarm & Buzzer", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ],
            ),
            SizedBox(height: 15),
            
            // Setting Alarm
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                "Jadwal: ${alarmTime.format(context)}", 
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)
              ),
              subtitle: Text(isAlarmEnabled ? "Alarm Aktif" : "Alarm Mati"),
              trailing: Switch(
                value: isAlarmEnabled,
                onChanged: (val) => _saveAlarm(alarmTime, val), // Toggle Enable
                activeColor: Colors.orange,
              ),
              onTap: () async {
                // Time Picker
                final TimeOfDay? picked = await showTimePicker(
                  context: context,
                  initialTime: alarmTime,
                );
                if (picked != null) {
                  _saveAlarm(picked, true); // Save & Auto Enable
                }
              },
            ),
            Divider(),
            
            // Manual Control
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    icon: Icon(isBuzzerRinging ? Icons.volume_off : Icons.volume_up),
                    label: Text(isBuzzerRinging ? "STOP ALARM/BUZZER" : "TES BUZZER MANUAL"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isBuzzerRinging ? Colors.red : Colors.green,
                      padding: EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: _toggleBuzzerManual,
                  ),
                ),
              ],
            )
          ],
        ),
      ),
    );
  }

  // Widget Status (Tetap)
  Widget _buildStatusCard(Color statusColor) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(children: [
                    Container(width: 12, height: 12, decoration: BoxDecoration(color: statusColor, shape: BoxShape.circle)),
                    SizedBox(width: 8),
                    Text(deviceStatus, style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: statusColor)),
                ]),
                Row(children: [
                    Icon(Icons.wifi, size: 20, color: Colors.blueGrey),
                    SizedBox(width: 4),
                    Text("$wifiRssi dBm", style: TextStyle(fontWeight: FontWeight.bold)),
                ])
              ],
            ),
            Divider(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.timer, color: Colors.orange),
                SizedBox(width: 8),
                Text("Uptime: ", style: TextStyle(color: Colors.grey[600])),
                Text(_formatUptime(uptimeSeconds), style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, fontFamily: 'Monospace')),
              ],
            ),
            SizedBox(height: 8),
            Text("Free Heap: ${(freeHeap / 1024).toStringAsFixed(1)} KB", style: TextStyle(fontSize: 12, color: Colors.grey)),
          ],
        ),
      ),
    );
  }

  // Widget Sensor (Tetap)
  Widget _buildSensorCard() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: EdgeInsets.all(20),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            Column(children: [
                Icon(Icons.thermostat, color: Colors.red, size: 40),
                SizedBox(height: 8),
                Text("${temperature.toStringAsFixed(1)}°C", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                Text("Temperature", style: TextStyle(color: Colors.grey)),
            ]),
            Container(height: 50, width: 1, color: Colors.grey[300]),
            Column(children: [
                Icon(Icons.water_drop, color: Colors.blue, size: 40),
                SizedBox(height: 8),
                Text("${humidity.toStringAsFixed(1)}%", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                Text("Humidity", style: TextStyle(color: Colors.grey)),
            ]),
          ],
        ),
      ),
    );
  }

  // Widget Control LED (Tetap)
  Widget _buildControlCard() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          children: [
            SwitchListTile(
              title: Text("Lamp 1 (Living Room)"),
              secondary: Icon(Icons.lightbulb, color: led1State ? Colors.amber : Colors.grey),
              value: led1State,
              activeColor: Colors.amber,
              onChanged: deviceStatus == 'Online' ? (val) => _toggleLed(1, val) : null,
            ),
            Divider(),
            SwitchListTile(
              title: Text("Lamp 2 (Garden)"),
              secondary: Icon(Icons.yard, color: led2State ? Colors.amber : Colors.grey),
              value: led2State,
              activeColor: Colors.amber,
              onChanged: deviceStatus == 'Online' ? (val) => _toggleLed(2, val) : null,
            ),
          ],
        ),
      ),
    );
  }

  // Widget Chart (Tetap)
  Widget _buildHistoryChart() {
    return StreamBuilder<QuerySnapshot>(
      stream: _firestoreService.getSensorHistory(selectedDevice),
      builder: (context, snapshot) {
        if (snapshot.hasError) return Text("Error: ${snapshot.error}");
        if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
          return Container(height: 200, alignment: Alignment.center, child: CircularProgressIndicator());
        }
        
        final docs = snapshot.data?.docs ?? [];
        if (docs.isEmpty) return Card(child: Padding(padding: EdgeInsets.all(16), child: Text("Belum ada data history")));

        List<double> tempData = [];
        List<double> humidData = [];
        
        for (var doc in docs) {
          var data = doc.data() as Map<String, dynamic>;
          tempData.add((data['temperature'] ?? 0).toDouble());
          humidData.add((data['humidity'] ?? 0).toDouble());
        }
        
        if (tempData.isEmpty) return SizedBox();
        
        double minTemp = tempData.reduce((curr, next) => curr < next ? curr : next);
        double maxTemp = tempData.reduce((curr, next) => curr > next ? curr : next);
        double minHum = humidData.reduce((curr, next) => curr < next ? curr : next);
        double maxHum = humidData.reduce((curr, next) => curr > next ? curr : next);

        return Column(
          children: [
            HistoryChart(
              title: "Tren Suhu (°C)",
              dataPoints: tempData,
              lineColor: Colors.redAccent,
              minData: minTemp,
              maxData: maxTemp,
            ),
            SizedBox(height: 16),
            HistoryChart(
              title: "Tren Kelembaban (%)",
              dataPoints: humidData,
              lineColor: Colors.blueAccent,
              minData: minHum,
              maxData: maxHum,
            ),
          ],
        );
      },
    );
  }
}