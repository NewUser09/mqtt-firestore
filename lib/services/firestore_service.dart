import 'package:cloud_firestore/cloud_firestore.dart';

class FirestoreService {
  // Nama Collection di Firestore: 'sensor_logs'
  final CollectionReference logs = FirebaseFirestore.instance.collection('sensor_logs');

  // Stream untuk mengambil data Realtime dari Firestore
  // Kita ambil 20 data terakhir, diurutkan dari yang paling baru
  Stream<QuerySnapshot> getSensorHistory(String deviceID) {
    return logs
        .where('device', isEqualTo: deviceID)
        .orderBy('timestamp', descending: true)
        .limit(20) // Ambil 20 titik terakhir saja agar grafik tidak berat
        .snapshots();
  }
}