// lib/screens/report_screen.dart
import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../services/report_service.dart';
import '../services/attendance_service.dart';

class ReportScreen extends StatefulWidget {
  const ReportScreen({super.key});

  @override
  State<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends State<ReportScreen> {
  final ReportService _reportService = ReportService();
  late Future<Map<String, double>> _reportFuture;

  final AttendanceService _attendanceService = AttendanceService();

  @override
  void initState() {
    super.initState();
    _loadReport();
  }

  void _loadReport() {
    setState(() {
      _reportFuture = _reportService.getMemberAttendancePercentage();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Laporan Kehadiran'), centerTitle: true),
      body: FutureBuilder<Map<String, double>>(
        future: _reportFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text("Terjadi error: ${snapshot.error}"));
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(
              child: Text("Belum ada data absensi untuk dianalisis."),
            );
          }

          final Map<String, double> data = snapshot.data!;
          final List<BarChartGroupData> barGroups = [];

          final sortedEntries =
              data.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

          final List<String> titles = [];

          for (int i = 0; i < sortedEntries.length; i++) {
            final entry = sortedEntries[i];
            titles.add(entry.key.split(' ').first);

            barGroups.add(
              BarChartGroupData(
                x: i,
                barRods: [
                  BarChartRodData(
                    toY: entry.value,
                    color: entry.value >= 80 ? Colors.teal : Colors.deepOrange,
                    width: 15,
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(6),
                      topRight: Radius.circular(6),
                    ),
                  ),
                ],
              ),
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Persentase Kehadiran Anggota",
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),

                FutureBuilder<List>(
                  future: _attendanceService.getAttendanceHistory(),
                  builder: (context, attendanceSnapshot) {
                    final totalSessions = attendanceSnapshot.data?.length ?? 0;
                    return Text(
                      "Total Sesi Latihan: $totalSessions",
                      style: TextStyle(fontSize: 14, color: Colors.grey[600]),
                    );
                  },
                ),

                const SizedBox(height: 20),

                SizedBox(
                  width: titles.length * 60.0,
                  height: 300,
                  child: BarChart(
                    BarChartData(
                      alignment: BarChartAlignment.spaceAround,
                      maxY: 100,
                      barTouchData: BarTouchData(
                        touchTooltipData: BarTouchTooltipData(
                          // ⭐ FIX: Versi terbaru pakai getTooltipColor
                          getTooltipColor: (group) => Colors.blueGrey,
                          getTooltipItem: (group, groupIndex, rod, rodIndex) {
                            return BarTooltipItem(
                              '${titles[group.x.toInt()]} \n',
                              const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                              children: [
                                TextSpan(
                                  text: '${rod.toY.toStringAsFixed(1)}%',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            );
                          },
                        ),
                      ),

                      titlesData: FlTitlesData(
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (value, meta) {
                              return SideTitleWidget(
                                axisSide: meta.axisSide,
                                space: 4,
                                child: Text(
                                  titles[value.toInt()],
                                  style: const TextStyle(fontSize: 10),
                                ),
                              );
                            },
                          ),
                        ),
                        leftTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 35,
                            getTitlesWidget: (value, meta) {
                              if (value == 0 || value == 50 || value == 100) {
                                return Text(
                                  '${value.toInt()}%',
                                  style: const TextStyle(fontSize: 10),
                                );
                              }
                              return const SizedBox.shrink();
                            },
                          ),
                        ),
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                      ),

                      borderData: FlBorderData(
                        show: true,
                        border: Border.all(
                          color: const Color(0xff37434d),
                          width: 1,
                        ),
                      ),

                      barGroups: barGroups,
                      gridData: const FlGridData(show: false),
                    ),
                  ),
                ),

                const SizedBox(height: 30),

                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(width: 10, height: 10, color: Colors.teal),
                    const SizedBox(width: 5),
                    const Text('Kehadiran Baik (>=80%)'),
                    const SizedBox(width: 15),
                    Container(width: 10, height: 10, color: Colors.deepOrange),
                    const SizedBox(width: 5),
                    const Text('Perlu Perhatian (<80%)'),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
