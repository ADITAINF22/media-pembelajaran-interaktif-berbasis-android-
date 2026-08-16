import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';

// =====================================================================
// DESAIN: palet warna & helper tampilan terpusat, diselaraskan dengan
// KelolaLatihanPage supaya konsisten di seluruh aplikasi.
// Tidak ada perubahan logic/CRUD, murni redesign UI.
// =====================================================================
class _Palette {
  static const primary = Color(0xFF4B6EFF);
  static const accent = Color(0xFF7C5CFF);
  // Warna khusus header: oren tua.
  static const headerOrangeDark = Color(0xFFB5461C);
  static const headerOrangeDeep = Color(0xFF7A2E0F);
  static const bg = Color(0xffF7F8FC);
  static const cardBg = Colors.white;
  static const border = Color(0xFFE7E9F3);
  static const success = Color(0xFF17B978);
  static const warning = Color(0xFFF6A609);
  static const danger = Color(0xFFE85B6C);
  static const neutral = Color(0xFF8A8FA3);
  static const textDark = Color(0xFF1A1C2E);
  static const textMuted = Color(0xFF8A8FA3);
}

class _StatusStyle {
  final Color color;
  final Color bg;
  final IconData icon;
  final String label;
  const _StatusStyle(this.color, this.bg, this.icon, this.label);
}

_StatusStyle _statusStyleFor(String status) {
  switch (status) {
    case 'published':
      return _StatusStyle(
        _Palette.success,
        _Palette.success.withValues(alpha: 0.12),
        Icons.check_circle_rounded,
        'Published',
      );
    case 'closed':
      return _StatusStyle(
        _Palette.neutral,
        _Palette.neutral.withValues(alpha: 0.12),
        Icons.lock_rounded,
        'Closed',
      );
    default:
      return _StatusStyle(
        _Palette.warning,
        _Palette.warning.withValues(alpha: 0.14),
        Icons.edit_note_rounded,
        'Draft',
      );
  }
}

class _StatusChip extends StatelessWidget {
  final String status;
  const _StatusChip({required this.status});

