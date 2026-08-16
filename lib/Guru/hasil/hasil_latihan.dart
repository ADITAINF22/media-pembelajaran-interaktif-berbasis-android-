import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

// ═══════════════════════════════════════════════════════════
//  PALET WARNA — disamakan dengan _Palette di dashboard_guru.dart
//  (didefinisikan ulang di sini karena _Palette bersifat privat
//  per-file, supaya file ini tetap berdiri sendiri tanpa harus
//  import halaman dashboard).
// ═══════════════════════════════════════════════════════════
class _HC {
  static const inkNavy = Color(0xFF1B2C4C);
  static const Color inkNavyDark = Color(0xFF101B30);
  static const indigo = Color(0xFF3B5BA0);
  static const teal = Color(0xFF2F8F86);
  static const danger = Color(0xFFD1473A);
  static const paper = Color(0xFFFAF7F1);

  // Warna khusus header: hijau tua.
  static const headerGreenDark = Color(0xFF0B3D2E);
  static const headerGreenDeep = Color(0xFF14532D);

  static const pageBg = paper;
  static const primary = inkNavy;
  static const primaryLight = indigo;
  static const surfaceBlue = Color(0xFFEEF1F8);
  static const textDark = Color(0xFF1A1F2B);
  static const textLight = Color(0xFF6B7280);
  static const teaBg = Color(0xFFE3F3F1);
  static const tealBg = teaBg;
  static const red = danger;
  static const redBg = Color(0xFFFBE9E7);
}

// ═══════════════════════════════════════════════════════════
//  HALAMAN 1 — DAFTAR LATIHAN (entry point dari dashboard guru)
//
//  Dipanggil tanpa parameter: const HasilLatihanGuruPage()
//  Menampilkan semua latihan yang ada, guru tinggal pilih salah
//  satu untuk melihat detail hasil pengerjaan siswanya.
// ═══════════════════════════════════════════════════════════
class HasilLatihanGuruPage extends StatefulWidget {
  const HasilLatihanGuruPage({super.key});

  @override
  State<HasilLatihanGuruPage> createState() => _HasilLatihanGuruPageState();
}

class _HasilLatihanGuruPageState extends State<HasilLatihanGuruPage> {
  bool _isLoading = true;
  String? _errorMessage;
  List<_LatihanItem> _latihanList = [];
  String _searchQuery = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _muatLatihan();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _muatLatihan() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      // Tidak pakai orderBy di query supaya dokumen yang belum punya
      // field 'urutan' tetap ikut muncul, lalu diurutkan manual.
      final snapshot = await FirebaseFirestore.instance
          .collection('latihan')
          .get();

      final items = snapshot.docs.map((doc) {
        final data = doc.data();
        final judul =
            (data['judul_latihan'] ?? data['judul'] ?? data['nama_latihan'])
                ?.toString()
                .trim() ??
            'Tanpa Judul';
        final urutan = (data['urutan'] as num?)?.toInt() ?? 9999;
        return _LatihanItem(id: doc.id, judul: judul, urutan: urutan);
      }).toList();

      items.sort((a, b) => a.urutan.compareTo(b.urutan));

