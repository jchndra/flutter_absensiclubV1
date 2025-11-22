// lib/services/attendance_service.dart
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:geocoding/geocoding.dart'; // <<< IMPORT BARU: untuk Reverse Geocoding
import '../models/attendance_record.dart';
import 'member_service.dart';

class AttendanceService {
  static const _historyKey = 'attendance_history';
  final MemberService _memberService = MemberService();

  // --- FUNGSI BARU: Mendapatkan Alamat dari Koordinat ---
  Future<String> getAddressFromCoordinates(double? lat, double? lon) async {
    // Gunakan 6 desimal untuk presisi GPS yang lebih tinggi
    const int precision = 6;

    if (lat == null || lon == null) {
      return "Lokasi tidak tercatat";
    }

    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(lat, lon);

      if (placemarks.isNotEmpty) {
        final Placemark first = placemarks.first;

        // Coba gabungkan alamat
        String address = [
          first.street,
          first.subLocality,
          first.locality,
          first.postalCode,
        ].where((e) => e != null && e.isNotEmpty).join(', ');

        // KEMBALIKAN ALAMAT JALAN JIKA BERHASIL DITEMUKAN
        if (address.isNotEmpty) {
          return address;
        }
      }

      // Jika Geocoding berhasil tapi alamat jalan kosong/tidak jelas, tampilkan koordinat mentah.
      return "Alamat tidak teridentifikasi. Koordinat: Lat ${lat.toStringAsFixed(precision)}, Long ${lon.toStringAsFixed(precision)}";
    } catch (e) {
      // SOLUSI STABIL: Jika koneksi atau API gagal total, tampilkan koordinat mentah.
      return "(Koordinat: Lat ${lat.toStringAsFixed(precision)}, Long ${lon.toStringAsFixed(precision)})";
    }
  }

  /// Menyimpan data absensi beserta lokasi GPS
  Future<void> saveAttendance(
    DateTime date,
    List<String> presentMemberIds, {
    double? latitude,
    double? longitude,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final historyJson = prefs.getStringList(_historyKey) ?? [];

    // Logika untuk menghapus data absensi lama di tanggal yang sama (tetap)
    historyJson.removeWhere((recordString) {
      try {
        final recordMap = jsonDecode(recordString) as Map<String, dynamic>;
        final recordDate = DateTime.parse(
          recordMap['date'],
        ).toIso8601String().substring(0, 10);
        final selectedDate = date.toIso8601String().substring(0, 10);
        return recordDate == selectedDate;
      } catch (e) {
        return false;
      }
    });

    // Membuat objek baru dengan data GPS
    final newRecord = AttendanceRecord(
      date: date,
      presentMemberIds: presentMemberIds,
      latitude: latitude,
      longitude: longitude,
    );

    // Simpan ke SharedPreferences
    historyJson.add(jsonEncode(newRecord.toJson()));
    await prefs.setStringList(_historyKey, historyJson);
  }

  /// Mengambil riwayat absensi (tetap)
  Future<List<AttendanceRecord>> getAttendanceHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final historyJson = prefs.getStringList(_historyKey) ?? [];

    if (historyJson.isEmpty) return [];

    // Memuat semua detail anggota sekali
    final allMembers = await _memberService.getMembers();

    try {
      final history =
          historyJson.map((recordString) {
            final recordMap = jsonDecode(recordString) as Map<String, dynamic>;
            final record = AttendanceRecord.fromJson(recordMap);

            final memberDetails =
                allMembers
                    .where(
                      (member) => record.presentMemberIds.contains(member.id),
                    )
                    .toList();

            return AttendanceRecord(
              date: record.date,
              presentMemberIds: record.presentMemberIds,
              presentMembersDetails: memberDetails,
              latitude: record.latitude,
              longitude: record.longitude,
            );
          }).toList();

      history.sort((a, b) => b.date.compareTo(a.date));
      return history;
    } catch (e) {
      return [];
    }
  }

  /// FUNGSI UNTUK HAPUS RIWAYAT (tetap)
  Future<void> deleteAttendanceRecord(DateTime date) async {
    final prefs = await SharedPreferences.getInstance();
    final historyJson = prefs.getStringList(_historyKey) ?? [];

    historyJson.removeWhere((recordString) {
      try {
        final recordMap = jsonDecode(recordString) as Map<String, dynamic>;
        return DateTime.parse(recordMap['date']).isAtSameMomentAs(date);
      } catch (e) {
        return false;
      }
    });

    await prefs.setStringList(_historyKey, historyJson);
  }

  /// FUNGSI BARU: Memperbarui Record Absensi
  /// Digunakan untuk mengedit data absensi yang sudah ada, misalnya untuk menambahkan
  /// anggota yang lupa diabsen.
  Future<void> updateAttendanceRecord(AttendanceRecord updatedRecord) async {
    final prefs = await SharedPreferences.getInstance();
    final historyJson = prefs.getStringList(_historyKey) ?? [];

    // Tentukan string tanggal target untuk penghapusan (hanya tanggal, mengabaikan waktu)
    final targetDateString = updatedRecord.date.toIso8601String().substring(
      0,
      10,
    );

    // 1. Hapus record lama yang memiliki tanggal yang sama.
    historyJson.removeWhere((recordString) {
      try {
        final recordMap = jsonDecode(recordString) as Map<String, dynamic>;
        // Ambil bagian tanggal saja untuk perbandingan (YYYY-MM-DD)
        final recordDateString = DateTime.parse(
          recordMap['date'],
        ).toIso8601String().substring(0, 10);
        return recordDateString == targetDateString;
      } catch (e) {
        return false;
      }
    });

    // 2. Tambahkan record yang diperbarui.
    // Kita langsung menggunakan toJson dari updatedRecord yang sudah berisi semua data (ID anggota dan GPS).
    historyJson.add(jsonEncode(updatedRecord.toJson()));

    // 3. Simpan kembali ke SharedPreferences.
    await prefs.setStringList(_historyKey, historyJson);
  }
}
