// lib/screens/attendance_history_screen.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/attendance_record.dart';
import '../services/attendance_service.dart';
// <<< Import baru untuk fitur edit (akan digunakan di fungsi baru)
import '../services/member_service.dart';
import '../models/member.dart';
// >>>

class AttendanceHistoryScreen extends StatefulWidget {
  const AttendanceHistoryScreen({super.key});

  @override
  State<AttendanceHistoryScreen> createState() =>
      _AttendanceHistoryScreenState();
}

class _AttendanceHistoryScreenState extends State<AttendanceHistoryScreen> {
  final AttendanceService _attendanceService = AttendanceService();
  // Tambahkan MemberService untuk mengambil semua anggota yang mungkin
  final MemberService _memberService = MemberService();
  late Future<List<AttendanceRecord>> _historyFuture;

  // Variabel _refreshKey tidak lagi digunakan, kode menjadi lebih bersih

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

  // Fungsi untuk menampilkan dialog konfirmasi hapus (tidak diubah)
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
                final navigator = Navigator.of(context);
                final messenger = ScaffoldMessenger.of(context);

                await _attendanceService.deleteAttendanceRecord(record.date);

                navigator.pop();
                // Memuat ulang data setelah penghapusan
                _loadHistory();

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

  // <<< FUNGSI BARU: Menampilkan dialog edit absensi
  void _showEditAttendanceDialog(AttendanceRecord record) async {
    // 1. Dapatkan daftar semua anggota yang terdaftar
    final allMembers = await _memberService.getMembers();

    // 2. Tentukan anggota yang belum hadir (Absent Members)
    final currentPresentIds = record.presentMemberIds.toSet();
    final absentMembers =
        allMembers
            .where((member) => !currentPresentIds.contains(member.id))
            .toList();

    if (!mounted) return;

    // Peta untuk melacak anggota yang akan ditambahkan kehadirannya
    final Map<String, bool> membersToAdd = {
      for (var member in absentMembers) member.id: false,
    };

    // Tampilkan dialog untuk memilih anggota yang akan ditambahkan
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return StatefulBuilder(
          builder: (context, setStateInDialog) {
            return AlertDialog(
              title: const Text("Edit Kehadiran (Tambahkan Anggota)"),
              content: SizedBox(
                width: double.maxFinite,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Tanggal: ${DateFormat('dd MMMM yyyy', 'id_ID').format(record.date)}",
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 10),
                    const Text(
                      "Pilih anggota yang lupa diabsen (saat ini Tidak Hadir):",
                    ),
                    const SizedBox(height: 10),
                    if (absentMembers.isEmpty)
                      const Text(
                        "Semua anggota sudah tercatat hadir.",
                        style: TextStyle(color: Colors.green),
                      )
                    else
                      Flexible(
                        child: ListView.builder(
                          shrinkWrap: true,
                          itemCount: absentMembers.length,
                          itemBuilder: (context, index) {
                            final member = absentMembers[index];
                            return CheckboxListTile(
                              title: Text(member.name),
                              // Gunakan id anggota sebagai subtitle untuk identifikasi
                              subtitle: Text('ID: ${member.id}'),
                              value: membersToAdd[member.id] ?? false,
                              onChanged: (bool? value) {
                                setStateInDialog(() {
                                  membersToAdd[member.id] = value ?? false;
                                });
                              },
                            );
                          },
                        ),
                      ),
                  ],
                ),
              ),
              actions: <Widget>[
                TextButton(
                  child: const Text("Batal"),
                  onPressed: () => Navigator.of(context).pop(),
                ),
                ElevatedButton(
                  child: const Text("Simpan"),
                  onPressed: () async {
                    final navigator = Navigator.of(context);
                    final messenger = ScaffoldMessenger.of(context);

                    // Kumpulkan ID anggota yang akan ditambahkan
                    final List<String> newPresentIds =
                        membersToAdd.entries
                            .where((entry) => entry.value)
                            .map((entry) => entry.key)
                            .toList();

                    if (newPresentIds.isEmpty) {
                      navigator.pop();
                      messenger.showSnackBar(
                        const SnackBar(
                          content: Text('Tidak ada anggota yang ditambahkan.'),
                          backgroundColor: Colors.blueGrey,
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                      return;
                    }

                    // Gabungkan ID lama dan ID baru
                    final updatedPresentIds = [
                      ...currentPresentIds,
                      ...newPresentIds,
                    ];

                    // Buat objek record yang diperbarui (pertahankan data GPS)
                    final updatedRecord = AttendanceRecord(
                      date: record.date,
                      presentMemberIds: updatedPresentIds,
                      // Pertahankan data lokasi yang ada
                      latitude: record.latitude,
                      longitude: record.longitude,
                      // field presentMembersDetails tidak perlu disertakan, akan direfresh oleh getAttendanceHistory
                    );

                    // Panggil fungsi update baru
                    await _attendanceService.updateAttendanceRecord(
                      updatedRecord,
                    );

                    // Cek mounted sebelum berinteraksi dengan context
                    if (!mounted) return;

                    navigator.pop();
                    _loadHistory(); // Muat ulang data riwayat
                    messenger.showSnackBar(
                      SnackBar(
                        content: Text(
                          '${newPresentIds.length} anggota berhasil ditambahkan ke riwayat tanggal ${DateFormat('dd MMMM yyyy', 'id_ID').format(record.date)}.',
                        ),
                        backgroundColor: Colors.green,
                        behavior: SnackBarBehavior.floating,
                      ),
                    );
                  },
                ),
              ],
            );
          },
        );
      },
    );
  }
  // FUNGSI BARU SELESAI >>>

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

              final hasLocation =
                  record.latitude != null && record.longitude != null;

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
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text("$presentCount Anggota Hadir"),
                      if (hasLocation)
                        Padding(
                          padding: const EdgeInsets.only(top: 4.0),
                          child: Row(
                            children: [
                              Icon(
                                Icons.location_on,
                                size: 14,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                "Lokasi tercatat. Klik untuk detail.",
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
                  ),
                  // <<< MODIFIKASI: Mengubah trailing menjadi Row
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Tombol Edit/Tambah Anggota
                      IconButton(
                        icon: Icon(
                          Icons.edit_note_rounded,
                          color: Colors.blue[700],
                        ),
                        tooltip: "Tambah Anggota Lupa Absen",
                        onPressed: () {
                          _showEditAttendanceDialog(record);
                        },
                      ),
                      // Tombol Hapus
                      IconButton(
                        icon: Icon(
                          Icons.delete_outline,
                          color: Colors.red[700],
                        ),
                        tooltip: "Hapus Riwayat Ini",
                        onPressed: () {
                          _showDeleteConfirmationDialog(record);
                        },
                      ),
                    ],
                  ),
                  // MODIFIKASI SELESAI >>>
                  children: [
                    // --- WIDGET BARU: Menampilkan Alamat Absensi ---
                    if (hasLocation)
                      FutureBuilder<String>(
                        // Menggunakan kunci statis yang bergantung pada tanggal
                        key: ValueKey(
                          'location-${record.date.toIso8601String()}',
                        ),
                        future: _attendanceService.getAddressFromCoordinates(
                          record.latitude,
                          record.longitude,
                        ),
                        builder: (context, addressSnapshot) {
                          if (addressSnapshot.connectionState ==
                              ConnectionState.waiting) {
                            return const ListTile(
                              contentPadding: EdgeInsets.only(
                                left: 32,
                                right: 16,
                              ),
                              title: Text("Lokasi Absensi:"),
                              subtitle: LinearProgressIndicator(),
                            );
                          }

                          final address =
                              addressSnapshot.data ??
                              "Tidak ada alamat yang dapat dimuat.";

                          // Cek jika terjadi error (pesan gagal dari service, yang sekarang berisi koordinat mentah)
                          bool isError =
                              address.contains("Gagal") ||
                              address.contains("teridentifikasi");

                          return ListTile(
                            contentPadding: const EdgeInsets.only(
                              left: 32,
                              right: 16,
                            ),
                            title: const Text(
                              "Lokasi Absensi:",
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                            subtitle: Text(
                              address,
                              style: TextStyle(
                                // Warnai merah jika error/menampilkan koordinat mentah
                                color:
                                    isError
                                        ? Colors.red[700]
                                        : Colors.grey[700],
                                fontSize: 14,
                              ),
                            ),
                            trailing: null,
                          );
                        },
                      ),
                    // ---------------------------------------------

                    // Daftar anggota yang hadir
                    ...(record.presentMembersDetails?.map((member) {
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
                        ]),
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