      if (!mounted) return;
      setState(() {
        _latihanList = items;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Gagal memuat daftar latihan: $e';
        _isLoading = false;
      });
    }
  }

  // ── Header gradient bergaya "Kelola Materi" / "Kelola Pengguna":
  // back button bulat, badge ikon kanan atas, judul + subtitle, dan
  // satu kartu statistik "Total Latihan". ──
  Widget _buildHeader(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 26),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [_HC.headerGreenDark, _HC.headerGreenDeep],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(32),
          bottomRight: Radius.circular(32),
        ),
        boxShadow: [
          BoxShadow(
            color: _HC.headerGreenDark.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 8),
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
                  Icons.assessment_rounded,
                  color: Colors.white,
                  size: 22,
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          const Text(
            'Hasil Latihan',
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
            'Lihat hasil latihan yang dikerjakan siswa Anda.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.75),
              fontSize: 14,
              fontWeight: FontWeight.w400,
            ),
          ),
          const SizedBox(height: 20),
          _buildStatCard(
            icon: Icons.assignment_rounded,
            label: 'Total Latihan',
            value: '${_latihanList.length}',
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
    final filtered = _searchQuery.isEmpty
        ? _latihanList
        : _latihanList
              .where(
                (l) =>
                    l.judul.toLowerCase().contains(_searchQuery.toLowerCase()),
              )
              .toList();

    return Scaffold(
      backgroundColor: _HC.pageBg,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context),
            Expanded(
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(color: _HC.primary),
                    )
                  : _errorMessage != null
                  ? _buildError()
                  : _latihanList.isEmpty
                  ? _buildEmpty()
                  : Column(
                      children: [
                        _buildSearchBar(),
                        Expanded(
                          child: filtered.isEmpty
                              ? Center(
                                  child: Text(
                                    'Latihan tidak ditemukan',
                                    style: TextStyle(
                                      color: Colors.grey.shade500,
                                      fontSize: 14,
                                    ),
                                  ),
                                )
                              : RefreshIndicator(
                                  color: _HC.primary,
                                  onRefresh: _muatLatihan,
                                  child: ListView.builder(
                                    padding: const EdgeInsets.fromLTRB(
                                      18,
                                      4,
                                      18,
                                      20,
                                    ),
                                    itemCount: filtered.length,
                                    itemBuilder: (context, index) {
                                      final item = filtered[index];
                                      return _LatihanListCard(
                                        judul: item.judul,
                                        onTap: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (_) =>
                                                  HasilLatihanDetailPage(
                                                    idLatihan: item.id,
                                                    judulLatihan: item.judul,
                                                  ),
                                            ),
                                          );
                                        },
                                      );
                                    },
                                  ),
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

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE5E9F5)),
        ),
        child: TextField(
          controller: _searchController,
          onChanged: (v) => setState(() => _searchQuery = v),
          style: const TextStyle(color: _HC.textDark, fontSize: 14),
          decoration: InputDecoration(
            hintText: 'Cari latihan...',
            hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 13),
            prefixIcon: Icon(
              Icons.search_rounded,
              color: Colors.grey.shade400,
              size: 20,
            ),
            suffixIcon: _searchQuery.isNotEmpty
                ? IconButton(
                    icon: Icon(
                      Icons.clear_rounded,
                      color: Colors.grey.shade400,
                      size: 18,
                    ),
                    onPressed: () {
                      setState(() {
                        _searchQuery = '';
                        _searchController.clear();
                      });
                    },
                  )
                : null,
            border: InputBorder.none,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline_rounded, color: _HC.red, size: 44),
            const SizedBox(height: 12),
            Text(
              _errorMessage!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: _HC.textLight, fontSize: 13),
            ),
            const SizedBox(height: 16),
            TextButton(onPressed: _muatLatihan, child: const Text('Coba Lagi')),
          ],
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                color: _HC.surfaceBlue,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.assignment_rounded,
                color: _HC.primary,
                size: 40,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Belum Ada Latihan',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: _HC.textDark,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Buat latihan terlebih dahulu di menu Kelola Latihan.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5, color: _HC.textLight),
            ),
          ],
        ),
      ),
    );
  }
}

class _LatihanItem {
  final String id;
  final String judul;
  final int urutan;

  _LatihanItem({required this.id, required this.judul, required this.urutan});
}

class _LatihanListCard extends StatelessWidget {
  final String judul;
  final VoidCallback onTap;

