import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:media_pembelajaran/Guru/kuis/kelola_kuis.dart'; // pakai QuizModel yang sama
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

// =====================================================================
// PALET & GRADIENT -- disamakan dengan tema halaman "Hasil Latihan":
// header navy gelap -> biru (flat, tanpa blob cahaya), background krem,
// dan kotak ikon abu muda dengan ikon navy.
// =====================================================================
class _HPalette {
  // Disamakan dengan tema halaman "Hasil Latihan": navy gelap ke biru,
  // background krem, dan kotak ikon abu muda + ikon navy.
  static const primary = Color(0xFF4B6EFF);
  static const primaryDeep = Color(0xFF1C2D4E); // navy gelap (sesuai referensi)
  static const bg = Color(0xFFFAF7F1); // krem, sesuai halaman Hasil Latihan
  static const success = Color(0xFF17B978);
  static const warning = Color(0xFFF6A609);
  static const danger = Color(0xFFE53935);
  static const textDark = Color(0xFF2B2B3C);
  static const textMuted = Color(0xFF8A8A9E);
  static const card = Colors.white;

  static const iconBoxBg = Color(0xFFE8E9ED); // kotak ikon abu muda
  static const iconBoxFg = Color(0xFF1C2D4E); // ikon navy gelap

  // Gradient header utama halaman (navy gelap -> biru, flat, tanpa blob
  // cahaya) -- persis tema halaman "Hasil Latihan".
  static const pageHeaderGradient = LinearGradient(
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
    colors: [Color(0xFF1C2D4E), Color(0xFF3D5C96)],
  );
}

// =====================================================================
// MODEL RINGAN untuk baris hasil kuis, dibaca langsung dari dokumen
// 'hasik_kuis' (field-nya sudah pasti sesuai StudentQuizService Anda).
// =====================================================================
class QuizResultRow {
  final String id;
  final String studentId;
  final String studentName;
  final DateTime? startedAt;
  final DateTime? finishedAt;
  final num rawScore; // nilai_awal
  final num totalPoints; // total_nilai
  final num finalScore; // nilai_akhir
  final bool isLate; // terlambat
  final String status; // 'in_progress' | 'selesai'

  QuizResultRow({
    required this.id,
    required this.studentId,
    required this.studentName,
    required this.startedAt,
    required this.finishedAt,
    required this.rawScore,
    required this.totalPoints,
    required this.finalScore,
    required this.isLate,
    required this.status,
  });

  bool get isDone => status != 'in_progress';

  double get percentScore =>
      totalPoints <= 0 ? 0 : (finalScore / totalPoints * 100).clamp(0, 100);

  Duration? get duration => (startedAt != null && finishedAt != null)
      ? finishedAt!.difference(startedAt!)
      : null;

  factory QuizResultRow.fromDoc(QueryDocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    DateTime? toDate(dynamic v) => v is Timestamp ? v.toDate() : null;
    return QuizResultRow(
      id: doc.id,
      studentId: (d['id_siswa'] as String?) ?? '',
      studentName: (d['nama_siswa'] as String?) ?? 'Tanpa nama',
      startedAt: toDate(d['waktu_mulai']),
      finishedAt: toDate(d['waktu_selesai']),
      rawScore: (d['nilai_awal'] as num?) ?? 0,
      totalPoints: (d['total_nilai'] as num?) ?? 0,
      finalScore: (d['nilai_akhir'] as num?) ?? 0,
      isLate: (d['terlambat'] as bool?) ?? false,
      status: (d['status'] as String?) ?? 'in_progress',
    );
  }
}

enum _ResultFilter { semua, selesai, proses, telat }

extension _ResultFilterLabel on _ResultFilter {
  String get label => switch (this) {
    _ResultFilter.semua => 'Semua',
    _ResultFilter.selesai => 'Selesai',
    _ResultFilter.proses => 'Sedang Proses',
    _ResultFilter.telat => 'Telat',
  };
}

