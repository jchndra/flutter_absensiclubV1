// lib/screens/attendance_screen.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models/member.dart';
import '../services/member_service.dart';
import '../services/attendance_service.dart';

class AttendanceScreen extends StatefulWidget {
  const AttendanceScreen({super.key});

  @override
  AttendanceScreenState createState() => AttendanceScreenState();
}

class AttendanceScreenState extends State<AttendanceScreen> {
  final MemberService _memberService = MemberService();
  final AttendanceService _attendanceService = AttendanceService();
  late Future<List<Member>> _membersFuture;

  List<Member> _membersForAttendance = [];
  final Map<String, bool> _attendanceStatus = {};
  DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _loadMembers();
  }

  void _loadMembers() {
    setState(() {
      _membersFuture = _memberService.getMembers();
    });
  }

  void _initializeAttendanceStatus(List<Member> members) {
    _attendanceStatus.clear();
    for (var member in members) {
      _attendanceStatus[member.id] = false;
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2030),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
        _initializeAttendanceStatus(_membersForAttendance);
      });
    }
  }

  // --- PERUBAHAN DI SINI: Menampilkan dialog konfirmasi ---
  void _submitAttendance() {
    // Hitung jumlah yang hadir dan tidak hadir
    final presentCount =
        _attendanceStatus.values.where((status) => status).length;
    final absentCount = _attendanceStatus.length - presentCount;

    // Tampilkan dialog
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text("Konfirmasi Absensi"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Tanggal: ${DateFormat('dd MMMM yyyy', 'id_ID').format(_selectedDate)}",
              ),
              const SizedBox(height: 16),
              Text(
                "Total Hadir: $presentCount",
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              Text("Total Tidak Hadir: $absentCount"),
              const SizedBox(height: 16),
              const Text("Yakin ingin menyimpan data absensi ini?"),
            ],
          ),
          actions: <Widget>[
            TextButton(
              child: const Text("Batal"),
              onPressed: () => Navigator.of(context).pop(),
            ),
            ElevatedButton(
              child: const Text("Simpan"),
              onPressed: () async {
                // Amankan context sebelum proses async
                final navigator = Navigator.of(context);
                final messenger = ScaffoldMessenger.of(context);

                // Kumpulkan ID semua anggota yang hadir
                final List<String> presentMemberIds = [];
                _attendanceStatus.forEach((memberId, isPresent) {
                  if (isPresent) {
                    presentMemberIds.add(memberId);
                  }
                });

                // Panggil service untuk menyimpan catatan absensi
                await _attendanceService.saveAttendance(
                  _selectedDate,
                  presentMemberIds,
                );

                // Tutup dialog dulu
                navigator.pop();
                // Lalu tutup halaman absensi
                navigator.pop();

                messenger.showSnackBar(
                  SnackBar(
                    content: Text(
                      'Absensi untuk ${DateFormat('dd MMMM yyyy', 'id_ID').format(_selectedDate)} berhasil disimpan.',
                    ),
                    backgroundColor: Colors.green,
                    behavior: SnackBarBehavior.floating,
                    margin: const EdgeInsets.symmetric(
                      vertical: 16,
                      horizontal: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10.0),
                    ),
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
      appBar: AppBar(
        title: const Text('Pengambilan Absensi'),
        centerTitle: true,
      ),
      body: FutureBuilder<List<Member>>(
        future: _membersFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text("Terjadi error: ${snapshot.error}"));
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const Center(child: Text("Belum ada anggota."));
          }

          _membersForAttendance = snapshot.data!;
          if (_attendanceStatus.isEmpty) {
            _initializeAttendanceStatus(_membersForAttendance);
          }

          return Column(
            children: [
              Container(
                padding: const EdgeInsets.all(16.0),
                color: Theme.of(context).primaryColor.withAlpha(25),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      DateFormat(
                        'EEEE, dd MMMM yyyy',
                        'id_ID',
                      ).format(_selectedDate),
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.calendar_today, size: 18),
                      label: const Text('Ubah'),
                      onPressed: () => _selectDate(context),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView.builder(
                  itemCount: _membersForAttendance.length,
                  itemBuilder: (context, index) {
                    final member = _membersForAttendance[index];
                    return Card(
                      child: CheckboxListTile(
                        secondary: CircleAvatar(
                          backgroundImage:
                              member.photoUrl != null &&
                                      member.photoUrl!.isNotEmpty
                                  ? NetworkImage(member.photoUrl!)
                                  : null,
                          child:
                              member.photoUrl == null ||
                                      member.photoUrl!.isEmpty
                                  ? Text(
                                    member.name.isNotEmpty
                                        ? member.name[0].toUpperCase()
                                        : '?',
                                  )
                                  : null,
                        ),
                        title: Text(member.name),
                        subtitle: Text('ID: ${member.id}'),
                        value: _attendanceStatus[member.id] ?? false,
                        onChanged: (bool? value) {
                          setState(() {
                            _attendanceStatus[member.id] = value ?? false;
                          });
                        },
                        activeColor: Theme.of(context).primaryColor,
                      ),
                    );
                  },
                ),
              ),
              Container(
                padding: const EdgeInsets.all(16.0),
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.save_alt_rounded),
                  label: const Text('Simpan Absensi'),
                  onPressed: _submitAttendance,
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size(double.infinity, 50),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
