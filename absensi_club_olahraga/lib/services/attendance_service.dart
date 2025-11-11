// lib/services/attendance_service.dart
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/attendance_record.dart';
import 'member_service.dart';

class AttendanceService {
  static const _historyKey = 'attendance_history';
  final MemberService _memberService = MemberService();

  Future<void> saveAttendance(
    DateTime date,
    List<String> presentMemberIds,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final historyJson = prefs.getStringList(_historyKey) ?? [];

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

    final newRecord = AttendanceRecord(
      date: date,
      presentMemberIds: presentMemberIds,
    );
    historyJson.add(jsonEncode(newRecord.toJson()));
    await prefs.setStringList(_historyKey, historyJson);
  }

  Future<List<AttendanceRecord>> getAttendanceHistory() async {
    final prefs = await SharedPreferences.getInstance();
    final historyJson = prefs.getStringList(_historyKey) ?? [];

    if (historyJson.isEmpty) return [];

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
            );
          }).toList();

      history.sort((a, b) => b.date.compareTo(a.date));
      return history;
    } catch (e) {
      return [];
    }
  }

  /// --- FUNGSI BARU UNTUK HAPUS RIWAYAT ---
  Future<void> deleteAttendanceRecord(DateTime date) async {
    final prefs = await SharedPreferences.getInstance();
    final historyJson = prefs.getStringList(_historyKey) ?? [];

    // Hapus catatan yang tanggalnya cocok
    historyJson.removeWhere((recordString) {
      try {
        final recordMap = jsonDecode(recordString) as Map<String, dynamic>;
        // Gunakan isAtSameMomentAs untuk perbandingan yang presisi
        return DateTime.parse(recordMap['date']).isAtSameMomentAs(date);
      } catch (e) {
        return false;
      }
    });

    // Simpan kembali daftar riwayat yang sudah diperbarui
    await prefs.setStringList(_historyKey, historyJson);
  }
}