// =====================================================================
// SERVICE: query hasil kuis untuk guru
// =====================================================================
class TeacherResultService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  CollectionReference get _quizzes => _db.collection('kuis');
  CollectionReference get _hasil => _db.collection('hasik_kuis');

  /// Semua kuis (ubah query ini kalau Anda ingin filter hanya kuis
  /// milik guru yang sedang login, misal .where('id_guru', isEqualTo: uid)
  /// -- sesuaikan nama field dengan yang dipakai saat kuis dibuat).
  Stream<List<QuizModel>> myQuizzesStream() {
    return _quizzes.snapshots().map((s) {
      final list = s.docs.map((d) => QuizModel.fromDoc(d)).toList();
      list.sort((a, b) => b.deadlineAt.compareTo(a.deadlineAt));
      return list;
    });
  }

  /// Semua hasil pengerjaan untuk satu kuis tertentu.
  /// Butuh composite index (id_kuis) -- Firestore akan kasih link
  /// pembuatan index otomatis di console/log kalau belum ada.
  Stream<List<QuizResultRow>> resultsStream(String quizId) {
    return _hasil.where('id_kuis', isEqualTo: quizId).snapshots().map((s) {
      final list = s.docs.map((d) => QuizResultRow.fromDoc(d)).toList();
      list.sort((a, b) {
        if (a.isDone != b.isDone) return a.isDone ? -1 : 1;
        return b.finalScore.compareTo(a.finalScore);
      });
      return list;
    });
  }

  /// Hitung jumlah peserta pakai aggregate query (count()) -- jauh lebih
  /// ringan daripada download semua dokumen cuma untuk tahu jumlahnya.
  Future<int> participantCount(String quizId) async {
    try {
      final agg = await _hasil
          .where('id_kuis', isEqualTo: quizId)
          .count()
          .get();
      return agg.count ?? 0;
    } catch (_) {
      return 0;
    }
  }

  /// Hapus satu dokumen hasil kuis (satu baris/satu siswa).
  Future<void> deleteResult(String resultId) async {
    await _hasil.doc(resultId).delete();
  }

  /// Hapus semua dokumen hasil untuk satu kuis sekaligus -- berguna untuk
  /// bersih-bersih data uji coba / data yang salah input, supaya koleksi
  /// 'hasik_kuis' di Firestore tidak menumpuk terus.
  /// Dipecah per 450 dokumen per batch (limit Firestore adalah 500 per batch).
  Future<void> deleteAllResults(String quizId) async {
    final snap = await _hasil.where('id_kuis', isEqualTo: quizId).get();
    final docs = snap.docs;
    for (var i = 0; i < docs.length; i += 450) {
      final batch = _db.batch();
      for (final d in docs.skip(i).take(450)) {
        batch.delete(d.reference);
      }
      await batch.commit();
    }
  }
}

// =====================================================================
// EKSPOR PDF: bikin laporan hasil kuis (ringkasan + tabel per siswa)
// lalu buka dialog preview/print/share bawaan dari package `printing`.
// Butuh dependency di pubspec.yaml:
//   pdf: ^3.10.7
//   printing: ^5.12.0
// (jalankan: flutter pub add pdf printing)
// =====================================================================
pw.Widget _pdfStat(String label, String value) {
  return pw.Column(
    crossAxisAlignment: pw.CrossAxisAlignment.center,
    children: [
      pw.Text(
        value,
        style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
      ),
      pw.SizedBox(height: 2),
      pw.Text(
        label,
        style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
      ),
    ],
  );
}

Future<void> _exportResultsToPdf({
  required QuizModel quiz,
  required List<QuizResultRow> results,
  String? filterLabel,
}) async {
  final doc = pw.Document();
  final dfExport = DateFormat('dd MMMM yyyy, HH:mm');
  final dfShort = DateFormat('dd/MM/yy HH:mm');
  final now = DateTime.now();

  final done = results.where((r) => r.isDone).toList();
  final late = done.where((r) => r.isLate).toList();
  final avg = done.isEmpty
      ? 0.0
      : done.map((r) => r.percentScore).reduce((a, b) => a + b) / done.length;

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(28),
      header: (ctx) => pw.Column(
        crossAxisAlignment: pw.CrossAxisAlignment.start,
        children: [
          pw.Text(
            'Laporan Hasil Kuis',
            style: pw.TextStyle(fontSize: 20, fontWeight: pw.FontWeight.bold),
          ),
          pw.SizedBox(height: 4),
          pw.Text(
            quiz.title,
            style: pw.TextStyle(
              fontSize: 14,
              color: PdfColors.blue800,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.SizedBox(height: 2),
          pw.Text(
            'Diekspor: ${dfExport.format(now)}'
            '${filterLabel != null ? '  •  Filter: $filterLabel' : ''}',
            style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
          ),
          pw.SizedBox(height: 10),
          pw.Divider(color: PdfColors.grey400),
        ],
      ),
      footer: (ctx) => pw.Align(
        alignment: pw.Alignment.centerRight,
        child: pw.Text(
          'Halaman ${ctx.pageNumber} dari ${ctx.pagesCount}',
          style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
        ),
      ),
      build: (ctx) => [
        pw.Container(
          padding: const pw.EdgeInsets.symmetric(vertical: 12),
          decoration: pw.BoxDecoration(
            color: PdfColors.blue50,
            borderRadius: pw.BorderRadius.circular(10),
          ),
          child: pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceAround,
            children: [
              _pdfStat('Total Peserta', '${results.length}'),
              _pdfStat('Selesai', '${done.length}'),
              _pdfStat('Terlambat', '${late.length}'),
              _pdfStat('Rata-rata', avg.toStringAsFixed(1)),
            ],
          ),
        ),
        pw.SizedBox(height: 18),
        pw.TableHelper.fromTextArray(
          headerStyle: pw.TextStyle(
            fontWeight: pw.FontWeight.bold,
            color: PdfColors.white,
            fontSize: 10,
          ),
          headerDecoration: const pw.BoxDecoration(color: PdfColors.blue700),
          cellStyle: const pw.TextStyle(fontSize: 9.5),
          cellAlignment: pw.Alignment.centerLeft,
          cellPadding: const pw.EdgeInsets.symmetric(
            horizontal: 6,
            vertical: 7,
          ),
          rowDecoration: const pw.BoxDecoration(
            border: pw.Border(
              bottom: pw.BorderSide(color: PdfColors.grey300, width: 0.5),
            ),
          ),
          columnWidths: const {
            0: pw.FlexColumnWidth(0.5),
            1: pw.FlexColumnWidth(2.4),
            2: pw.FlexColumnWidth(1.3),
            3: pw.FlexColumnWidth(1.6),
            4: pw.FlexColumnWidth(1.3),
          },
          headers: const ['No', 'Nama Siswa', 'Status', 'Selesai', 'Nilai'],
          data: List.generate(results.length, (i) {
            final r = results[i];
            final status = !r.isDone
                ? 'Proses'
                : (r.isLate ? 'Telat' : 'Selesai');
            final finishedStr = r.finishedAt != null
                ? dfShort.format(r.finishedAt!)
                : '-';
            final nilai = r.isDone
                ? '${r.finalScore.toStringAsFixed(1)}/${r.totalPoints}'
                : '-';
            return ['${i + 1}', r.studentName, status, finishedStr, nilai];
          }),
        ),
      ],
    ),
  );

  // layoutPdf membuka dialog preview bawaan sistem; dari situ pengguna
  // (guru) bisa langsung print, simpan ke perangkat, atau bagikan filenya.
  await Printing.layoutPdf(
    onLayout: (format) async => doc.save(),
    name: 'hasil_${quiz.title}.pdf',
  );
}

