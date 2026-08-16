import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

// =====================================================================
// PALET WARNA
// =====================================================================
class _APalette {
  static const primary = Color(0xFF6C5CE7);
  // Warna khusus header: oren tua.
  static const headerOrangeDark = Color(0xFFB5461C);
  static const headerOrangeDeep = Color(0xFF7A2E0F);
  static const bg = Color(0xFFF6F5FB);
  static const danger = Color(0xFFE85B6C);
  static const guru = Color(0xFF4B6EFF);
  static const siswa = Color(0xFF17B978);
  static const textDark = Color(0xFF2B2B3C);
  static const textMuted = Color(0xFF8A8A9E);
}

// =====================================================================
// MODEL
// =====================================================================
class AppUserModel {
  final String id;
  final String name;
  final String email;
  final String role; // 'guru' atau 'siswa'
  final DateTime? createdAt;

  AppUserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.createdAt,
  });

  factory AppUserModel.fromDoc(DocumentSnapshot doc) {
    final map = doc.data() as Map<String, dynamic>? ?? {};

    // PERBAIKAN: Firestore menyimpan field nama pengguna dengan key 'nama'
    // (bahasa Indonesia), bukan 'name'. Sebelumnya kode membaca 'name'
    // sehingga selalu null dan jatuh ke default "(Tanpa nama)" walaupun
    // datanya sebenarnya ada. Fallback ke 'name' tetap dijaga untuk
    // kompatibilitas kalau ada dokumen lama yang memakai key itu.
    final rawName = (map['nama'] as String?) ?? (map['name'] as String?);

    return AppUserModel(
      id: doc.id,
      name: rawName?.trim().isNotEmpty == true ? rawName! : '(Tanpa nama)',
      email: (map['email'] as String?) ?? '-',
      role: (map['role'] as String?) ?? 'siswa',
      createdAt: (map['createdAt'] as Timestamp?)?.toDate(),
    );
  }
}

// =====================================================================
// SERVICE: baca daftar user + hapus user beserta data terkaitnya
// =====================================================================
class UserManagementService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Stream<List<AppUserModel>> usersStream() {
    return _db.collection('users').snapshots().map((s) {
      final list = s.docs.map((d) => AppUserModel.fromDoc(d)).toList();
      list.sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      return list;
    });
  }

  // ---------------------------------------------------------------
  // Helper: hapus banyak DocumentReference dengan batch (max 450/batch,
  // Firestore membatasi 500 operasi per batch write).
  // ---------------------------------------------------------------
  Future<void> _deleteRefsBatched(List<DocumentReference> refs) async {
    if (refs.isEmpty) return;
    const chunkSize = 450;
    for (var i = 0; i < refs.length; i += chunkSize) {
      final end = (i + chunkSize > refs.length) ? refs.length : i + chunkSize;
      final batch = _db.batch();
      for (final ref in refs.sublist(i, end)) {
        batch.delete(ref);
      }
      await batch.commit();
    }
  }

  Future<void> _deleteQueryBatched(Query query) async {
    final snap = await query.get();
    await _deleteRefsBatched(snap.docs.map((d) => d.reference).toList());
  }

  // ---------------------------------------------------------------
  // Cascade delete untuk akun GURU
  // ---------------------------------------------------------------
  Future<void> _deleteGuruData(String guruId) async {
    // Semua kuis milik guru ini
    final kuisSnap = await _db
        .collection('kuis')
        .where('id_guru', isEqualTo: guruId)
        .get();
    for (final kuisDoc in kuisSnap.docs) {
      await _deleteQueryBatched(
        _db.collection('soal_kuis').where('id_kuis', isEqualTo: kuisDoc.id),
      );
      await _deleteQueryBatched(
        _db.collection('hasik_kuis').where('id_kuis', isEqualTo: kuisDoc.id),
      );
    }
    await _deleteRefsBatched(kuisSnap.docs.map((d) => d.reference).toList());

    // Semua latihan milik guru ini
    // (asumsi struktur field mirip kuis: id_guru di 'latihan',
    //  id_latihan di 'soal_latihan' & 'hasil_latihan'.
    //  Sesuaikan nama field di bawah kalau berbeda di project Anda.)
    final latihanSnap = await _db
        .collection('latihan')
        .where('id_guru', isEqualTo: guruId)
        .get();
    for (final latihanDoc in latihanSnap.docs) {
      await _deleteQueryBatched(
        _db
            .collection('soal_latihan')
            .where('id_latihan', isEqualTo: latihanDoc.id),
      );
      await _deleteQueryBatched(
        _db
            .collection('hasil_latihan')
            .where('id_latihan', isEqualTo: latihanDoc.id),
      );
    }
    await _deleteRefsBatched(latihanSnap.docs.map((d) => d.reference).toList());

    // Materi & video milik guru ini (asumsi field id_guru)
    await _deleteQueryBatched(
      _db.collection('materi').where('id_guru', isEqualTo: guruId),
    );
    await _deleteQueryBatched(
      _db.collection('video').where('id_guru', isEqualTo: guruId),
    );
  }

  // ---------------------------------------------------------------
  // Cascade delete untuk akun SISWA
  // ---------------------------------------------------------------
  Future<void> _deleteSiswaData(String siswaId) async {
    await _deleteQueryBatched(
      _db.collection('hasik_kuis').where('id_siswa', isEqualTo: siswaId),
    );
    await _deleteQueryBatched(
      _db.collection('hasil_latihan').where('id_siswa', isEqualTo: siswaId),
    );
  }

  /// Hapus 1 user beserta seluruh data terkait di Firestore.
  /// CATATAN: ini HANYA menghapus dokumen di Firestore. Akun Firebase
  /// Authentication milik user tersebut TIDAK ikut terhapus, karena
  /// client SDK cuma boleh menghapus akun Auth yang sedang login sendiri.
  /// Untuk menghapus akun Auth orang lain, perlu Cloud Function dengan
  /// Firebase Admin SDK (dipanggil lewat callable function dari sini),
  /// atau dihapus manual lewat Firebase Console > Authentication.
  Future<void> deleteUser(AppUserModel user) async {
    if (user.role == 'guru') {
      await _deleteGuruData(user.id);
    } else {
      await _deleteSiswaData(user.id);
    }
    await _db.collection('users').doc(user.id).delete();
  }
}

