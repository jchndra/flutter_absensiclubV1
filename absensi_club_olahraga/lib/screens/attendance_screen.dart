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

  // Mengubah nama variabel agar lebih jelas, ini mengecek untuk _selectedDate
  late Future<bool> _isAttendanceTakenForSelectedDateFuture;

  List<Member> _membersForAttendance = [];
  final Map<String, bool> _attendanceStatus = {};
  DateTime _selectedDate = DateTime.now();

  // Variabel untuk status lokasi
  Position? _currentPosition;
  bool _isGettingLocation = false;
  // Variabel untuk status apakah absensi sudah diambil di tanggal yang sedang dipilih
  bool _isAttendanceAlreadyTaken = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  void _loadData() {
    setState(() {
      _membersFuture = _memberService.getMembers();
      // Panggil fungsi cek dengan nama baru
      _isAttendanceTakenForSelectedDateFuture =
          _checkIfAttendanceIsTakenForSelectedDate();
    });
  }

  // <<< MODIFIKASI FUNGSI CEK >>>
  // Fungsi ini mengecek apakah sudah ada absensi untuk tanggal yang sedang dipilih (_selectedDate)
  Future<bool> _checkIfAttendanceIsTakenForSelectedDate() async {
    final history = await _attendanceService.getAttendanceHistory();

    // Bandingkan berdasarkan tanggal yang dipilih
    final isTaken = history.any((record) {
      return record.date.year == _selectedDate.year &&
          record.date.month == _selectedDate.month &&
          record.date.day == _selectedDate.day;
    });

    // Set state lokal untuk digunakan di widget builder
    if (mounted) {
      setState(() {
        _isAttendanceAlreadyTaken = isTaken;
      });
    }

    return isTaken;
  }
  // >>>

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
        // Panggil ulang cek absensi dan refresh FutureBuilder dengan nama baru
        _isAttendanceTakenForSelectedDateFuture =
            _checkIfAttendanceIsTakenForSelectedDate();
      });
    }
  }

  // FUNGSI _determinePosition (tetap)
  Future<Position?> _determinePosition() async {
    bool serviceEnabled;
    LocationPermission permission;

    setState(() {
      _isGettingLocation = true;
    });

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!mounted) return null;

    if (!serviceEnabled) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Layanan GPS dinonaktifkan. Mohon aktifkan GPS Anda.'),
        ),
      );

      if (!mounted) return null;
      setState(() {
        _isGettingLocation = false;
      });
      return null;
    }

    permission = await Geolocator.checkPermission();
    if (!mounted) return null;

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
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
        if (!mounted) return null;
        setState(() {
          _isGettingLocation = false;
        });
        return null;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Izin lokasi ditolak permanen, tidak dapat melanjutkan.',
          ),
        ),
      );
      if (!mounted) return null;
      setState(() {
        _isGettingLocation = false;
      });
      return null;
    }

    try {
      final position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.medium,
        timeLimit: const Duration(seconds: 10),
      );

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

      if (!mounted) return null;
      setState(() {
        _isGettingLocation = false;
      });
      return null;
    }
  }

  // FUNGSI _submitAttendance (tetap)
  void _submitAttendance() {
    final presentCount =
        _attendanceStatus.values.where((status) => status).length;
    final absentCount = _attendanceStatus.length - presentCount;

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

                final position = await _determinePosition();
                if (!mounted) return;

                if (position == null) {
                  navigator.pop();
                  return;
                }

                final List<String> presentMemberIds = [];
                _attendanceStatus.forEach((memberId, isPresent) {
                  if (isPresent) {
                    presentMemberIds.add(memberId);
                  }
                });

                await _attendanceService.saveAttendance(
                  _selectedDate,
                  presentMemberIds,
                  latitude: position.latitude,
                  longitude: position.longitude,
                );

                if (!mounted) return;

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
      // <<< MODIFIKASI: Menggunakan FutureBuilder untuk _isAttendanceTakenForSelectedDateFuture
      body: FutureBuilder<bool>(
        future: _isAttendanceTakenForSelectedDateFuture,
        builder: (context, isTakenSnapshot) {
          if (isTakenSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          // Setelah status pengambilan absensi diketahui, kita cek data anggota
          return FutureBuilder<List<Member>>(
            future: _membersFuture,
            builder: (context, memberSnapshot) {
              if (memberSnapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (memberSnapshot.hasError) {
                return Center(
                  child: Text("Terjadi error: ${memberSnapshot.error}"),
                );
              }
              if (!memberSnapshot.hasData || memberSnapshot.data!.isEmpty) {
                return const Center(child: Text("Belum ada anggota."));
              }

              _membersForAttendance = memberSnapshot.data!;
              if (_attendanceStatus.isEmpty) {
                _initializeAttendanceStatus(_membersForAttendance);
              }

              // Absensi sudah diambil di tanggal yang dipilih?
              final isAlreadyTaken =
                  isTakenSnapshot.data ?? _isAttendanceAlreadyTaken;

              // --- UI PENCEGAHAN ABSENSI BERULANG UNTUK TANGGAL YANG SUDAH DI-ABSEN ---
              // Kita blokir jika absensi sudah diambil untuk tanggal yang dipilih (terlepas dari apakah hari ini atau masa lalu)
              if (isAlreadyTaken) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24.0),
                    // Hapus const dari Column karena ada TextStyle yang menggunakan Colors.grey[700]
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.do_not_disturb_on_rounded,
                          size: 80,
                          color: Colors.red[400],
                        ),
                        const SizedBox(height: 20),
                        Text(
                          "Absensi untuk tanggal ${DateFormat('dd MMMM yyyy', 'id_ID').format(_selectedDate)} sudah dicatat.",
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.red,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          "Anda tidak dapat mengambil absensi dua kali di tanggal yang sama. Jika ada perubahan atau anggota yang lupa dicatat, silakan edit melalui fitur Riwayat Absensi.",
                          textAlign: TextAlign.center,
                          // FIX: TextStyle tidak lagi const.
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[700],
                          ),
                        ),
                        const SizedBox(height: 30),
                        ElevatedButton.icon(
                          icon: const Icon(Icons.history_rounded),
                          label: const Text('Buka Riwayat Absensi'),
                          onPressed: () {
                            // Navigasi ke halaman Riwayat Absensi
                            Navigator.pushNamed(context, '/history');
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Theme.of(context).primaryColor,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }
              // --- AKHIR UI PENCEGAHAN ---

              return Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(16.0),
                    // Jika kode mencapai sini, artinya absensi BELUM diambil untuk tanggal ini.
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
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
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
                              },
                              style: TextButton.styleFrom(
                                padding: EdgeInsets.zero,
                              ),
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
                      // Tombol dinonaktifkan hanya jika sedang ambil lokasi
                      onPressed: _isGettingLocation ? null : _submitAttendance,
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 50),
                      ),
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }
}