// =====================================================================
// WIDGET BANTU: efek "tekan" (scale) supaya kartu terasa interaktif
// =====================================================================
class _Pressable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final BorderRadius borderRadius;

  const _Pressable({
    required this.child,
    required this.borderRadius,
    this.onTap,
  });

  @override
  State<_Pressable> createState() => _PressableState();
}

class _PressableState extends State<_Pressable> {
  double _scale = 1;

  void _set(double v) => setState(() => _scale = v);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _set(0.97),
      onTapUp: (_) => _set(1),
      onTapCancel: () => _set(1),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _scale,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOut,
        child: Material(
          color: Colors.transparent,
          borderRadius: widget.borderRadius,
          clipBehavior: Clip.antiAlias,
          child: widget.child,
        ),
      ),
    );
  }
}

// =====================================================================
// WIDGET BANTU: entrance animation (fade + slide) yang di-stagger
// berdasarkan index, dipakai untuk daftar kartu supaya terasa hidup.
// =====================================================================
class _FadeSlideIn extends StatelessWidget {
  final int index;
  final Widget child;

  const _FadeSlideIn({super.key, required this.index, required this.child});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 320 + (index.clamp(0, 8) * 40)),
      curve: Curves.easeOutCubic,
      builder: (context, value, child) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, (1 - value) * 18),
            child: child,
          ),
        );
      },
      child: child,
    );
  }
}

// =====================================================================
// WIDGET BANTU: shimmer skeleton ringan (tanpa package tambahan)
// =====================================================================
class _Shimmer extends StatefulWidget {
  final double height;
  final double? width;
  final BorderRadius borderRadius;

  const _Shimmer({
    required this.height,
    this.width,
    this.borderRadius = const BorderRadius.all(Radius.circular(12)),
  });

  @override
  State<_Shimmer> createState() => _ShimmerState();
}

class _ShimmerState extends State<_Shimmer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c;

  @override
  void initState() {
    super.initState();
    _c = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) {
        return Container(
          width: widget.width,
          height: widget.height,
          decoration: BoxDecoration(
            color: Color.lerp(
              const Color(0xFFE7EAF7),
              const Color(0xFFF3F4FB),
              _c.value,
            ),
            borderRadius: widget.borderRadius,
          ),
        );
      },
    );
  }
}

class _SkeletonList extends StatelessWidget {
  const _SkeletonList();

