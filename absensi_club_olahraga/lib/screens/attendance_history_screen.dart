// lib/screens/attendance_history_screen.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/attendance_record.dart';
import '../services/attendance_service.dart';

class AttendanceHistoryScreen extends StatefulWidget {
  const AttendanceHistoryScreen({super.key});

  @override
  State<AttendanceHistoryScreen> createState() =>
      _AttendanceHistoryScreenState();
}

class _AttendanceHistoryScreenState extends State<AttendanceHistoryScreen> {
  final AttendanceService _attendanceService = AttendanceService();
  late Future<List<AttendanceRecord>> _historyFuture;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  // Fungsi untuk memuat ulang data riwayat
  void _loadHistory() {
    setState(() {
      _historyFuture = _attendanceService.getAttendanceHistory();
    });
  }

  // Fungsi untuk menampilkan dialog konfirmasi hapus
  void _showDeleteConfirmationDialog(AttendanceRecord record) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text("Hapus Riwayat"),
          content: Text(
            "Yakin ingin menghapus riwayat untuk tanggal ${DateFormat('dd MMMM yyyy', 'id_ID').format(record.date)}?",
          ),
          actions: <Widget>[
            TextButton(
              child: const Text("Batal"),
              onPressed: () => Navigator.of(context).pop(),
            ),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: const Text("Hapus"),
              onPressed: () async {
                // Amankan context sebelum proses async
                final navigator = Navigator.of(context);
                final messenger = ScaffoldMessenger.of(context);

                // Panggil service untuk hapus data
                await _attendanceService.deleteAttendanceRecord(record.date);

                // Tutup dialog
                navigator.pop();

                // Muat ulang halaman untuk refresh data
                _loadHistory();

                // Tampilkan notifikasi
                messenger.showSnackBar(
                  const SnackBar(
                    content: Text('Riwayat berhasil dihapus.'),
                    backgroundColor: Colors.red,
                  ),
                );
              },
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Riwayat Absensi"), centerTitle: true),
      body: FutureBuilder<List<AttendanceRecord>>(
        future: _historyFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text("Terjadi error: ${snapshot.error}"));
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.history_toggle_off, size: 60, color: Colors.grey),
                  SizedBox(height: 16),
                  Text(
                    "Belum ada riwayat absensi.",
                    style: TextStyle(fontSize: 16, color: Colors.grey),
                  ),
                ],
              ),
            );
          }

          final history = snapshot.data!;

          return ListView.builder(
            padding: const EdgeInsets.only(top: 8, bottom: 8),
            itemCount: history.length,
            itemBuilder: (context, index) {
              final record = history[index];
              final dateString = DateFormat(
                'EEEE, dd MMMM yyyy',
                'id_ID',
              ).format(record.date);
              final presentCount = record.presentMemberIds.length;

              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: ExpansionTile(
                  leading: CircleAvatar(
                    child: Text(
                      '${record.date.day}',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                  title: Text(
                    dateString,
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Text("$presentCount Anggota Hadir"),
                  // Ini adalah widget panah yang bisa diklik untuk melihat detail
                  trailing: IconButton(
                    icon: Icon(Icons.delete_outline, color: Colors.red[700]),
                    tooltip: "Hapus Riwayat Ini",
                    onPressed: () {
                      // Panggil dialog konfirmasi saat tombol ditekan
                      _showDeleteConfirmationDialog(record);
                    },
                  ),
                  children:
                      record.presentMembersDetails?.map((member) {
                        return ListTile(
                          contentPadding: const EdgeInsets.only(
                            left: 32,
                            right: 16,
                          ),
                          title: Text(member.name),
                          subtitle: Text("ID: ${member.id}"),
                        );
                      }).toList() ??
                      [
                        const ListTile(
                          title: Text("Tidak ada detail anggota."),
                        ),
                      ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}