// =====================================================================
// UI: Kelola Pengguna
// =====================================================================
class KelolaPenggunaPage extends StatefulWidget {
  const KelolaPenggunaPage({super.key});

  @override
  State<KelolaPenggunaPage> createState() => _KelolaPenggunaPageState();
}

class _KelolaPenggunaPageState extends State<KelolaPenggunaPage>
    with SingleTickerProviderStateMixin {
  final _service = UserManagementService();
  late final TabController _tabController;
  String _search = '';
  bool _deleting = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  List<AppUserModel> _filter(List<AppUserModel> users, String? role) {
    return users.where((u) {
      final matchRole = role == null || u.role == role;
      final q = _search.trim().toLowerCase();
      final matchSearch =
          q.isEmpty ||
          u.name.toLowerCase().contains(q) ||
          u.email.toLowerCase().contains(q);
      return matchRole && matchSearch;
    }).toList();
  }

  Future<void> _confirmAndDelete(AppUserModel user) async {
    final isSelf = user.id == FirebaseAuth.instance.currentUser?.uid;
    final roleLabel = user.role == 'guru' ? 'Guru' : 'Siswa';
    final cascadeInfo = user.role == 'guru'
        ? 'kuis, soal, hasil kuis, latihan, materi, dan video yang dibuat akun ini'
        : 'hasil kuis dan hasil latihan milik akun ini';

    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text('Hapus Akun $roleLabel?'),
        content: Text(
          isSelf
              ? 'Ini adalah akun Anda sendiri yang sedang login. Yakin ingin menghapusnya?'
              : 'Akun "${user.name}" (${user.email}) akan dihapus permanen, '
                    'beserta seluruh $cascadeInfo di Firestore. Tindakan ini tidak bisa dibatalkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Hapus',
              style: TextStyle(
                color: _APalette.danger,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    setState(() => _deleting = true);
    try {
      await _service.deleteUser(user);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Akun "${user.name}" berhasil dihapus')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Gagal menghapus akun: $e')));
      }
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  // ── Header gradient, disamakan gayanya dengan halaman Kelola Materi
  // & Kelola Video: back button bulat, badge ikon kanan atas, judul +
  // subtitle, dan satu kartu statistik "Total Pengguna". ──
  Widget _buildHeader(BuildContext context, List<AppUserModel> all) {
    final total = all.length;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 26),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [_APalette.headerOrangeDark, _APalette.headerOrangeDeep],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(32),
          bottomRight: Radius.circular(32),
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0x33B5461C),
            blurRadius: 20,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: IconButton(
                  icon: const Icon(
                    Icons.arrow_back_ios_new_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                  onPressed: () => Navigator.maybePop(context),
                  padding: const EdgeInsets.all(10),
                ),
              ),
              const Spacer(),
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.group_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          const Text(
            'Kelola Pengguna',
            style: TextStyle(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Kelola akun guru dan siswa terdaftar di sini.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.75),
              fontSize: 14,
              fontWeight: FontWeight.w400,
            ),
          ),
          const SizedBox(height: 20),
          _buildStatCard(
            icon: Icons.people_alt_rounded,
            label: 'Total Pengguna',
            value: '$total',
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(icon, color: Colors.white.withValues(alpha: 0.85), size: 15),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.85),
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 21,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _APalette.bg,
      body: SafeArea(
        child: Stack(
          children: [
            StreamBuilder<List<AppUserModel>>(
              stream: _service.usersStream(),
              builder: (context, snapshot) {
                final all = snapshot.data ?? const <AppUserModel>[];

                return Column(
                  children: [
                    _buildHeader(context, all),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 16, 14, 8),
                      child: TextField(
                        onChanged: (v) => setState(() => _search = v),
                        decoration: InputDecoration(
                          hintText: 'Cari nama atau email...',
                          prefixIcon: const Icon(Icons.search_rounded),
                          filled: true,
                          fillColor: Colors.white,
                          contentPadding: const EdgeInsets.symmetric(
                            vertical: 0,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: BorderSide.none,
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: TabBar(
                          controller: _tabController,
                          labelColor: _APalette.primary,
                          unselectedLabelColor: _APalette.textMuted,
                          indicatorColor: _APalette.primary,
                          indicatorSize: TabBarIndicatorSize.tab,
                          labelStyle: const TextStyle(
                            fontWeight: FontWeight.w700,
                          ),
                          tabs: const [
                            Tab(text: 'Semua'),
                            Tab(text: 'Guru'),
                            Tab(text: 'Siswa'),
                          ],
                        ),
                      ),
                    ),
                    Expanded(
                      child: Builder(
                        builder: (context) {
                          if (snapshot.hasError) {
                            return Center(
                              child: Text(
                                'Gagal memuat data:\n${snapshot.error}',
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: _APalette.danger),
                              ),
                            );
                          }
                          if (!snapshot.hasData) {
                            return const Center(
                              child: CircularProgressIndicator(
                                color: _APalette.primary,
                              ),
                            );
                          }
                          return TabBarView(
                            controller: _tabController,
                            children: [
                              _userList(_filter(all, null)),
                              _userList(_filter(all, 'guru')),
                              _userList(_filter(all, 'siswa')),
                            ],
                          );
                        },
                      ),
                    ),
                  ],
                );
              },
            ),
            if (_deleting)
              Container(
                color: Colors.black.withValues(alpha: 0.15),
                child: const Center(
                  child: CircularProgressIndicator(color: _APalette.primary),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _userList(List<AppUserModel> users) {
    if (users.isEmpty) {
      return const Center(
        child: Text(
          'Tidak ada data',
          style: TextStyle(color: _APalette.textMuted),
        ),
      );
    }
    final df = DateFormat('dd MMM yyyy');
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 20),
      itemCount: users.length,
      itemBuilder: (context, i) {
        final u = users[i];
        final roleColor = u.role == 'guru' ? _APalette.guru : _APalette.siswa;
        return Card(
          margin: const EdgeInsets.only(bottom: 10),
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 6,
            ),
            leading: CircleAvatar(
              backgroundColor: roleColor.withValues(alpha: 0.15),
              child: Icon(
                u.role == 'guru' ? Icons.school_rounded : Icons.person_rounded,
                color: roleColor,
              ),
            ),
            title: Text(
              u.name,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: _APalette.textDark,
              ),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(u.email, style: const TextStyle(fontSize: 12.5)),
                const SizedBox(height: 4),
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: roleColor.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        u.role == 'guru' ? 'Guru' : 'Siswa',
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: roleColor,
                        ),
                      ),
                    ),
                    if (u.createdAt != null) ...[
                      const SizedBox(width: 8),
                      Text(
                        'Sejak ${df.format(u.createdAt!)}',
                        style: const TextStyle(
                          fontSize: 11,
                          color: _APalette.textMuted,
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
            isThreeLine: true,
            trailing: IconButton(
              icon: const Icon(
                Icons.delete_outline_rounded,
                color: _APalette.danger,
              ),
              onPressed: _deleting ? null : () => _confirmAndDelete(u),
            ),
          ),
        );
      },
    );
  }
}