  @override
  Widget build(BuildContext context) {
    final s = _statusStyleFor(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: s.bg,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(s.icon, size: 13, color: s.color),
          const SizedBox(width: 4),
          Text(
            s.label,
            style: TextStyle(
              color: s.color,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

// =====================================================================
// MODELS & SERVICE (logic tidak diubah)
// =====================================================================
class QuizModel {
  final String id;
  final String title;
  final String description;
  final String teacherId;
  final String teacherName;
  final int durationMinutes;
  final DateTime publishAt;
  final DateTime deadlineAt;
  final DateTime closeAt;
  final int latePenaltyPercent;
  final String status;
  final int questionCount;
  final int totalPoints;
  final DateTime createdAt;

  QuizModel({
    required this.id,
    required this.title,
    required this.description,
    required this.teacherId,
    required this.teacherName,
    required this.durationMinutes,
    required this.publishAt,
    required this.deadlineAt,
    required this.closeAt,
    required this.latePenaltyPercent,
    required this.status,
    required this.questionCount,
    required this.totalPoints,
    required this.createdAt,
  });

  bool get isPublished => status == 'published';
  bool get isClosed => status == 'closed' || DateTime.now().isAfter(closeAt);

  static int _asInt(dynamic value, int fallback) {
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) return int.tryParse(value) ?? fallback;
    return fallback;
  }

  static DateTime _asDateTime(dynamic value, DateTime fallback) {
    if (value is Timestamp) return value.toDate();
    if (value is DateTime) return value;
    return fallback;
  }

  factory QuizModel.fromDoc(DocumentSnapshot doc) {
    final map = doc.data() as Map<String, dynamic>;
    final now = DateTime.now();
    return QuizModel(
      id: doc.id,
      title: map['judul_kuis'] ?? '',
      description: map['deskripsi'] ?? '',
      teacherId: map['id_guru'] ?? '',
      teacherName: map['nama_guru'] ?? '',
      durationMinutes: _asInt(map['durasi'], 30),
      publishAt: _asDateTime(map['tanggal_publish'], now),
      deadlineAt: _asDateTime(
        map['batas_waktu'],
        now.add(const Duration(days: 1)),
      ),
      closeAt: _asDateTime(
        map['tanggal_tutup'],
        now.add(const Duration(days: 2)),
      ),
      latePenaltyPercent: _asInt(map['tanggal_penalti'], 20),
      status: map['status'] ?? 'draft',
      questionCount: _asInt(map['jumlah_soal'], 0),
      totalPoints: _asInt(map['total_nilai'], 0),
      createdAt: _asDateTime(map['created_at'], now),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'judul_kuis': title,
      'deskripsi': description,
      'id_guru': teacherId,
      'nama_guru': teacherName,
      'durasi': durationMinutes,
      'tanggal_publish': Timestamp.fromDate(publishAt),
      'batas_waktu': Timestamp.fromDate(deadlineAt),
      'tanggal_tutup': Timestamp.fromDate(closeAt),
      'tanggal_penalti': latePenaltyPercent,
      'status': status,
      'jumlah_soal': questionCount,
      'total_nilai': totalPoints,
      'created_at': Timestamp.fromDate(createdAt),
    };
  }
}

class QuestionModel {
  final String id;
  final int order;
  final String questionText;
  final List<String> options;
  final int correctIndex;
  final int points;

  QuestionModel({
    required this.id,
    required this.order,
    required this.questionText,
    required this.options,
    required this.correctIndex,
    this.points = 10,
  });

  factory QuestionModel.fromMap(String id, Map<String, dynamic> map) {
    return QuestionModel(
      id: id,
      order: QuizModel._asInt(map['nomor_soal'], 0),
      questionText: map['pertanyaan'] ?? '',
      options: List<String>.from(map['pilihan'] ?? []),
      correctIndex: QuizModel._asInt(map['jawaban_benar'], 0),
      points: QuizModel._asInt(map['bobot_nilai'], 10),
    );
  }

  Map<String, dynamic> toMap(String quizId) {
    return {
      'id_kuis': quizId,
      'nomor_soal': order,
      'pertanyaan': questionText,
      'pilihan': options,
      'jawaban_benar': correctIndex,
      'bobot_nilai': points,
    };
  }
}

class SubmissionModel {
  final String id;
  final String studentId;
  final String studentName;
  final DateTime startedAt;
  final DateTime? submittedAt;
  final int rawScore;
  final int totalPoints;
  final bool isLate;
  final double finalScore;
  final String status;

  SubmissionModel({
    required this.id,
    required this.studentId,
    required this.studentName,
    required this.startedAt,
    this.submittedAt,
    required this.rawScore,
    required this.totalPoints,
    required this.isLate,
    required this.finalScore,
    required this.status,
  });

  factory SubmissionModel.fromDoc(DocumentSnapshot doc) {
    final map = doc.data() as Map<String, dynamic>;
    return SubmissionModel(
      id: doc.id,
      studentId: map['id_siswa'] ?? '',
      studentName: map['nama_siswa'] ?? '',
      startedAt: (map['waktu_mulai'] as Timestamp).toDate(),
      submittedAt: (map['waktu_selesai'] as Timestamp?)?.toDate(),
      rawScore: QuizModel._asInt(map['nilai_awal'], 0),
      totalPoints: QuizModel._asInt(map['total_nilai'], 0),
      isLate: map['terlambat'] ?? false,
      finalScore: ((map['nilai_akhir'] ?? 0) as num).toDouble(),
      status: (map['status'] as String?)?.isNotEmpty == true
          ? map['status']
          : 'in_progress',
    );
  }
}

class QuizService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  CollectionReference get _quizzes => _db.collection('kuis');
  CollectionReference get _soal => _db.collection('soal_kuis');

  Future<String> createQuiz({
    required String title,
    required String description,
    required String teacherId,
    required String teacherName,
    required int durationMinutes,
    required DateTime publishAt,
    required DateTime deadlineAt,
    required DateTime closeAt,
    required int latePenaltyPercent,
  }) async {
    final doc = await _quizzes.add({
      'judul_kuis': title,
      'deskripsi': description,
      'id_guru': teacherId,
      'nama_guru': teacherName,
      'durasi': durationMinutes,
      'tanggal_publish': Timestamp.fromDate(publishAt),
      'batas_waktu': Timestamp.fromDate(deadlineAt),
      'tanggal_tutup': Timestamp.fromDate(closeAt),
      'tanggal_penalti': latePenaltyPercent,
      'status': 'draft',
      'jumlah_soal': 0,
      'total_nilai': 0,
      'created_at': Timestamp.now(),
    });
    await doc.update({'id_kuis': doc.id});
    return doc.id;
  }

  Future<void> addQuestion(String quizId, QuestionModel q) async {
    final doc = await _soal.add(q.toMap(quizId));
    await doc.update({'id_soal': doc.id});
    await _recalculateQuizTotals(quizId);
  }

  Stream<List<QuizModel>> teacherQuizzesStream(String teacherId) {
    return _quizzes.where('id_guru', isEqualTo: teacherId).snapshots().map((s) {
      final list = s.docs.map((d) => QuizModel.fromDoc(d)).toList();
      list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return list;
    });
  }

  Future<QuizModel> getQuiz(String quizId) async {
    final doc = await _quizzes.doc(quizId).get();
    return QuizModel.fromDoc(doc);
  }

  Stream<List<QuestionModel>> questionsStream(String quizId) {
    return _soal.where('id_kuis', isEqualTo: quizId).snapshots().map((s) {
      final list = s.docs
          .map(
            (d) =>
                QuestionModel.fromMap(d.id, d.data() as Map<String, dynamic>),
          )
          .toList();
      list.sort((a, b) => a.order.compareTo(b.order));
      return list;
    });
  }

  Future<void> updateQuiz(String quizId, Map<String, dynamic> data) async {
    await _quizzes.doc(quizId).update(data);
  }

  Future<void> updateQuestion(String quizId, QuestionModel q) async {
    await _soal.doc(q.id).update(q.toMap(quizId));
    await _recalculateQuizTotals(quizId);
  }

  Future<void> publishQuiz(String quizId) async {
    await _quizzes.doc(quizId).update({'status': 'published'});
  }

  Future<void> closeQuiz(String quizId) async {
    await _quizzes.doc(quizId).update({'status': 'closed'});
  }

  Future<void> deleteQuestion(String quizId, String questionId) async {
    await _soal.doc(questionId).delete();
    await _recalculateQuizTotals(quizId);
  }

  Future<void> deleteQuiz(String quizId) async {
    final questions = await _soal.where('id_kuis', isEqualTo: quizId).get();
    for (final q in questions.docs) {
      await q.reference.delete();
    }
    await _quizzes.doc(quizId).delete();
  }

  Future<void> _recalculateQuizTotals(String quizId) async {
    final snap = await _soal.where('id_kuis', isEqualTo: quizId).get();
    int total = 0;
    for (final d in snap.docs) {
      total += QuizModel._asInt(
        (d.data() as Map<String, dynamic>)['bobot_nilai'],
        0,
      );
    }
    await _quizzes.doc(quizId).update({
      'jumlah_soal': snap.docs.length,
      'total_nilai': total,
    });
  }
}

// =====================================================================
// UI: kartu kuis - selaras dengan kartu Kelola Latihan
// (swipe untuk hapus, badge gradient, chip status, tombol aksi)
// =====================================================================
class _QuizCard extends StatelessWidget {
  final QuizModel quiz;
  final VoidCallback onTap;
  final Future<bool> Function() onDelete;

  const _QuizCard({
    required this.quiz,
    required this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final df = DateFormat('dd MMM, HH:mm');
    return Dismissible(
      key: ValueKey(quiz.id),
      direction: DismissDirection.endToStart,
      confirmDismiss: (_) => onDelete(),
      background: Container(
        margin: const EdgeInsets.fromLTRB(16, 6, 16, 6),
        padding: const EdgeInsets.symmetric(horizontal: 24),
        alignment: Alignment.centerRight,
        decoration: BoxDecoration(
          color: _Palette.danger,
          borderRadius: BorderRadius.circular(18),
        ),
        child: const Icon(Icons.delete_outline, color: Colors.white),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 6),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: onTap,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _Palette.cardBg,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: _Palette.border),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.03),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [_Palette.primary, _Palette.accent],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.quiz_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              quiz.title.isEmpty ? '(Tanpa judul)' : quiz.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                                color: _Palette.textDark,
                              ),
                            ),
                            const SizedBox(height: 6),
                            _StatusChip(status: quiz.status),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Icon(
                        Icons.help_outline_rounded,
                        size: 14,
                        color: _Palette.textMuted,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${quiz.questionCount} soal',
                        style: const TextStyle(
                          color: _Palette.textMuted,
                          fontSize: 12.5,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Icon(
                        Icons.timer_outlined,
                        size: 14,
                        color: _Palette.textMuted,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${quiz.durationMinutes} menit',
                        style: const TextStyle(
                          color: _Palette.textMuted,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Icon(
                        Icons.event_available_rounded,
                        size: 14,
                        color: _Palette.textMuted,
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          'Deadline ${df.format(quiz.deadlineAt)}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: _Palette.textMuted,
                            fontSize: 12.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: _Palette.primary,
                            side: const BorderSide(color: _Palette.border),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          icon: const Icon(Icons.visibility_outlined, size: 18),
                          label: const Text(
                            "Lihat Detail",
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          onPressed: onTap,
                        ),
                      ),
                      const SizedBox(width: 6),
                      IconButton(
                        style: IconButton.styleFrom(
                          backgroundColor: _Palette.danger.withValues(
                            alpha: 0.08,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(
                          Icons.delete_outline,
                          color: _Palette.danger,
                          size: 20,
                        ),
                        onPressed: () async => onDelete(),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StatChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _StatChip({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 14, color: Colors.white.withValues(alpha: 0.9)),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.white.withValues(alpha: 0.85),
                ),
              ),
            ],
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
          ),
        ],
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
        decoration: BoxDecoration(
          gradient: selected
              ? const LinearGradient(
                  colors: [_Palette.primary, _Palette.accent],
                )
              : null,
          color: selected ? null : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: selected ? Colors.transparent : _Palette.border,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: selected ? Colors.white : _Palette.textMuted,
          ),
        ),
      ),
    );
  }
}

class _AnimatedFab extends StatefulWidget {
  final VoidCallback onPressed;
  final Color primary;
  final Color accent;
  final String label;