  @override
  Widget build(BuildContext context) {
    return ListView.builder(
      padding: const EdgeInsets.all(15),
      itemCount: 5,
      itemBuilder: (context, i) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Row(
            children: [
              const _Shimmer(
                height: 44,
                width: 44,
                borderRadius: BorderRadius.all(Radius.circular(22)),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: const [
                    _Shimmer(height: 14, width: 160),
                    SizedBox(height: 8),
                    _Shimmer(height: 12, width: 100),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// =====================================================================
// WIDGET BANTU: tombol icon bulat di header (back / aksi kanan)
// =====================================================================
class _HeaderIconButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;
  final bool filled;

  const _HeaderIconButton({
    required this.icon,
    this.onTap,
    this.filled = false,
  });

  @override
  Widget build(BuildContext context) {
    return _Pressable(
      borderRadius: BorderRadius.circular(14),
      onTap: onTap,
      child: Container(
        width: 40,
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: filled ? Colors.white : Colors.white.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Icon(
          icon,
          size: 20,
          color: filled ? _HPalette.primaryDeep : Colors.white,
        ),
      ),
    );
  }
}

// =====================================================================
// UI: Header halaman "Hasil Kuis", disamakan dengan tema "Hasil Latihan":
// navy gelap -> biru, rounded di bagian bawah, dan card statistik
// "Total Latihan" MENYATU di dalam header (bukan "mengambang" keluar).
//
// PENTING soal kenapa desain ini yang dipilih (bukan trik overlap/translate
// seperti sebelumnya): kalau card dibuat "keluar" dari batas bawah header
// (baik lewat Positioned negatif maupun Transform.translate ke atas),
// separuh card bisa jatuh di luar background navy -- karena card ini
// semi-transparan (`Colors.white.withValues(alpha: 0.14)`), warnanya jadi
// beda saat di atas navy vs di atas krem, dan itu yang kelihatan seperti
// "terpotong". Solusi paling aman: card jadi child BIASA di dalam Column
// header, jadi dijamin selalu berada di atas background navy yang sama.
// =====================================================================
class _HasilLatihanHeader extends StatelessWidget {
  final int totalLatihan;

  const _HasilLatihanHeader({required this.totalLatihan});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.fromLTRB(
        20,
        MediaQuery.of(context).padding.top + 12,
        20,
        26,
      ),
      decoration: const BoxDecoration(
        gradient: _HPalette.pageHeaderGradient,
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _HeaderIconButton(
                icon: Icons.arrow_back_ios_new_rounded,
                onTap: () => Navigator.maybePop(context),
              ),
              _HeaderIconButton(
                icon: Icons.bar_chart_rounded,
                filled: true,
                onTap: () {},
              ),
            ],
          ),
          const SizedBox(height: 22),
          const Text(
            'Hasil Kuis',
            style: TextStyle(
              color: Colors.white,
              fontSize: 26,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Lihat hasil Kuis yang dikerjakan siswa Anda.',
            style: TextStyle(color: Colors.white70, fontSize: 13.5),
          ),
          const SizedBox(height: 18),
          _TotalLatihanCard(totalLatihan: totalLatihan),
        ],
      ),
    );
  }
}

// =====================================================================
// UI: Kartu statistik "Total Latihan" -- child biasa di dalam header,
// selalu berada di atas background navy (lihat catatan di atas).
// =====================================================================
class _TotalLatihanCard extends StatelessWidget {
  final int totalLatihan;

  const _TotalLatihanCard({required this.totalLatihan});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
      ),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.assignment_outlined,
              color: Colors.white,
              size: 18,
            ),
          ),
          const SizedBox(width: 12),
          const Text(
            'Total Kuis',
            style: TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w500,
            ),
          ),
          const Spacer(),
          Text(
            '$totalLatihan',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}

// =====================================================================
// UI: Daftar Kuis -> pilih kuis untuk lihat hasilnya
// =====================================================================
class HasilKuisPage extends StatefulWidget {
  const HasilKuisPage({super.key});

  @override
  State<HasilKuisPage> createState() => _HasilKuisPageState();
}

class _HasilKuisPageState extends State<HasilKuisPage> {
  final _service = TeacherResultService();
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _HPalette.bg,
      body: StreamBuilder<List<QuizModel>>(
        stream: _service.myQuizzesStream(),
        builder: (context, snapshot) {
          final quizzes = snapshot.data ?? const <QuizModel>[];

          return Column(
            children: [
              _HasilLatihanHeader(totalLatihan: quizzes.length),
              const SizedBox(height: 16),
              Padding(
                padding: const EdgeInsets.fromLTRB(15, 0, 15, 4),
                child: _SearchField(
                  controller: _searchCtrl,
                  onChanged: (v) =>
                      setState(() => _query = v.trim().toLowerCase()),
                ),
              ),
              const SizedBox(height: 10),
              Expanded(child: _buildBody(context, snapshot, quizzes)),
            ],
          );
        },
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    AsyncSnapshot<List<QuizModel>> snapshot,
    List<QuizModel> quizzes,
  ) {
    if (snapshot.hasError) {
      return _ErrorState(message: '${snapshot.error}');
    }
    if (!snapshot.hasData) {
      return const _SkeletonList();
    }
    if (quizzes.isEmpty) {
      return const _EmptyState(
        icon: Icons.quiz_outlined,
        message: 'Belum ada kuis yang dibuat',
      );
    }

    final filtered = _query.isEmpty
        ? quizzes
        : quizzes.where((q) => q.title.toLowerCase().contains(_query)).toList();

    if (filtered.isEmpty) {
      return const _EmptyState(
        icon: Icons.search_off,
        message: 'Kuis tidak ditemukan',
      );
    }

    final width = MediaQuery.of(context).size.width;
    final crossAxisCount = width >= 900 ? 3 : (width >= 600 ? 2 : 1);

    if (crossAxisCount == 1) {
      return ListView.separated(
        padding: const EdgeInsets.fromLTRB(15, 0, 15, 15),
        itemCount: filtered.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, i) => _FadeSlideIn(
          index: i,
          child: _QuizCard(quiz: filtered[i], service: _service),
        ),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(15, 0, 15, 15),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 2.6,
      ),
      itemCount: filtered.length,
      itemBuilder: (context, i) => _FadeSlideIn(
        index: i,
        child: _QuizCard(quiz: filtered[i], service: _service),
      ),
    );
  }
}

