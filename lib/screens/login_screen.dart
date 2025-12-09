import 'package:flutter/material.dart';
import '../services/mqtt_service.dart';
import 'dashboard_screen.dart';

class LoginScreen extends StatefulWidget {
  @override
  _LoginScreenState createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // Controller untuk input text
  final TextEditingController _hostController = TextEditingController(text: '10.205.137.72');
  final TextEditingController _userController = TextEditingController(text: 'mqtt');
  final TextEditingController _passController = TextEditingController(text: 'admin');

  bool _isLoading = false;

  void _handleConnect() async {
    setState(() => _isLoading = true);

    // Panggil Service Singleton kita
    final mqtt = MqttService();
    bool success = await mqtt.connect(
      _hostController.text,
      _userController.text,
      _passController.text,
    );

    setState(() => _isLoading = false);

    if (success) {
      // Jika sukses, pindah ke Dashboard dan hapus Login dari history back
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => DashboardScreen()),
      );
    } else {
      // Tampilkan error
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Koneksi Gagal! Cek IP dan Jaringan.'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.blueGrey[50],
      body: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(24.0),
          child: Card(
            elevation: 8,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: EdgeInsets.all(32.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.cloud_sync, size: 80, color: Colors.blue[800]),
                  SizedBox(height: 16),
                  Text(
                    "IoT MQTT Connect",
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.blue[900]),
                  ),
                  SizedBox(height: 32),
                  
                  // Input Host
                  TextField(
                    controller: _hostController,
                    decoration: InputDecoration(
                      labelText: 'Broker Host/IP Address',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.wifi),
                    ),
                  ),
                  SizedBox(height: 16),

                  // Input Username
                  TextField(
                    controller: _userController,
                    decoration: InputDecoration(
                      labelText: 'Username (Optional)',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.person),
                    ),
                  ),
                  SizedBox(height: 16),

                  // Input Password
                  TextField(
                    controller: _passController,
                    obscureText: true,
                    decoration: InputDecoration(
                      labelText: 'Password (Optional)',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.lock),
                    ),
                  ),
                  SizedBox(height: 24),

                  // Tombol Connect
                  SizedBox(
                    width: double.infinity,
                    height: 50,
                    child: ElevatedButton(
                      onPressed: _isLoading ? null : _handleConnect,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue[800],
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                      child: _isLoading
                          ? CircularProgressIndicator(color: Colors.white)
                          : Text('CONNECT', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white,)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}