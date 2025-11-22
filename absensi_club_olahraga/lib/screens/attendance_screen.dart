// lib/screens/attendance_screen.dart
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:geolocator/geolocator.dart';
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

  // Variabel untuk status lokasi
  Position? _currentPosition;
  bool _isGettingLocation = false;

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

  // --- FUNGSI DIPERBAIKI: Menambahkan pemeriksaan 'mounted' ---
  Future<Position?> _determinePosition() async {
    bool serviceEnabled;
    LocationPermission permission;

    setState(() {
      _isGettingLocation = true;
    });

    // Cek apakah layanan lokasi aktif
    serviceEnabled = await Geolocator.isLocationServiceEnabled();

    // Perbaikan: Cek mounted
    if (!mounted) return null;

    if (!serviceEnabled) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Layanan GPS dinonaktifkan. Mohon aktifkan GPS Anda.'),
        ),
      );

      // Perbaikan: Cek mounted
      if (!mounted) return null;
      setState(() {
        _isGettingLocation = false;
      });
      return null;
    }

    // Cek status izin lokasi
    permission = await Geolocator.checkPermission();

    // Perbaikan: Cek mounted
    if (!mounted) return null;

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();

      // Perbaikan: Cek mounted
      if (!mounted) return null;

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Izin lokasi ditolak. Tidak dapat mencatat lokasi absensi.',
            ),
          ),
        );

        // Perbaikan: Cek mounted
        if (!mounted) return null;
        setState(() {
          _isGettingLocation = false;
        });
        return null;
      }
    }

    // Kasus deniedForever
    if (permission == LocationPermission.deniedForever) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Izin lokasi ditolak permanen, tidak dapat melanjutkan.',
          ),
        ),
      );

      // Perbaikan: Cek mounted
      if (!mounted) return null;
      setState(() {
        _isGettingLocation = false;
      });
      return null;
    }

    // Ambil posisi saat ini
    try {
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.medium,
        timeLimit: const Duration(seconds: 10),
      );

      // Perbaikan: Cek mounted
      if (!mounted) return null;
      setState(() {
        _isGettingLocation = false;
        _currentPosition = position;
      });
      return position;
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal mendapatkan lokasi: $e')));

      // Perbaikan: Cek mounted
      if (!mounted) return null;
      setState(() {
        _isGettingLocation = false;
      });
      return null;
    }
  }

  // --- LOGIKA _submitAttendance DIUBAH UNTUK GPS DAN MENGHINDARI ASYNC GAP ---
  void _submitAttendance() {
    final presentCount =
        _attendanceStatus.values.where((status) => status).length;
    final absentCount = _attendanceStatus.length - presentCount;

    // Tampilkan dialog konfirmasi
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
              // Opsional: Tampilkan status GPS
              if (_currentPosition != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: Text(
                    "Lokasi: GPS (Lat: ${_currentPosition!.latitude.toStringAsFixed(3)})",
                    style: TextStyle(fontSize: 12, color: Colors.green[700]),
                  ),
                ),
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
                final navigator = Navigator.of(context);
                final messenger = ScaffoldMessenger.of(context);

                // 1. Dapatkan Lokasi sebelum menyimpan
                final position = await _determinePosition();

                // Perbaikan: Cek mounted
                if (!mounted) return;

                if (position == null) {
                  // Jika gagal dapatkan lokasi, keluar dari proses simpan
                  navigator.pop(); // Tutup dialog konfirmasi
                  return;
                }

                // 2. Kumpulkan ID semua anggota yang hadir
                final List<String> presentMemberIds = [];
                _attendanceStatus.forEach((memberId, isPresent) {
                  if (isPresent) {
                    presentMemberIds.add(memberId);
                  }
                });

                // 3. Panggil service untuk menyimpan catatan absensi dengan GPS
                await _attendanceService.saveAttendance(
                  _selectedDate,
                  presentMemberIds,
                  latitude: position.latitude,
                  longitude: position.longitude,
                );

                // Perbaikan: Cek mounted
                if (!mounted) return;

                // 4. Navigasi dan notifikasi
                navigator.pop();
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
                child: Column(
                  children: [
                    Row(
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
                    // Tampilkan status lokasi di bawah tanggal
                    if (_isGettingLocation)
                      const Padding(
                        padding: EdgeInsets.only(top: 8.0),
                        child: Row(
                          children: [
                            SizedBox(
                              width: 15,
                              height: 15,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                            SizedBox(width: 8),
                            Text(
                              "Memuat Lokasi (GPS)...",
                              style: TextStyle(fontStyle: FontStyle.italic),
                            ),
                          ],
                        ),
                      )
                    else if (_currentPosition != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 8.0),
                        child: Text(
                          "Lokasi Absensi Siap: Lat ${_currentPosition!.latitude.toStringAsFixed(3)}",
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.green[700],
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      )
                    else
                      Padding(
                        padding: const EdgeInsets.only(top: 8.0),
                        child: TextButton.icon(
                          icon: const Icon(
                            Icons.location_on_outlined,
                            size: 18,
                          ),
                          label: const Text('Cek Ulang Lokasi'),
                          onPressed: () async {
                            await _determinePosition();
                            // Tidak perlu 'if (!mounted) return;' di sini
                          },
                          style: TextButton.styleFrom(padding: EdgeInsets.zero),
                        ),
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
                  onPressed:
                      _isGettingLocation
                          ? null
                          : _submitAttendance, // Disable saat sedang ambil lokasi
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