// =====================================================================
// UI: search bar "Cari latihan..." di bawah header, senada dengan
// halaman Hasil Latihan.
// =====================================================================
class _SearchField extends StatelessWidget {
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  const _SearchField({required this.controller, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: TextField(
        controller: controller,
        onChanged: onChanged,
        style: const TextStyle(fontSize: 14, color: _HPalette.textDark),
        decoration: InputDecoration(
          hintText: 'Cari Kuis...',
          hintStyle: const TextStyle(color: _HPalette.textMuted, fontSize: 14),
          prefixIcon: const Icon(
            Icons.search_rounded,
            color: _HPalette.textMuted,
            size: 22,
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 14),
        ),
      ),
    );
  }
}

class _QuizCard extends StatelessWidget {
  final QuizModel quiz;
  final TeacherResultService service;

  const _QuizCard({required this.quiz, required this.service});

  @override
  Widget build(BuildContext context) {
    final df = DateFormat('dd MMM yyyy, HH:mm');
    final isClosed = quiz.isClosed;

    return _Pressable(
      borderRadius: BorderRadius.circular(18),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => QuizResultDetailPage(quiz: quiz, service: service),
          ),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: _HPalette.card,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 12,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                color: _HPalette.iconBoxBg,
                borderRadius: BorderRadius.circular(14),
              ),
              child: const Icon(
                Icons.bar_chart_rounded,
                color: _HPalette.iconBoxFg,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    quiz.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: _HPalette.textDark,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      _MiniChip(
                        icon: Icons.help_outline,
                        label: '${quiz.questionCount} Soal',
                      ),
                      _MiniChip(
                        icon: isClosed
                            ? Icons.lock_clock
                            : Icons.event_available,
                        label: df.format(quiz.deadlineAt),
                        color: isClosed ? _HPalette.danger : _HPalette.primary,
                      ),
                      FutureBuilder<int>(
                        future: service.participantCount(quiz.id),
                        builder: (context, snap) {
                          if (!snap.hasData) {
                            return const SizedBox.shrink();
                          }
                          return _MiniChip(
                            icon: Icons.people_alt_outlined,
                            label: '${snap.data} Peserta',
                            color: _HPalette.success,
                          );
                        },
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: _HPalette.textMuted),
          ],
        ),
      ),
    );
  }
}

class _MiniChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color? color;

  const _MiniChip({required this.icon, required this.label, this.color});

  @override
  Widget build(BuildContext context) {
    final c = color ?? _HPalette.textMuted;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: c.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: c),
          const SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 11.5,
              color: c,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

// =====================================================================
// UI: Detail hasil kuis untuk satu kuis (per siswa)
// =====================================================================
class QuizResultDetailPage extends StatefulWidget {
  final QuizModel quiz;
  final TeacherResultService service;

  const QuizResultDetailPage({
    super.key,
    required this.quiz,
    required this.service,
  });

  @override
  State<QuizResultDetailPage> createState() => _QuizResultDetailPageState();
}

class _QuizResultDetailPageState extends State<QuizResultDetailPage> {
  _ResultFilter _filter = _ResultFilter.semua;

  // Cache data terakhir dari stream supaya bisa dipakai tombol ekspor
  // tanpa perlu query ulang.
  List<QuizResultRow> _cachedAll = [];
  List<QuizResultRow> _cachedFiltered = [];
  bool _exporting = false;
  bool _deleting = false;

  bool get _hasActiveFilter => _filter != _ResultFilter.semua;

