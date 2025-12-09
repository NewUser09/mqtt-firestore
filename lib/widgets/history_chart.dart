import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

class HistoryChart extends StatelessWidget {
  final List<double> dataPoints; // Data suhu atau humid
  final Color lineColor;
  final String title;
  final double minData; // Nilai terendah di data (untuk skala)
  final double maxData; // Nilai tertinggi di data (untuk skala)

  const HistoryChart({
    Key? key,
    required this.dataPoints,
    required this.lineColor,
    required this.title,
    required this.minData,
    required this.maxData,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Agar grafik tidak nempel di atap/lantai, kita kasih buffer sedikit
    double minY = (minData - 5).floorToDouble();
    double maxY = (maxData + 5).ceilToDouble();
    if (minY < 0) minY = 0; // Jangan minus kalau bukan suhu es

    // Buat titik koordinat untuk fl_chart
    // Kita balik datanya (reversed) agar grafik jalan dari kiri ke kanan (lama ke baru)
    List<FlSpot> spots = [];
    final reversedData = dataPoints.reversed.toList();
    for (int i = 0; i < reversedData.length; i++) {
      spots.add(FlSpot(i.toDouble(), reversedData[i]));
    }

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            SizedBox(height: 20),
            AspectRatio(
              aspectRatio: 1.70, // Lebar : Tinggi
              child: LineChart(
                LineChartData(
                  gridData: FlGridData(
                    show: true,
                    drawVerticalLine: false, // Hilangkan garis vertikal biar bersih
                    getDrawingHorizontalLine: (value) {
                      return FlLine(color: Colors.grey[300], strokeWidth: 1);
                    },
                  ),
                  titlesData: FlTitlesData(
                    show: true,
                    rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
                    bottomTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: false, // HIDE LABEL X (Sesuai request)
                      ),
                    ),
                    leftTitles: AxisTitles(
                      sideTitles: SideTitles(
                        showTitles: true,
                        reservedSize: 40,
                        getTitlesWidget: (value, meta) {
                          return Text(
                            value.toInt().toString(),
                            style: TextStyle(color: Colors.grey, fontSize: 12),
                          );
                        },
                      ),
                    ),
                  ),
                  borderData: FlBorderData(show: false),
                  minX: 0,
                  maxX: (dataPoints.length - 1).toDouble(),
                  minY: minY, // Skala Dinamis Bawah
                  maxY: maxY, // Skala Dinamis Atas
                  lineBarsData: [
                    LineChartBarData(
                      spots: spots,
                      isCurved: true, // Garis lengkung halus
                      color: lineColor,
                      barWidth: 3,
                      isStrokeCapRound: true,
                      dotData: FlDotData(show: false), // Hilangkan titik biar smooth
                      belowBarData: BarAreaData(
                        show: true,
                        color: lineColor.withOpacity(0.2), // Gradasi di bawah garis
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}