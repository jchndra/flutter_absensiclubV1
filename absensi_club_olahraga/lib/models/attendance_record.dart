// lib/models/attendance_record.dart
import 'package:absensi_club_olahraga/models/member.dart';

class AttendanceRecord {
  final DateTime date;
  final List<String> presentMemberIds; // Kita hanya simpan ID yang hadir

  // Opsional: untuk menampilkan detail di UI
  final List<Member>? presentMembersDetails;

  AttendanceRecord({
    required this.date,
    required this.presentMemberIds,
    this.presentMembersDetails,
  });

  // Mengubah data dari Map/JSON menjadi objek AttendanceRecord
  factory AttendanceRecord.fromJson(Map<String, dynamic> json) {
    return AttendanceRecord(
      date: DateTime.parse(json['date']),
      // Pastikan untuk mengubah List<dynamic> menjadi List<String>
      presentMemberIds: List<String>.from(json['present_member_ids']),
    );
  }

  // Mengubah objek AttendanceRecord menjadi Map/JSON untuk disimpan
  Map<String, dynamic> toJson() {
    return {
      'date': date.toIso8601String(), // Simpan tanggal dalam format standar
      'present_member_ids': presentMemberIds,
    };
  }
}