  Future<void> _onExportPdf({required bool useFiltered}) async {
    final data = useFiltered ? _cachedFiltered : _cachedAll;
    if (data.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tidak ada data untuk diekspor')),
      );
      return;
    }
    setState(() => _exporting = true);
    try {
      await _exportResultsToPdf(
        quiz: widget.quiz,
        results: data,
        filterLabel: useFiltered && _hasActiveFilter ? _filter.label : null,
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Gagal membuat PDF: $e')));
      }
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  /// Konfirmasi lalu hapus satu baris hasil kuis milik seorang siswa.
  Future<void> _deleteSingleResult(QuizResultRow row) async {
    try {
      await widget.service.deleteResult(row.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Data "${row.studentName}" dihapus')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Gagal menghapus: $e')));
      }
    }
  }

  /// Konfirmasi lalu hapus SEMUA hasil kuis ini -- dipakai untuk bersih-bersih
  /// data uji coba supaya koleksi Firestore tidak terus menumpuk.
  Future<void> _onDeleteAllResults() async {
    if (_cachedAll.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Belum ada data untuk dihapus')),
      );
      return;
    }
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Hapus semua hasil kuis ini?'),
        content: Text(
          'Semua data pengerjaan (${_cachedAll.length} peserta) untuk '
          '"${widget.quiz.title}" akan dihapus permanen dari Firebase. '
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
              'Hapus Semua',
              style: TextStyle(
                color: _HPalette.danger,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    setState(() => _deleting = true);
    try {
      await widget.service.deleteAllResults(widget.quiz.id);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Semua hasil berhasil dihapus')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Gagal menghapus: $e')));
      }
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  List<QuizResultRow> _applyFilters(List<QuizResultRow> all) {
    return all.where((r) {
      return switch (_filter) {
        _ResultFilter.semua => true,
        _ResultFilter.selesai => r.isDone && !r.isLate,
        _ResultFilter.proses => !r.isDone,
        _ResultFilter.telat => r.isDone && r.isLate,
      };
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _HPalette.bg,
      appBar: AppBar(
        backgroundColor: _HPalette.primaryDeep,
        foregroundColor: Colors.white,
        title: Text(widget.quiz.title, overflow: TextOverflow.ellipsis),
        actions: [
          if (_exporting || _deleting)
            const Padding(
              padding: EdgeInsets.only(right: 16),
              child: Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: Colors.white,
                  ),
                ),
              ),
            )
          else
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert),
              tooltip: 'Opsi lainnya',
              onSelected: (v) {
                if (v == 'delete_all') {
                  _onDeleteAllResults();
                } else {
                  _onExportPdf(useFiltered: v == 'filtered');
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'all',
                  child: Row(
                    children: [
                      Icon(Icons.picture_as_pdf, size: 18),
                      SizedBox(width: 10),
                      Text('Ekspor semua peserta'),
                    ],
                  ),
                ),
                PopupMenuItem(
                  value: 'filtered',
                  enabled: _hasActiveFilter,
                  child: Row(
                    children: [
                      const Icon(Icons.filter_alt_outlined, size: 18),
                      const SizedBox(width: 10),
                      Text(
                        _hasActiveFilter
                            ? 'Ekspor tampilan terfilter'
                            : 'Ekspor terfilter (tidak ada filter aktif)',
                      ),
                    ],
                  ),
                ),
                const PopupMenuDivider(),
                const PopupMenuItem(
                  value: 'delete_all',
                  child: Row(
                    children: [
                      Icon(
                        Icons.delete_sweep_outlined,
                        size: 18,
                        color: _HPalette.danger,
                      ),
                      SizedBox(width: 10),
                      Text(
                        'Hapus semua hasil',
                        style: TextStyle(color: _HPalette.danger),
                      ),
                    ],
                  ),
                ),
              ],
            ),
        ],
      ),
      body: StreamBuilder<List<QuizResultRow>>(
        stream: widget.service.resultsStream(widget.quiz.id),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return _ErrorState(message: '${snapshot.error}');
          }
          if (!snapshot.hasData) {
            return Column(
              children: [
                const _StatsShimmer(),
                Expanded(child: const _SkeletonList()),
              ],
            );
          }

          final all = snapshot.data!;
          if (all.isEmpty) {
            return const _EmptyState(
              icon: Icons.people_outline,
              message: 'Belum ada siswa yang mengerjakan kuis ini',
            );
          }

          final done = all.where((r) => r.isDone).toList();
          final avg = done.isEmpty
              ? 0.0
              : done.map((r) => r.percentScore).reduce((a, b) => a + b) /
                    done.length;
          final results = _applyFilters(all);

          // Simpan cache tanpa setState -- tidak perlu rebuild tambahan,
          // cukup dipakai saat tombol ekspor ditekan nanti.
          _cachedAll = all;
          _cachedFiltered = results;

          return Column(
            children: [
              _SummaryHeader(
                totalPeserta: all.length,
                selesai: done.length,
                rataRata: avg,
                results: all,
              ),
              _FilterBar(
                current: _filter,
                onChanged: (f) => setState(() => _filter = f),
              ),
              Expanded(
                child: results.isEmpty
                    ? const _EmptyState(
                        icon: Icons.search_off,
                        message: 'Tidak ada siswa yang cocok dengan filter',
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(15, 6, 15, 20),
                        itemCount: results.length,
                        itemBuilder: (context, i) => _FadeSlideIn(
                          key: ValueKey(results[i].id),
                          index: i,
                          child: _ResultCard(
                            row: results[i],
                            onDelete: () => _deleteSingleResult(results[i]),
                          ),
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

class _StatsShimmer extends StatelessWidget {
  const _StatsShimmer();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(15),
      child: const _Shimmer(height: 92),
    );
  }
}

class _AnimatedNumber extends StatelessWidget {
  final double value;
  final int decimals;
  final TextStyle style;

  const _AnimatedNumber({
    required this.value,
    required this.style,
    this.decimals = 0,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value),
      duration: const Duration(milliseconds: 700),
      curve: Curves.easeOutCubic,
      builder: (context, v, _) =>
          Text(v.toStringAsFixed(decimals), style: style),
    );
  }
}

class _SummaryHeader extends StatelessWidget {
  final int totalPeserta;
  final int selesai;
  final double rataRata;
  final List<QuizResultRow> results;

  const _SummaryHeader({
    required this.totalPeserta,
    required this.selesai,
    required this.rataRata,
    required this.results,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(15, 15, 15, 0),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: _HPalette.pageHeaderGradient,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: _HPalette.primaryDeep.withValues(alpha: 0.25),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _statItem('Peserta', '$totalPeserta'),
              _statItem('Selesai', '$selesai'),
              _statItemAnimated('Rata-rata', rataRata),
            ],
          ),
          const SizedBox(height: 16),
          _ScoreDistribution(results: results),
        ],
      ),
    );
  }

  Widget _statItem(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: Colors.white70),
        ),
      ],
    );
  }

  Widget _statItemAnimated(String label, double value) {
    return Column(
      children: [
        _AnimatedNumber(
          value: value,
          decimals: 1,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 12, color: Colors.white70),
        ),
      ],
    );
  }
}

