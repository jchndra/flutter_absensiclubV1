// lib/services/member_service.dart

import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/member.dart';

class MemberService {
  // Kunci unik untuk menyimpan daftar anggota di SharedPreferences
  static const _membersKey = 'members_list';

  // --- PERUBAHAN DI SINI: Daftar anggota default diganti ---
  final List<Member> _defaultMembers = [
    Member(id: 'M001', name: 'Chandra'),
    Member(id: 'M002', name: 'Daffa'),
    Member(id: 'M003', name: 'Fakhri'),
    Member(id: 'M004', name: 'Irfan'),
    Member(id: 'M005', name: 'Cavin'),
  ];

  /// Menyimpan daftar anggota ke SharedPreferences
  Future<void> _saveMembers(List<Member> members) async {
    final prefs = await SharedPreferences.getInstance();
    final membersJson =
        members.map((member) => jsonEncode(member.toJson())).toList();
    await prefs.setStringList(_membersKey, membersJson);
  }

  /// Mengambil daftar anggota dari SharedPreferences
  Future<List<Member>> getMembers() async {
    final prefs = await SharedPreferences.getInstance();
    final membersJson = prefs.getStringList(_membersKey);

    if (membersJson == null || membersJson.isEmpty) {
      // Jika tidak ada data, simpan dan kembalikan daftar default
      await _saveMembers(_defaultMembers);
      return _defaultMembers;
    }

    // Jika ada data, ubah kembali dari String JSON ke objek Member
    try {
      final members =
          membersJson.map((jsonString) {
            final memberMap = jsonDecode(jsonString) as Map<String, dynamic>;
            return Member.fromJson(memberMap);
          }).toList();
      return members;
    } catch (e) {
      // Jika terjadi error saat decode, kembalikan list kosong
      return [];
    }
  }

  /// Menambah satu anggota baru dan menyimpannya
  Future<void> addMember(Member newMember) async {
    final members = await getMembers();
    members.add(newMember);
    await _saveMembers(members);
  }

  /// Menghapus satu anggota berdasarkan ID
  Future<void> deleteMember(String memberId) async {
    final members = await getMembers();
    members.removeWhere((member) => member.id == memberId);
    await _saveMembers(members);
  }
}
