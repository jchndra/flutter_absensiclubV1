// lib/screens/member_list_screen.dart
import 'package:flutter/material.dart';
import '../models/member.dart';
import '../services/member_service.dart';

class MemberListScreen extends StatefulWidget {
  const MemberListScreen({super.key});

  @override
  MemberListScreenState createState() => MemberListScreenState();
}

class MemberListScreenState extends State<MemberListScreen> {
  final MemberService _memberService = MemberService();
  late Future<List<Member>> _membersFuture;

  List<Member> _allMembers = [];
  List<Member> _filteredMembers = [];
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadMembers();
    _searchController.addListener(_filterMembers);
  }

  void _loadMembers() {
    setState(() {
      _membersFuture = _memberService.getMembers();
    });
  }

  @override
  void dispose() {
    _searchController.removeListener(_filterMembers);
    _searchController.dispose();
    super.dispose();
  }

  void _filterMembers() {
    String query = _searchController.text.toLowerCase();
    setState(() {
      _filteredMembers =
          _allMembers.where((member) {
            return member.name.toLowerCase().contains(query) ||
                member.id.toLowerCase().contains(query);
          }).toList();
    });
  }

  void _showDeleteConfirmationDialog(Member member) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text("Hapus Anggota"),
          content: Text(
            "Apakah Anda yakin ingin menghapus ${member.name}? Tindakan ini tidak dapat dibatalkan.",
          ),
          actions: <Widget>[
            TextButton(
              child: Text("Batal"),
              onPressed: () => Navigator.of(context).pop(),
            ),
            TextButton(
              style: TextButton.styleFrom(foregroundColor: Colors.red),
              child: Text("Hapus"),
              onPressed: () async {
                final navigator = Navigator.of(context);
                final messenger = ScaffoldMessenger.of(context);

                await _memberService.deleteMember(member.id);

                messenger.showSnackBar(
                  SnackBar(
                    content: Text('${member.name} berhasil dihapus.'),
                    backgroundColor: Colors.red,
                  ),
                );

                navigator.pop();
                _loadMembers();
              },
            ),
          ],
        );
      },
    );
  }

  void _showAddMemberDialog() {
    final formKey = GlobalKey<FormState>();
    final idController = TextEditingController();
    final nameController = TextEditingController();
    final photoUrlController = TextEditingController();

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text("Tambah Anggota Baru"),
          content: Form(
            key: formKey,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  TextFormField(
                    controller: idController,
                    decoration: InputDecoration(
                      labelText: 'ID Anggota',
                      hintText: 'Contoh: M006',
                    ),
                    validator: (value) {
                      // PERBAIKAN: Menambahkan kurung kurawal
                      if (value == null || value.isEmpty) {
                        return 'ID tidak boleh kosong';
                      }
                      // PERBAIKAN: Menambahkan kurung kurawal
                      if (_allMembers.any(
                        (m) => m.id.toLowerCase() == value.toLowerCase(),
                      )) {
                        return 'ID sudah digunakan';
                      }
                      return null;
                    },
                  ),
                  SizedBox(height: 15),
                  TextFormField(
                    controller: nameController,
                    decoration: InputDecoration(labelText: 'Nama Lengkap'),
                    validator:
                        (value) =>
                            value == null || value.isEmpty
                                ? 'Nama tidak boleh kosong'
                                : null,
                  ),
                  SizedBox(height: 15),
                  TextFormField(
                    controller: photoUrlController,
                    decoration: InputDecoration(
                      labelText: 'URL Foto (Opsional)',
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: <Widget>[
            TextButton(
              child: Text("Batal"),
              onPressed: () => Navigator.of(context).pop(),
            ),
            ElevatedButton(
              child: Text("Simpan"),
              onPressed: () async {
                if (formKey.currentState!.validate()) {
                  final navigator = Navigator.of(context);
                  final messenger = ScaffoldMessenger.of(context);
                  final newMember = Member(
                    id: idController.text.trim(),
                    name: nameController.text.trim(),
                    photoUrl:
                        photoUrlController.text.trim().isEmpty
                            ? null
                            : photoUrlController.text.trim(),
                  );
                  await _memberService.addMember(newMember);
                  messenger.showSnackBar(
                    SnackBar(
                      content: Text('${newMember.name} berhasil ditambahkan!'),
                      backgroundColor: Colors.green,
                    ),
                  );
                  navigator.pop();
                  _loadMembers();
                }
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
      appBar: AppBar(title: Text('Daftar Anggota')),
      body: FutureBuilder<List<Member>>(
        future: _membersFuture,
        builder: (context, snapshot) {
          // PERBAIKAN: Menambahkan kurung kurawal
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator());
          }
          // PERBAIKAN: Menambahkan kurung kurawal
          if (snapshot.hasError) {
            return Center(child: Text("Terjadi error: ${snapshot.error}"));
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            _allMembers = [];
            _filteredMembers = [];
            return Center(child: Text("Belum ada anggota."));
          }

          _allMembers = snapshot.data!;
          // PERBAIKAN: Menambahkan kurung kurawal
          if (_searchController.text.isEmpty) {
            _filteredMembers = _allMembers;
          }

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(12.0),
                child: TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Cari anggota (nama atau ID)...',
                    prefixIcon: Icon(Icons.search),
                    filled: true,
                    fillColor: Theme.of(context).cardColor,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(25.0),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.only(bottom: 80),
                  itemCount: _filteredMembers.length,
                  itemBuilder: (context, index) {
                    final member = _filteredMembers[index];
                    return Card(
                      child: ListTile(
                        leading: CircleAvatar(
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
                        trailing: IconButton(
                          icon: Icon(
                            Icons.delete_outline,
                            color: Colors.red[700],
                          ),
                          onPressed: () {
                            _showDeleteConfirmationDialog(member);
                          },
                          tooltip: 'Hapus ${member.name}',
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddMemberDialog,
        icon: Icon(Icons.add),
        label: Text("Tambah Anggota"),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }
}