/// Mini bar-chart distribusi nilai (0-20, 21-40, ... 81-100) dibuat murni
/// dari widget dasar Flutter (Row + FractionallySizedBox) supaya tetap
/// ringan tanpa perlu library chart eksternal.
class _ScoreDistribution extends StatelessWidget {
  final List<QuizResultRow> results;

  const _ScoreDistribution({required this.results});

  @override
  Widget build(BuildContext context) {
    final done = results.where((r) => r.isDone).toList();
    if (done.isEmpty) {
      return const SizedBox.shrink();
    }
    final buckets = List<int>.filled(5, 0); // 0-20,21-40,41-60,61-80,81-100
    for (final r in done) {
      final idx = (r.percentScore / 20.01).floor().clamp(0, 4);
      buckets[idx]++;
    }
    final maxCount = buckets.reduce((a, b) => a > b ? a : b).clamp(1, 999999);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: List.generate(5, (i) {
        final heightFactor = buckets[i] / maxCount;
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Column(
              children: [
                Text(
                  '${buckets[i]}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: heightFactor),
                  duration: const Duration(milliseconds: 600),
                  curve: Curves.easeOutCubic,
                  builder: (context, v, _) => Container(
                    height: 6 + (v * 34),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(6),
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${i * 20}-${i * 20 + 20}',
                  style: const TextStyle(color: Colors.white60, fontSize: 9),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }
}

class _FilterBar extends StatelessWidget {
  final _ResultFilter current;
  final ValueChanged<_ResultFilter> onChanged;

  const _FilterBar({required this.current, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(15, 14, 15, 6),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _chip('Semua', _ResultFilter.semua, Icons.list_alt),
            _chip('Selesai', _ResultFilter.selesai, Icons.check_circle_outline),
            _chip('Proses', _ResultFilter.proses, Icons.hourglass_top),
            _chip('Telat', _ResultFilter.telat, Icons.warning_amber_rounded),
          ],
        ),
      ),
    );
  }

  Widget _chip(String label, _ResultFilter value, IconData icon) {
    final selected = current == value;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        selected: selected,
        onSelected: (_) => onChanged(value),
        avatar: Icon(
          icon,
          size: 16,
          color: selected ? Colors.white : _HPalette.textMuted,
        ),
        label: Text(label),
        labelStyle: TextStyle(
          color: selected ? Colors.white : _HPalette.textDark,
          fontWeight: FontWeight.w600,
          fontSize: 12.5,
        ),
        selectedColor: _HPalette.primaryDeep,
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(
            color: selected ? _HPalette.primaryDeep : Colors.grey.shade300,
          ),
        ),
        showCheckmark: false,
      ),
    );
  }
}

class _ResultCard extends StatelessWidget {
  final QuizResultRow row;
  final VoidCallback? onDelete;

  const _ResultCard({required this.row, this.onDelete});

