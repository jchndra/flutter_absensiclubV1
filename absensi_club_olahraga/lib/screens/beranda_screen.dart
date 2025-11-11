// lib/screens/beranda_screen.dart
import 'package:flutter/material.dart';
import '../main.dart'; // Import main.dart untuk mengakses GlobalKey
import '../services/club_settings_service.dart'; // Import service pengaturan

class BerandaScreen extends StatefulWidget {
  const BerandaScreen({super.key});

  @override
  State<BerandaScreen> createState() => _BerandaScreenState();
}

class _BerandaScreenState extends State<BerandaScreen> {
  final ClubSettingsService _settingsService = ClubSettingsService();
  String _clubName = "Memuat..."; // Nama default saat loading

  @override
  void initState() {
    super.initState();
    _loadClubName();
  }

  // Fungsi untuk mengambil nama klub dari penyimpanan
  Future<void> _loadClubName() async {
    // Pengecekan 'mounted' untuk memastikan widget masih ada di tree
    if (mounted) {
      final name = await _settingsService.getClubName();
      setState(() {
        _clubName = name;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Muat ulang nama klub setiap kali halaman ini terlihat
    // untuk memastikan nama klub selalu terupdate.
    _loadClubName();

    return Scaffold(
      appBar: AppBar(title: const Text('Beranda'), centerTitle: true),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Selamat Datang di $_clubName!',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color:
                    Theme.of(context).textTheme.titleLarge?.color ??
                    Theme.of(context).primaryColorDark,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Aplikasi Absensi $_clubName.',
              style: TextStyle(fontSize: 16, color: Colors.grey[700]),
            ),
            const SizedBox(height: 30),
            _buildInfoCard(
              context,
              icon: Icons.info_outline_rounded,
              title: 'Tentang Aplikasi',
              content:
                  'Aplikasi ini membantu Anda mencatat kehadiran anggota klub olahraga dalam setiap sesi latihan atau kegiatan.',
              color: Colors.blueAccent.shade700,
            ),
            const SizedBox(height: 20),
            _buildInfoCard(
              context,
              icon: Icons.event_note_rounded,
              title: 'Jadwal Kegiatan Club',
              content:
                  'Latihan Rutin: Setiap Sabtu, Pukul 16:00\nFriendly Match: Minggu depan, hubungi pelatih.',
              color: Colors.orangeAccent.shade700,
            ),
            const SizedBox(height: 20),
            _buildInfoCard(
              context,
              icon: Icons.notifications_active_outlined,
              title: 'Pengumuman Terbaru',
              content:
                  'Harap membawa perlengkapan lengkap untuk latihan berikutnya. Ada evaluasi teknik dasar.',
              color: Colors.green.shade600,
            ),
            const SizedBox(height: 30),
            Center(
              child: ElevatedButton.icon(
                icon: const Icon(Icons.dashboard_customize_outlined),
                label: const Text('Buka Dashboard'),
                // --- Logika onPressed diperbarui ---
                onPressed: () {
                  // Panggil fungsi jumpToDashboard dari MainScreenState melalui GlobalKey
                  mainScreenKey.currentState?.jumpToDashboard();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.secondary,
                  foregroundColor: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String content,
    required Color color,
  }) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 36, color: color),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    content,
                    style: TextStyle(
                      fontSize: 15,
                      color:
                          Theme.of(context).textTheme.bodyMedium?.color ??
                          Colors.grey[700],
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