  const _AnimatedFab({
    required this.onPressed,
    required this.primary,
    required this.accent,
    this.label = "Buat Kuis",
  });

  @override
  State<_AnimatedFab> createState() => _AnimatedFabState();
}

class _AnimatedFabState extends State<_AnimatedFab> {
  double _scale = 1;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _scale = 0.94),
      onTapUp: (_) => setState(() => _scale = 1),
      onTapCancel: () => setState(() => _scale = 1),
      onTap: widget.onPressed,
      child: AnimatedScale(
        scale: _scale,
        duration: const Duration(milliseconds: 120),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [widget.primary, widget.accent]),
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: widget.primary.withValues(alpha: 0.4),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.add_rounded, color: Colors.white),
              const SizedBox(width: 8),
              Text(
                widget.label,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AnimatedEntry extends StatefulWidget {
  final int index;
  final Widget child;

  const _AnimatedEntry({required this.index, required this.child});

  @override
  State<_AnimatedEntry> createState() => _AnimatedEntryState();
}

class _AnimatedEntryState extends State<_AnimatedEntry>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 350),
    );
    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.06),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));

    final delay = (widget.index % 8) * 40;
    Future.delayed(Duration(milliseconds: delay), () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(position: _slide, child: widget.child),
    );
  }
}

// =====================================================================
// UI: Halaman daftar kuis - header gradient + stat chip, search & filter
// =====================================================================
enum _FilterStatusKuis { semua, publish, draf, tutup }

class KelolaLKuisPage extends StatefulWidget {
  const KelolaLKuisPage({super.key});

  @override
  State<KelolaLKuisPage> createState() => _KelolaLKuisPageState();
}

class _KelolaLKuisPageState extends State<KelolaLKuisPage> {
  final _quizService = QuizService();
  String _teacherName = 'Guru';
  bool _loadingName = true;