  Future<bool> _confirmDelete(BuildContext context) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Hapus data ini?'),
        content: Text(
          'Hasil kuis milik "${row.studentName}" akan dihapus permanen '
          'dari Firebase. Tindakan ini tidak bisa dibatalkan.',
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
                color: _HPalette.danger,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
    return confirm ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final df = DateFormat('dd MMM, HH:mm');
    final statusColor = !row.isDone
        ? _HPalette.warning
        : (row.isLate ? _HPalette.danger : _HPalette.success);
    final statusText = !row.isDone
        ? 'Sedang mengerjakan'
        : (row.isLate ? 'Selesai (Telat)' : 'Selesai');

    final card = _Pressable(
      borderRadius: BorderRadius.circular(16),
      onTap: () => _showDetailSheet(context),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            CircleAvatar(
              backgroundColor: statusColor,
              child: Text(
                row.studentName.isNotEmpty
                    ? row.studentName[0].toUpperCase()
                    : '?',
                style: const TextStyle(color: Colors.white),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    row.studentName,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: _HPalette.textDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Row(
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: statusColor,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        statusText,
                        style: TextStyle(
                          color: statusColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  if (row.finishedAt != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        'Selesai: ${df.format(row.finishedAt!)}',
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: _HPalette.textMuted,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (row.isDone) ...[
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '${row.finalScore.toStringAsFixed(1)}/${row.totalPoints}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                      color: _HPalette.textDark,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${row.percentScore.toStringAsFixed(0)}%',
                    style: TextStyle(
                      fontSize: 11,
                      color: statusColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right, color: _HPalette.textMuted),
            ],
          ],
        ),
      ),
    );

    if (onDelete == null) return card;

    return Dismissible(
      key: ValueKey('dismiss_${row.id}'),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) => _confirmDelete(context),
      onDismissed: (_) => onDelete!(),
      background: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 22),
        alignment: Alignment.centerRight,
        decoration: BoxDecoration(
          color: _HPalette.danger,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Icon(Icons.delete_outline, color: Colors.white),
      ),
      child: card,
    );
  }

  void _showDetailSheet(BuildContext context) {
    final df = DateFormat('dd MMM yyyy, HH:mm');
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 2, sigmaY: 2),
        child: Container(
          padding: const EdgeInsets.all(22),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 18),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade300,
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              Text(
                row.studentName,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: _HPalette.textDark,
                ),
              ),
              const SizedBox(height: 16),
              _detailRow(
                Icons.play_circle_outline,
                'Mulai',
                row.startedAt != null ? df.format(row.startedAt!) : '-',
              ),
              _detailRow(
                Icons.flag_outlined,
                'Selesai',
                row.finishedAt != null ? df.format(row.finishedAt!) : '-',
              ),
              _detailRow(
                Icons.timelapse,
                'Durasi pengerjaan',
                row.duration != null ? '${row.duration!.inMinutes} menit' : '-',
              ),
              _detailRow(
                Icons.score_outlined,
                'Nilai',
                row.isDone
                    ? '${row.finalScore.toStringAsFixed(1)} / ${row.totalPoints} (${row.percentScore.toStringAsFixed(0)}%)'
                    : 'Belum dinilai',
              ),
              if (row.isLate)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: _MiniChip(
                    icon: Icons.warning_amber_rounded,
                    label: 'Terlambat mengumpulkan',
                    color: _HPalette.danger,
                  ),
                ),
              if (onDelete != null) ...[
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: _HPalette.danger,
                      side: const BorderSide(color: _HPalette.danger),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('Hapus Data Ini'),
                    onPressed: () async {
                      final ok = await _confirmDelete(ctx);
                      if (ok && ctx.mounted) {
                        Navigator.pop(ctx);
                        onDelete!();
                      }
                    },
                  ),
                ),
              ],
              const SizedBox(height: 10),
            ],
          ),
        ),
      ),
    );
  }

  Widget _detailRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 18, color: _HPalette.primaryDeep),
          const SizedBox(width: 10),
          Text(
            label,
            style: const TextStyle(color: _HPalette.textMuted, fontSize: 13),
          ),
          const Spacer(),
          Text(
            value,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: _HPalette.textDark,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }
}

// =====================================================================
// STATE KOSONG & ERROR yang lebih modern
// =====================================================================
class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String message;

  const _EmptyState({required this.icon, required this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 84,
              height: 84,
              decoration: BoxDecoration(
                color: _HPalette.primaryDeep.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 38, color: _HPalette.primaryDeep),
            ),
            const SizedBox(height: 18),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: _HPalette.textMuted,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;

  const _ErrorState({required this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 42, color: _HPalette.danger),
            const SizedBox(height: 14),
            Text(
              'Gagal memuat data:\n$message',
              textAlign: TextAlign.center,
              style: const TextStyle(color: _HPalette.danger),
            ),
          ],
        ),
      ),
    );
  }
}