  const _LatihanListCard({required this.judul, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: _HC.primary.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: _HC.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.assessment_rounded,
                  color: _HC.primary,
                  size: 22,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(
                  judul,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 14.5,
                    color: _HC.textDark,
                  ),
                ),
              ),
              const Icon(
                Icons.chevron_right_rounded,
                color: _HC.textLight,
                size: 22,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  HALAMAN 2 — DETAIL HASIL LATIHAN (per siswa)
//
//  Dipanggil dari HasilLatihanGuruPage dengan idLatihan &
//  judulLatihan yang dipilih.
// ═══════════════════════════════════════════════════════════
class HasilLatihanDetailPage extends StatefulWidget {
  final String idLatihan;
  final String judulLatihan;

  const HasilLatihanDetailPage({
    super.key,
    required this.idLatihan,
    required this.judulLatihan,
  });

  @override
  State<HasilLatihanDetailPage> createState() => _HasilLatihanDetailPageState();
}

class _HasilLatihanDetailPageState extends State<HasilLatihanDetailPage> {
  bool _isLoading = true;
  String? _errorMessage;

  Map<String, Map<String, dynamic>> _soalMap = {};
  int _totalBobot = 0;
  List<_HasilSiswa> _hasilList = [];

  String _searchQuery = '';
  bool _urutTerendahDulu = false;
  bool _isExporting = false;
  final TextEditingController _searchController = TextEditingController();
  final Set<String> _expandedIds = {};

  @override
  void initState() {
    super.initState();
    _muatData();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _muatData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final soalSnapshot = await FirebaseFirestore.instance
          .collection('soal_latihan')
          .where('id_latihan', isEqualTo: widget.idLatihan)
          .get();

      final soalMap = <String, Map<String, dynamic>>{};
      int totalBobot = 0;
      for (final doc in soalSnapshot.docs) {
        final data = doc.data();
        soalMap[doc.id] = data;
        totalBobot += ((data['bobot_nilai'] ?? 0) as num).toInt();
      }

      final hasilSnapshot = await FirebaseFirestore.instance
          .collection('hasil_latihan')
          .where('id_latihan', isEqualTo: widget.idLatihan)
          .get();

      final hasilList = <_HasilSiswa>[];
      for (final doc in hasilSnapshot.docs) {
        final data = doc.data();
        final uid = data['uid']?.toString() ?? '';
        String nama = uid;
        String kelas = '-';

        if (uid.isNotEmpty) {
          try {
            final userDoc = await FirebaseFirestore.instance
                .collection('users')
                .doc(uid)
                .get();
            if (userDoc.exists) {
              final u = userDoc.data() ?? {};
              nama = (u['nama']?.toString() ?? u['name']?.toString() ?? '')
                  .trim();
              if (nama.isEmpty) nama = uid;
              kelas = (u['kelas']?.toString() ?? '-').trim();
            }
          } catch (_) {
            // Kalau gagal ambil profil, tetap tampilkan dengan uid.
          }
        }

        final jawabanRaw = data['jawaban'];
        final jawabanList = jawabanRaw is List
            ? jawabanRaw
                  .map((e) => Map<String, dynamic>.from(e as Map))
                  .toList()
            : <Map<String, dynamic>>[];

        hasilList.add(
          _HasilSiswa(
            docId: doc.id,
            uid: uid,
            nama: nama,
            kelas: kelas,
            skor: ((data['skor'] ?? 0) as num).toInt(),
            waktu: data['waktu_mengerjakan'] as Timestamp?,
            jawaban: jawabanList,
          ),
        );
      }

      hasilList.sort((a, b) => b.skor.compareTo(a.skor));

      if (!mounted) return;
      setState(() {
        _soalMap = soalMap;
        _totalBobot = totalBobot;
        _hasilList = hasilList;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'Gagal memuat hasil latihan: $e';
        _isLoading = false;
      });
    }
  }

  /// Daftar hasil siswa setelah difilter pencarian & diurutkan sesuai
  /// toggle sort — dipakai bersama oleh tampilan layar dan fitur export,
  /// supaya yang di-export selalu sama persis dengan yang sedang dilihat.
  List<_HasilSiswa> _getSortedList() {
    final filtered = _searchQuery.isEmpty
        ? _hasilList
        : _hasilList
              .where(
                (h) =>
                    h.nama.toLowerCase().contains(_searchQuery.toLowerCase()),
              )
              .toList();

    final sorted = List<_HasilSiswa>.from(filtered);
    if (_urutTerendahDulu) {
      sorted.sort((a, b) => a.skor.compareTo(b.skor));
    } else {
      sorted.sort((a, b) => b.skor.compareTo(a.skor));
    }
    return sorted;
  }

  void _showSnack(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? _HC.red : _HC.primary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  String get _namaFileAman => widget.judulLatihan
      .trim()
      .replaceAll(RegExp(r'[^a-zA-Z0-9]+'), '_')
      .replaceAll(RegExp(r'_+'), '_');

  Future<void> _exportPdf() async {
    final list = _getSortedList();
    if (list.isEmpty) {
      _showSnack('Belum ada data untuk di-export', isError: true);
      return;
    }

    setState(() => _isExporting = true);
    try {
      final pdf = pw.Document();

      pdf.addPage(
        pw.MultiPage(
          build: (context) => [
            pw.Text(
              widget.judulLatihan,
              style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 2),
            pw.Text(
              'Hasil Latihan Siswa',
              style: const pw.TextStyle(fontSize: 11, color: PdfColors.grey700),
            ),
            pw.SizedBox(height: 16),
            pw.TableHelper.fromTextArray(
              headers: const ['No', 'Nama Siswa', 'Skor'],
              data: List.generate(
                list.length,
                (i) => [
                  '${i + 1}',
                  list[i].nama,
                  '${list[i].skor}/$_totalBobot',
                ],
              ),
              headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white,
              ),
              headerDecoration: const pw.BoxDecoration(
                color: PdfColor.fromInt(0xFF1B2C4C),
              ),
              cellAlignment: pw.Alignment.centerLeft,
              cellAlignments: {0: pw.Alignment.center, 2: pw.Alignment.center},
              columnWidths: {
                0: const pw.FlexColumnWidth(1),
                1: const pw.FlexColumnWidth(4),
                2: const pw.FlexColumnWidth(2),
              },
            ),
          ],
        ),
      );

      // layoutPdf membuka pratinjau bawaan yang sudah punya tombol
      // Print, Share, dan Save as PDF sekaligus — jadi 1 fitur untuk
      // kebutuhan "print atau export PDF".
      await Printing.layoutPdf(
        onLayout: (format) async => pdf.save(),
        name: 'Hasil_$_namaFileAman',
      );
    } catch (e) {
      _showSnack('Gagal membuat PDF: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isExporting = false);
    }
  }

  /// Hapus 1 nilai/hasil pengerjaan siswa untuk latihan ini.
  /// Ini HANYA menghapus dokumen di collection 'hasil_latihan' milik
  /// siswa tsb (bukan akun siswanya), lalu memperbarui tampilan
  /// (list & ringkasan rata-rata/tertinggi/terendah) secara langsung.
  Future<void> _hapusNilai(_HasilSiswa hasil) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text('Hapus Nilai Siswa?'),
        content: Text(
          'Nilai "${hasil.nama}" (${hasil.skor}/$_totalBobot) untuk latihan '
          '"${widget.judulLatihan}" akan dihapus permanen. '
          'Tindakan ini tidak bisa dibatalkan.',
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
              style: TextStyle(color: _HC.red, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    try {
      await FirebaseFirestore.instance
          .collection('hasil_latihan')
          .doc(hasil.docId)
          .delete();
      if (!mounted) return;
      setState(() {
        _hasilList.removeWhere((h) => h.docId == hasil.docId);
        _expandedIds.remove(hasil.docId);
      });
      _showSnack('Nilai "${hasil.nama}" berhasil dihapus');
    } catch (e) {
      _showSnack('Gagal menghapus nilai: $e', isError: true);
    }
  }

  // ── Header gradient bergaya "Kelola Materi" / "Kelola Pengguna":
  // back button bulat, badge kanan atas dipakai ganda sebagai tombol
  // export/print PDF, judul + subtitle, dan kartu statistik
  // "Total Siswa Mengerjakan". ──
  Widget _buildHeader(BuildContext context, bool adaData) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 26),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [_HC.headerGreenDark, _HC.headerGreenDeep],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(32),
          bottomRight: Radius.circular(32),
        ),
        boxShadow: [
          BoxShadow(
            color: _HC.headerGreenDark.withValues(alpha: 0.3),
            blurRadius: 20,
            offset: const Offset(0, 8),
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
              _isExporting
                  ? Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        shape: BoxShape.circle,
                      ),
                      child: const Center(
                        child: SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        ),
                      ),
                    )
                  : Container(
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.18),
                        shape: BoxShape.circle,
                      ),
                      child: IconButton(
                        icon: const Icon(
                          Icons.picture_as_pdf_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                        tooltip: 'Export / Print PDF',
                        onPressed: adaData ? _exportPdf : null,
                      ),
                    ),
            ],
          ),
          const SizedBox(height: 22),
          Text(
            widget.judulLatihan,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.4,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Detail hasil pengerjaan siswa untuk latihan ini.',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.75),
              fontSize: 14,
              fontWeight: FontWeight.w400,
            ),
          ),
          const SizedBox(height: 20),
          _buildStatCard(
            icon: Icons.groups_rounded,
            label: 'Total Siswa Mengerjakan',
            value: '${_hasilList.length}',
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
    final adaData =
        !_isLoading && _errorMessage == null && _hasilList.isNotEmpty;

    return Scaffold(
      backgroundColor: _HC.pageBg,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(context, adaData),
            Expanded(
              child: _isLoading
                  ? const Center(
                      child: CircularProgressIndicator(color: _HC.primary),
                    )
                  : _errorMessage != null
                  ? _buildError()
                  : _hasilList.isEmpty
                  ? _buildEmpty()
                  : _buildContent(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline_rounded, color: _HC.red, size: 44),
            const SizedBox(height: 12),
            Text(
              _errorMessage!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: _HC.textLight, fontSize: 13),
            ),
            const SizedBox(height: 16),
            TextButton(onPressed: _muatData, child: const Text('Coba Lagi')),
          ],
        ),
      ),
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                color: _HC.surfaceBlue,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.groups_rounded,
                color: _HC.primary,
                size: 40,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Belum Ada Siswa Mengerjakan',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: _HC.textDark,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Hasil akan muncul di sini setelah siswa mengumpulkan jawaban.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5, color: _HC.textLight),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildContent() {
    final sorted = _getSortedList();

    final rataRata = _hasilList.isEmpty
        ? 0.0
        : _hasilList.map((h) => h.skor).reduce((a, b) => a + b) /
              _hasilList.length;
    final tertinggi = _hasilList
        .map((h) => h.skor)
        .reduce((a, b) => a > b ? a : b);
    final terendah = _hasilList
        .map((h) => h.skor)
        .reduce((a, b) => a < b ? a : b);

    return RefreshIndicator(
      color: _HC.primary,
      onRefresh: _muatData,
      child: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          _buildSummaryCard(rataRata, tertinggi, terendah),
          const SizedBox(height: 18),
          _buildSearchAndSort(),
          const SizedBox(height: 12),
          if (sorted.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Center(
                child: Text(
                  'Siswa tidak ditemukan',
                  style: TextStyle(color: Colors.grey.shade500, fontSize: 14),
                ),
              ),
            )
          else
            ...List.generate(
              sorted.length,
              (i) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _SiswaHasilCard(
                  hasil: sorted[i],
                  peringkat: i + 1,
                  totalBobot: _totalBobot,
                  soalMap: _soalMap,
                  expanded: _expandedIds.contains(sorted[i].docId),
                  onToggle: () {
                    setState(() {
                      if (_expandedIds.contains(sorted[i].docId)) {
                        _expandedIds.remove(sorted[i].docId);
                      } else {
                        _expandedIds.add(sorted[i].docId);
                      }
                    });
                  },
                  onDelete: () => _hapusNilai(sorted[i]),
                ),
              ),
            ),
        ],
      ),
    );
  }

  // Ringkasan skor: rata-rata / tertinggi / terendah. Jumlah "siswa
  // mengerjakan" sudah dipindahkan ke kartu statistik di header supaya
  // tidak ditampilkan dua kali.
  Widget _buildSummaryCard(double rataRata, int tertinggi, int terendah) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF060E2B), Color(0xFF1A3578), Color(0xFF1D4ED8)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: _HC.primary.withValues(alpha: 0.25),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      padding: const EdgeInsets.all(22),
      child: Row(
        children: [
          _buildStatChip('Rata-rata', rataRata.toStringAsFixed(1)),
          const SizedBox(width: 10),
          _buildStatChip('Tertinggi', '$tertinggi'),
          const SizedBox(width: 10),
          _buildStatChip('Terendah', '$terendah'),
        ],
      ),
    );
  }

  Widget _buildStatChip(String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 18,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.7),
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchAndSort() {
    return Row(
      children: [
        Expanded(
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFE5E9F5)),
            ),
            child: TextField(
              controller: _searchController,
              onChanged: (v) => setState(() => _searchQuery = v),
              style: const TextStyle(color: _HC.textDark, fontSize: 14),
              decoration: InputDecoration(
                hintText: 'Cari nama siswa...',
                hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 13),
                prefixIcon: Icon(
                  Icons.search_rounded,
                  color: Colors.grey.shade400,
                  size: 20,
                ),
                suffixIcon: _searchQuery.isNotEmpty
                    ? IconButton(
                        icon: Icon(
                          Icons.clear_rounded,
                          color: Colors.grey.shade400,
                          size: 18,
                        ),
                        onPressed: () {
                          setState(() {
                            _searchQuery = '';
                            _searchController.clear();
                          });
                        },
                      )
                    : null,
                border: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Tooltip(
          message: _urutTerendahDulu
              ? 'Urutan: Terendah ke Tertinggi'
              : 'Urutan: Tertinggi ke Terendah',
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => setState(() => _urutTerendahDulu = !_urutTerendahDulu),
            child: Container(
              height: 48,
              width: 48,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE5E9F5)),
              ),
              child: AnimatedRotation(
                duration: const Duration(milliseconds: 250),
                turns: _urutTerendahDulu ? 0.5 : 0,
                child: const Icon(
                  Icons.swap_vert_rounded,
                  color: _HC.primary,
                  size: 22,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  MODEL DATA HASIL SISWA (gabungan hasil_latihan + users)
// ═══════════════════════════════════════════════════════════
class _HasilSiswa {
  final String docId;
  final String uid;
  final String nama;
  final String kelas;
  final int skor;
  final Timestamp? waktu;
  final List<Map<String, dynamic>> jawaban;

  _HasilSiswa({
    required this.docId,
    required this.uid,
    required this.nama,
    required this.kelas,
    required this.skor,
    required this.waktu,
    required this.jawaban,
  });
}

// ═══════════════════════════════════════════════════════════
//  KARTU HASIL PER SISWA — bisa di-expand untuk lihat jawaban,
//  dan sekarang punya tombol hapus untuk menghapus nilai ini.
// ═══════════════════════════════════════════════════════════
class _SiswaHasilCard extends StatelessWidget {
  final _HasilSiswa hasil;
  final int peringkat;
  final int totalBobot;
  final Map<String, Map<String, dynamic>> soalMap;
  final bool expanded;
  final VoidCallback onToggle;
  final VoidCallback onDelete;

  const _SiswaHasilCard({
    required this.hasil,
    required this.peringkat,
    required this.totalBobot,
    required this.soalMap,
    required this.expanded,
    required this.onToggle,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final persentase = totalBobot == 0 ? 0.0 : hasil.skor / totalBobot;
    final labelHuruf = ['A', 'B', 'C', 'D', 'E'];

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: _HC.primary.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onToggle,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: peringkat <= 3
                          ? _HC.inkNavyDark.withValues(alpha: 0.14)
                          : _HC.surfaceBlue,
                      shape: BoxShape.circle,
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '$peringkat',
                      style: const TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                        color: _HC.primary,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          hasil.nama,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 14,
                            color: _HC.textDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        '${hasil.skor}/$totalBobot',
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 15,
                          color: _HC.primary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      SizedBox(
                        width: 60,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: LinearProgressIndicator(
                            value: persentase.clamp(0, 1),
                            minHeight: 5,
                            backgroundColor: _HC.surfaceBlue,
                            valueColor: const AlwaysStoppedAnimation(
                              _HC.primaryLight,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(width: 2),
                  IconButton(
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      color: _HC.red,
                      size: 20,
                    ),
                    tooltip: 'Hapus nilai',
                    onPressed: onDelete,
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 32,
                    ),
                  ),
                  AnimatedRotation(
                    duration: const Duration(milliseconds: 200),
                    turns: expanded ? 0.5 : 0,
                    child: const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: _HC.textLight,
                    ),
                  ),
                ],
              ),
            ),
          ),
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 220),
            crossFadeState: expanded
                ? CrossFadeState.showFirst
                : CrossFadeState.showSecond,
            firstChild: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                children: hasil.jawaban.map((j) {
                  final idSoal = j['id_soal']?.toString() ?? '';
                  final soal = soalMap[idSoal];
                  if (soal == null) return const SizedBox.shrink();

                  final pertanyaan = soal['pertanyaan']?.toString() ?? '-';
                  final pilihan = List<String>.from(
                    soal['pilihan_jawaban'] ?? [],
                  );
                  final jawabanBenar = soal['jawaban_benar'] ?? 0;
                  final jawabanDipilih = (j['jawaban_dipilih'] ?? -1) as int;
                  final benar = jawabanDipilih == jawabanBenar;

                  return Container(
                    margin: const EdgeInsets.only(top: 10),
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: (benar ? _HC.tealBg : _HC.redBg),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              benar
                                  ? Icons.check_circle_rounded
                                  : Icons.cancel_rounded,
                              color: benar ? _HC.teal : _HC.red,
                              size: 18,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                pertanyaan,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12.5,
                                  color: _HC.textDark,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Jawaban: ${jawabanDipilih >= 0 && jawabanDipilih < pilihan.length ? '${labelHuruf[jawabanDipilih]}. ${pilihan[jawabanDipilih]}' : '-'}',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: benar ? _HC.teal : _HC.red,
                          ),
                        ),
                        if (!benar && jawabanBenar < pilihan.length)
                          Padding(
                            padding: const EdgeInsets.only(top: 3),
                            child: Text(
                              'Benar: ${labelHuruf[jawabanBenar]}. ${pilihan[jawabanBenar]}',
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: _HC.teal,
                              ),
                            ),
                          ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
            secondChild: const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}