  final _searchController = TextEditingController();
  String _searchQuery = '';
  _FilterStatusKuis _filter = _FilterStatusKuis.semua;

  String get _teacherId => FirebaseAuth.instance.currentUser?.uid ?? '';

  @override
  void initState() {
    super.initState();
    _loadTeacherName();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadTeacherName() async {
    try {
      final user = FirebaseAuth.instance.currentUser;
      if (user == null) {
        if (mounted) setState(() => _loadingName = false);
        return;
      }
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      if (doc.exists && doc.data() != null) {
        _teacherName =
            (doc.data()!['name'] as String?) ?? user.displayName ?? 'Guru';
      } else {
        _teacherName = user.displayName ?? 'Guru';
      }
    } catch (_) {
      _teacherName = 'Guru';
    } finally {
      if (mounted) setState(() => _loadingName = false);
    }
  }

  Future<bool> _konfirmasiHapusKuis(QuizModel quiz) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        icon: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: _Palette.danger.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.delete_outline_rounded,
            color: _Palette.danger,
            size: 28,
          ),
        ),
        title: const Text(
          "Hapus Kuis",
          textAlign: TextAlign.center,
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        content: Text(
          'Kuis "${quiz.title}" dan semua soal di dalamnya akan dihapus. Lanjutkan?',
          textAlign: TextAlign.center,
          style: const TextStyle(color: _Palette.textMuted),
        ),
        actionsAlignment: MainAxisAlignment.center,
        actionsPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
        actions: [
          TextButton(
            style: TextButton.styleFrom(
              backgroundColor: _Palette.bg,
              foregroundColor: _Palette.textMuted,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text("Batal"),
          ),
          TextButton(
            style: TextButton.styleFrom(
              backgroundColor: _Palette.danger.withValues(alpha: 0.1),
              foregroundColor: _Palette.danger,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              "Hapus",
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true) return false;
    await _quizService.deleteQuiz(quiz.id);
    return true;
  }

  Widget _buildHeader(int total, int published, int draft) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [_Palette.headerOrangeDark, _Palette.headerOrangeDeep],
        ),
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
      ),
      child: SafeArea(
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () {
                      if (Navigator.canPop(context)) {
                        Navigator.pop(context);
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.arrow_back_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
                ),
                const Spacer(),
                Container(
                  width: 46,
                  height: 46,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.quiz_rounded,
                    color: Colors.white,
                    size: 24,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 18),
            const Text(
              "Kelola Kuis",
              style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              "Kelola kuis untuk siswa Anda di sini.",
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.9),
                fontSize: 13,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: _StatChip(
                    icon: Icons.folder_copy_outlined,
                    label: "Total",
                    value: "$total",
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatChip(
                    icon: Icons.public_rounded,
                    label: "Publik",
                    value: "$published",
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatChip(
                    icon: Icons.edit_note_rounded,
                    label: "Draf",
                    value: "$draft",
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchAndFilter() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _searchController,
            onChanged: (v) => setState(() => _searchQuery = v),
            decoration: InputDecoration(
              hintText: "Cari kuis...",
              hintStyle: const TextStyle(
                color: _Palette.textMuted,
                fontSize: 14,
              ),
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: _Palette.textMuted,
              ),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(
                        Icons.close_rounded,
                        color: _Palette.textMuted,
                        size: 20,
                      ),
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                    )
                  : null,
              filled: true,
              fillColor: Colors.white,
              contentPadding: const EdgeInsets.symmetric(vertical: 14),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: _Palette.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: _Palette.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(
                  color: _Palette.primary,
                  width: 1.5,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _FilterChip(
                  label: "Semua",
                  selected: _filter == _FilterStatusKuis.semua,
                  onTap: () =>
                      setState(() => _filter = _FilterStatusKuis.semua),
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: "Dipublikasikan",
                  selected: _filter == _FilterStatusKuis.publish,
                  onTap: () =>
                      setState(() => _filter = _FilterStatusKuis.publish),
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: "Draf",
                  selected: _filter == _FilterStatusKuis.draf,
                  onTap: () => setState(() => _filter = _FilterStatusKuis.draf),
                ),
                const SizedBox(width: 8),
                _FilterChip(
                  label: "Ditutup",
                  selected: _filter == _FilterStatusKuis.tutup,
                  onTap: () =>
                      setState(() => _filter = _FilterStatusKuis.tutup),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(bool hasFilterActive) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    _Palette.primary.withValues(alpha: 0.1),
                    _Palette.accent.withValues(alpha: 0.1),
                  ],
                ),
                shape: BoxShape.circle,
              ),
              child: Icon(
                hasFilterActive
                    ? Icons.search_off_rounded
                    : Icons.quiz_outlined,
                size: 40,
                color: _Palette.primary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              hasFilterActive ? "Tidak ditemukan" : "Belum ada kuis",
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 16,
                color: _Palette.textDark,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              hasFilterActive
                  ? "Coba ubah kata kunci atau filter pencarian"
                  : 'Tekan tombol "Buat Kuis" untuk memulai',
              textAlign: TextAlign.center,
              style: const TextStyle(color: _Palette.textMuted, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_teacherId.isEmpty) {
      return Scaffold(
        backgroundColor: _Palette.bg,
        body: const Center(
          child: Text(
            "Anda belum login sebagai guru.",
            style: TextStyle(color: _Palette.textMuted),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: _Palette.bg,
      floatingActionButton: _AnimatedFab(
        label: "Buat Kuis",
        onPressed: _loadingName
            ? () {}
            : () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => CreateQuizScreen(
                      teacherId: _teacherId,
                      teacherName: _teacherName,
                    ),
                  ),
                );
              },
        primary: _Palette.primary,
        accent: _Palette.accent,
      ),
      body: CustomScrollView(
        slivers: [
          SliverToBoxAdapter(
            child: StreamBuilder<List<QuizModel>>(
              stream: _quizService.teacherQuizzesStream(_teacherId),
              builder: (context, snapshot) {
                final quizzes = snapshot.data ?? [];
                final total = quizzes.length;
                final published = quizzes
                    .where((q) => q.status == 'published')
                    .length;
                final draft = quizzes.where((q) => q.status == 'draft').length;
                return _buildHeader(total, published, draft);
              },
            ),
          ),
          SliverToBoxAdapter(child: _buildSearchAndFilter()),
          StreamBuilder<List<QuizModel>>(
            stream: _quizService.teacherQuizzesStream(_teacherId),
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        "Gagal memuat data:\n${snapshot.error}",
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: _Palette.textMuted),
                      ),
                    ),
                  ),
                );
              }

              if (!snapshot.hasData) {
                return const SliverFillRemaining(
                  hasScrollBody: false,
                  child: Center(
                    child: CircularProgressIndicator(color: _Palette.primary),
                  ),
                );
              }

              var quizzes = [...snapshot.data!];

              if (_filter != _FilterStatusKuis.semua) {
                quizzes = quizzes.where((q) {
                  switch (_filter) {
                    case _FilterStatusKuis.publish:
                      return q.status == 'published';
                    case _FilterStatusKuis.draf:
                      return q.status == 'draft';
                    case _FilterStatusKuis.tutup:
                      return q.status == 'closed';
                    case _FilterStatusKuis.semua:
                      return true;
                  }
                }).toList();
              }

              if (_searchQuery.trim().isNotEmpty) {
                final q = _searchQuery.trim().toLowerCase();
                quizzes = quizzes.where((quiz) {
                  return quiz.title.toLowerCase().contains(q) ||
                      quiz.description.toLowerCase().contains(q);
                }).toList();
              }

              if (quizzes.isEmpty) {
                return SliverFillRemaining(
                  hasScrollBody: false,
                  child: _buildEmptyState(
                    _filter != _FilterStatusKuis.semua ||
                        _searchQuery.trim().isNotEmpty,
                  ),
                );
              }

              return SliverPadding(
                padding: const EdgeInsets.fromLTRB(0, 4, 0, 90),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate((context, index) {
                    final quiz = quizzes[index];
                    return _AnimatedEntry(
                      index: index,
                      child: _QuizCard(
                        quiz: quiz,
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  QuizDetailTeacherScreen(quiz: quiz),
                            ),
                          );
                        },
                        onDelete: () => _konfirmasiHapusKuis(quiz),
                      ),
                    );
                  }, childCount: quizzes.length),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

// =====================================================================
// UI: Buat Kuis - form selaras dengan gaya input Kelola Latihan
// =====================================================================
class CreateQuizScreen extends StatefulWidget {
  final String teacherId;
  final String teacherName;

  const CreateQuizScreen({
    super.key,
    required this.teacherId,
    required this.teacherName,
  });

  @override
  State<CreateQuizScreen> createState() => _CreateQuizScreenState();
}

class _CreateQuizScreenState extends State<CreateQuizScreen> {
  final _titleCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _durationCtrl = TextEditingController(text: '30');
  final _penaltyCtrl = TextEditingController(text: '20');

  DateTime _publishAt = DateTime.now();
  DateTime _deadlineAt = DateTime.now().add(const Duration(days: 1));
  DateTime _closeAt = DateTime.now().add(const Duration(days: 2));

  bool _saving = false;

  InputDecoration _decoration(String label, {String? helper, IconData? icon}) {
    return InputDecoration(
      labelText: label,
      helperText: helper,
      prefixIcon: icon != null ? Icon(icon, color: _Palette.primary) : null,
      filled: true,
      fillColor: _Palette.bg,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _Palette.border),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _Palette.border),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _Palette.primary, width: 1.6),
      ),
    );
  }

  Widget _sectionLabel(String text, IconData icon) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, top: 4),
      child: Row(
        children: [
          Icon(icon, size: 18, color: _Palette.primary),
          const SizedBox(width: 6),
          Text(
            text,
            style: const TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 15,
              color: _Palette.textDark,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _pickDateTime(
    BuildContext context,
    DateTime initial,
    ValueChanged<DateTime> onPicked,
  ) async {
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (date == null) return;
    if (!context.mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (time == null) return;
    onPicked(DateTime(date.year, date.month, date.day, time.hour, time.minute));
  }

  Widget _dateTimeTile(
    String label,
    IconData icon,
    DateTime value,
    ValueChanged<DateTime> onPicked,
  ) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: _Palette.border),
        ),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () => _pickDateTime(context, value, onPicked),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: _Palette.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, size: 18, color: _Palette.primary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: _Palette.textMuted,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${value.day}/${value.month}/${value.year}  '
                          '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            color: _Palette.textDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.edit_calendar_rounded,
                    color: _Palette.textMuted,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _createQuiz() async {
    if (_titleCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Judul kuis wajib diisi')));
      return;
    }
    final duration = int.tryParse(_durationCtrl.text.trim());
    final penalty = int.tryParse(_penaltyCtrl.text.trim());
    if (duration == null || duration <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Durasi harus berupa angka lebih dari 0')),
      );
      return;
    }
    if (penalty == null || penalty < 0 || penalty > 100) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Penalti harus berupa angka 0-100')),
      );
      return;
    }
    if (_deadlineAt.isBefore(_publishAt)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Batas waktu tanpa telat harus setelah tanggal publish',
          ),
        ),
      );
      return;
    }
    if (_closeAt.isBefore(_deadlineAt)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Batas akhir kuis ditutup harus setelah batas waktu tanpa telat',
          ),
        ),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      final quizId = await QuizService().createQuiz(
        title: _titleCtrl.text.trim(),
        description: _descCtrl.text.trim(),
        teacherId: widget.teacherId,
        teacherName: widget.teacherName,
        durationMinutes: duration,
        publishAt: _publishAt,
        deadlineAt: _deadlineAt,
        closeAt: _closeAt,
        latePenaltyPercent: penalty,
      );
      if (!mounted) return;
      final quiz = await QuizService().getQuiz(quizId);
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (_) => QuizDetailTeacherScreen(quiz: quiz)),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Gagal membuat kuis: $e')));
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _Palette.bg,
      appBar: AppBar(
        backgroundColor: _Palette.bg,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text(
          'Buat Kuis Baru',
          style: TextStyle(
            color: _Palette.textDark,
            fontWeight: FontWeight.w800,
          ),
        ),
        iconTheme: const IconThemeData(color: _Palette.textDark),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _sectionLabel('Informasi Kuis', Icons.description_rounded),
            TextField(
              controller: _titleCtrl,
              decoration: _decoration('Judul Kuis', icon: Icons.title_rounded),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _descCtrl,
              maxLines: 3,
              decoration: _decoration('Deskripsi', icon: Icons.notes_rounded),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _durationCtrl,
              keyboardType: TextInputType.number,
              decoration: _decoration(
                'Durasi pengerjaan (menit)',
                helper: 'Waktu sejak siswa menekan "Mulai"',
                icon: Icons.timer_outlined,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _penaltyCtrl,
              keyboardType: TextInputType.number,
              decoration: _decoration(
                'Penalti nilai jika telat (%)',
                helper: 'Dikurangi jika siswa mulai setelah batas waktu',
                icon: Icons.percent_rounded,
              ),
            ),
            const SizedBox(height: 20),
            _sectionLabel('Jadwal Kuis', Icons.calendar_month_rounded),
            _dateTimeTile(
              'Mulai tersedia (Publish)',
              Icons.play_circle_outline_rounded,
              _publishAt,
              (v) => setState(() => _publishAt = v),
            ),
            _dateTimeTile(
              'Batas waktu TANPA telat',
              Icons.alarm_rounded,
              _deadlineAt,
              (v) => setState(() => _deadlineAt = v),
            ),
            _dateTimeTile(
              'Batas akhir kuis ditutup',
              Icons.event_busy_rounded,
              _closeAt,
              (v) => setState(() => _closeAt = v),
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 52,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(14),
                  gradient: const LinearGradient(
                    colors: [_Palette.primary, _Palette.accent],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: _Palette.primary.withValues(alpha: 0.35),
                      blurRadius: 14,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: _saving ? null : _createQuiz,
                  child: _saving
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Simpan & Tambah Soal',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// =====================================================================
// UI: Detail Kuis (Guru) - header ringkasan + daftar soal
// =====================================================================
class QuizDetailTeacherScreen extends StatefulWidget {
  final QuizModel quiz;
  const QuizDetailTeacherScreen({super.key, required this.quiz});

  @override
  State<QuizDetailTeacherScreen> createState() =>
      _QuizDetailTeacherScreenState();
}

class _QuizDetailTeacherScreenState extends State<QuizDetailTeacherScreen> {
  final _quizService = QuizService();

  void _showQuestionForm({QuestionModel? existing}) {
    final textCtrl = TextEditingController(text: existing?.questionText ?? '');
    final pointsCtrl = TextEditingController(
      text: (existing?.points ?? 10).toString(),
    );
    final optionCtrls = List.generate(
      4,
      (i) => TextEditingController(
        text: existing != null && i < existing.options.length
            ? existing.options[i]
            : '',
      ),
    );
    int correctIndex = existing?.correctIndex ?? 0;
    final isEdit = existing != null;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 24,
                right: 24,
                top: 24,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        margin: const EdgeInsets.only(bottom: 20),
                        decoration: BoxDecoration(
                          color: _Palette.border,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [_Palette.primary, _Palette.accent],
                            ),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            isEdit ? Icons.edit_outlined : Icons.add_task,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isEdit ? "Edit Soal" : "Tambah Soal",
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.w700,
                                  color: _Palette.textDark,
                                ),
                              ),
                              Text(
                                isEdit
                                    ? "Perbarui pertanyaan kuis"
                                    : "Buat soal baru untuk kuis ini",
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: _Palette.textMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    TextField(
                      controller: textCtrl,
                      maxLines: 3,
                      decoration: InputDecoration(
                        labelText: 'Pertanyaan',
                        filled: true,
                        fillColor: _Palette.bg,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: _Palette.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: _Palette.border),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(
                            color: _Palette.primary,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    RadioGroup<int>(
                      groupValue: correctIndex,
                      onChanged: (v) =>
                          setModalState(() => correctIndex = v ?? correctIndex),
                      child: Column(
                        children: [
                          for (int i = 0; i < 4; i++)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: Row(
                                children: [
                                  Container(
                                    width: 30,
                                    height: 30,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: correctIndex == i
                                          ? _Palette.success
                                          : _Palette.bg,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Text(
                                      String.fromCharCode(65 + i),
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                        color: correctIndex == i
                                            ? Colors.white
                                            : _Palette.textMuted,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: TextField(
                                      controller: optionCtrls[i],
                                      decoration: InputDecoration(
                                        hintText:
                                            'Opsi ${String.fromCharCode(65 + i)}',
                                        filled: true,
                                        fillColor: _Palette.bg,
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                              horizontal: 14,
                                            ),
                                        border: OutlineInputBorder(
                                          borderRadius: BorderRadius.circular(
                                            12,
                                          ),
                                          borderSide: BorderSide.none,
                                        ),
                                      ),
                                    ),
                                  ),
                                  Radio<int>(
                                    value: i,
                                    activeColor: _Palette.success,
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.only(bottom: 8),
                      child: Text(
                        'Tandai radio button untuk jawaban yang benar',
                        style: TextStyle(
                          fontSize: 12,
                          color: _Palette.textMuted,
                        ),
                      ),
                    ),
                    TextField(
                      controller: pointsCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: 'Poin',
                        prefixIcon: const Icon(
                          Icons.star_rounded,
                          color: _Palette.warning,
                        ),
                        filled: true,
                        fillColor: _Palette.bg,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: _Palette.border),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(color: _Palette.border),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(14),
                          borderSide: const BorderSide(
                            color: _Palette.primary,
                            width: 1.5,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    SizedBox(
                      height: 52,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          gradient: const LinearGradient(
                            colors: [_Palette.primary, _Palette.accent],
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: _Palette.primary.withValues(alpha: 0.35),
                              blurRadius: 14,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                            foregroundColor: Colors.white,
                            elevation: 0,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                          onPressed: () async {
                            if (textCtrl.text.trim().isEmpty) {
                              ScaffoldMessenger.of(ctx).showSnackBar(
                                const SnackBar(
                                  content: Text('Pertanyaan wajib diisi'),
                                ),
                              );
                              return;
                            }
                            if (optionCtrls.any((c) => c.text.trim().isEmpty)) {
                              ScaffoldMessenger.of(ctx).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Semua opsi jawaban wajib diisi',
                                  ),
                                ),
                              );
                              return;
                            }
                            final points = int.tryParse(pointsCtrl.text.trim());
                            if (points == null || points <= 0) {
                              ScaffoldMessenger.of(ctx).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    'Poin harus berupa angka lebih dari 0',
                                  ),
                                ),
                              );
                              return;
                            }

                            final question = QuestionModel(
                              id: existing?.id ?? '',
                              order:
                                  existing?.order ??
                                  DateTime.now().millisecondsSinceEpoch,
                              questionText: textCtrl.text.trim(),
                              options: optionCtrls
                                  .map((c) => c.text.trim())
                                  .toList(),
                              correctIndex: correctIndex,
                              points: points,
                            );
                            try {
                              if (existing == null) {
                                await _quizService.addQuestion(
                                  widget.quiz.id,
                                  question,
                                );
                              } else {
                                await _quizService.updateQuestion(
                                  widget.quiz.id,
                                  question,
                                );
                              }
                              if (ctx.mounted) Navigator.pop(ctx);
                            } catch (e) {
                              if (ctx.mounted) {
                                ScaffoldMessenger.of(ctx).showSnackBar(
                                  SnackBar(
                                    content: Text('Gagal menyimpan soal: $e'),
                                  ),
                                );
                              }
                            }
                          },
                          child: Text(
                            isEdit ? "Simpan Perubahan" : "Simpan Soal",
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _publish() async {
    await _quizService.publishQuiz(widget.quiz.id);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Kuis dipublish! Sekarang muncul di halaman siswa.'),
          backgroundColor: _Palette.success,
        ),
      );
      setState(() {});
    }
  }

  Future<void> _close() async {
    await _quizService.closeQuiz(widget.quiz.id);
    if (mounted) setState(() {});
  }

  Future<void> _deleteQuiz() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        icon: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: _Palette.danger.withValues(alpha: 0.1),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.delete_outline_rounded,
            color: _Palette.danger,
            size: 28,
          ),
        ),
        title: const Text(
          'Hapus Kuis',
          textAlign: TextAlign.center,
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        content: Text(
          'Kuis "${widget.quiz.title}" beserta semua soalnya akan dihapus permanen.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: _Palette.textMuted),
        ),
        actionsAlignment: MainAxisAlignment.center,
        actionsPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 12,
        ),
        actions: [
          TextButton(
            style: TextButton.styleFrom(
              backgroundColor: _Palette.bg,
              foregroundColor: _Palette.textMuted,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          TextButton(
            style: TextButton.styleFrom(
              backgroundColor: _Palette.danger.withValues(alpha: 0.1),
              foregroundColor: _Palette.danger,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Hapus',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await _quizService.deleteQuiz(widget.quiz.id);
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final quiz = widget.quiz;
    return Scaffold(
      backgroundColor: _Palette.bg,
      appBar: AppBar(
        backgroundColor: _Palette.bg,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: const IconThemeData(color: _Palette.textDark),
        title: Text(
          quiz.title,
          style: const TextStyle(
            color: _Palette.textDark,
            fontWeight: FontWeight.w800,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.delete_outline_rounded,
              color: _Palette.danger,
            ),
            tooltip: 'Hapus Kuis',
            onPressed: _deleteQuiz,
          ),
        ],
      ),
      floatingActionButton: _AnimatedFab(
        label: 'Tambah Soal',
        onPressed: () => _showQuestionForm(),
        primary: _Palette.primary,
        accent: _Palette.accent,
      ),
      body: Column(
        children: [
          // Ringkasan kuis
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [_Palette.primary, _Palette.accent],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: _Palette.primary.withValues(alpha: 0.25),
                    blurRadius: 16,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Expanded(
                    child: _statCol(
                      Icons.help_outline_rounded,
                      '${quiz.questionCount}',
                      'Soal',
                    ),
                  ),
                  _divider(),
                  Expanded(
                    child: _statCol(
                      Icons.star_rounded,
                      '${quiz.totalPoints}',
                      'Poin',
                    ),
                  ),
                  _divider(),
                  Expanded(
                    child: _statCol(
                      Icons.timer_outlined,
                      '${quiz.durationMinutes}',
                      'Menit',
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: Row(
              children: [
                Expanded(
                  child: _actionButton(
                    label: quiz.status == 'draft'
                        ? 'Publish Kuis'
                        : 'Status: ${quiz.status}',
                    icon: Icons.publish_rounded,
                    color: _Palette.success,
                    enabled: quiz.status == 'draft',
                    onTap: _publish,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _actionButton(
                    label: 'Tutup Kuis',
                    icon: Icons.lock_rounded,
                    color: _Palette.danger,
                    enabled: quiz.status == 'published',
                    onTap: _close,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<List<QuestionModel>>(
              stream: _quizService.questionsStream(quiz.id),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        'Gagal memuat soal:\n${snapshot.error}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: _Palette.danger),
                      ),
                    ),
                  );
                }
                if (!snapshot.hasData) {
                  return const Center(
                    child: CircularProgressIndicator(color: _Palette.primary),
                  );
                }
                final questions = snapshot.data!;
                if (questions.isEmpty) {
                  return Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                _Palette.primary.withValues(alpha: 0.1),
                                _Palette.accent.withValues(alpha: 0.1),
                              ],
                            ),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.post_add_rounded,
                            size: 38,
                            color: _Palette.primary,
                          ),
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'Belum ada soal',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: _Palette.textDark,
                          ),
                        ),
                        const SizedBox(height: 4),
                        const Text(
                          'Tekan + untuk menambah soal pertama',
                          style: TextStyle(color: _Palette.textMuted),
                        ),
                      ],
                    ),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.only(bottom: 100, top: 6),
                  itemCount: questions.length,
                  itemBuilder: (context, i) {
                    final q = questions[i];
                    return _AnimatedEntry(
                      index: i,
                      child: Dismissible(
                        key: ValueKey(q.id),
                        direction: DismissDirection.endToStart,
                        confirmDismiss: (_) async {
                          await _quizService.deleteQuestion(quiz.id, q.id);
                          return true;
                        },
                        background: Container(
                          margin: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 6,
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 24),
                          alignment: Alignment.centerRight,
                          decoration: BoxDecoration(
                            color: _Palette.danger,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: const Icon(
                            Icons.delete_outline,
                            color: Colors.white,
                          ),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 6,
                          ),
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: _Palette.border),
                              boxShadow: [
                                BoxShadow(
                                  color: _Palette.primary.withValues(
                                    alpha: 0.05,
                                  ),
                                  blurRadius: 10,
                                  offset: const Offset(0, 4),
                                ),
                              ],
                            ),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  width: 30,
                                  height: 30,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: _Palette.primary.withValues(
                                      alpha: 0.1,
                                    ),
                                    shape: BoxShape.circle,
                                  ),
                                  child: Text(
                                    '${i + 1}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      color: _Palette.primary,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        q.questionText,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w600,
                                          color: _Palette.textDark,
                                          fontSize: 14,
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Row(
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 3,
                                            ),
                                            decoration: BoxDecoration(
                                              color: _Palette.success
                                                  .withValues(alpha: 0.12),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              'Jawaban: ${String.fromCharCode(65 + q.correctIndex)}',
                                              style: const TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                                color: _Palette.success,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 8,
                                              vertical: 3,
                                            ),
                                            decoration: BoxDecoration(
                                              color: _Palette.warning
                                                  .withValues(alpha: 0.12),
                                              borderRadius:
                                                  BorderRadius.circular(8),
                                            ),
                                            child: Text(
                                              '${q.points} poin',
                                              style: const TextStyle(
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                                color: _Palette.warning,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.edit_rounded,
                                    size: 19,
                                    color: _Palette.textMuted,
                                  ),
                                  onPressed: () =>
                                      _showQuestionForm(existing: q),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete_outline_rounded,
                                    size: 19,
                                    color: _Palette.danger,
                                  ),
                                  onPressed: () => _quizService.deleteQuestion(
                                    quiz.id,
                                    q.id,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _statCol(IconData icon, String value, String label) {
    return Column(
      children: [
        Icon(icon, color: Colors.white, size: 20),
        const SizedBox(height: 6),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w800,
            fontSize: 18,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.85),
            fontSize: 11.5,
          ),
        ),
      ],
    );
  }

  Widget _divider() {
    return Container(
      width: 1,
      height: 40,
      color: Colors.white.withValues(alpha: 0.25),
    );
  }

  Widget _actionButton({
    required String label,
    required IconData icon,
    required Color color,
    required bool enabled,
    required VoidCallback onTap,
  }) {
    return Material(
      color: enabled ? color.withValues(alpha: 0.1) : _Palette.bg,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: enabled ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 17, color: enabled ? color : _Palette.textMuted),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 12.5,
                    color: enabled ? color : _Palette.textMuted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
