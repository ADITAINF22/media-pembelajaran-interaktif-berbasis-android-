import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'package:media_pembelajaran/Guru/kuis/kelola_kuis.dart';

// =====================================================================
// PALET WARNA khusus halaman siswa (mengikuti desain KuisPage lama Anda)
// =====================================================================
class _SPalette {
  static const primary = Color(0xFF4B6EFF);
  static const bg = Color(0xFFF4F6FF);
  static const success = Color(0xFF17B978);
  static const warning = Color(0xFFF6A609);
  static const danger = Color(0xFFE53935);
  static const textDark = Color(0xFF2B2B3C);
  static const textMuted = Color(0xFF8A8A9E);
}

// =====================================================================
// SERVICE: sisi siswa, memakai koleksi Firestore yang sama dengan guru
// (kuis, soal_kuis, hasik_kuis) tapi query yang relevan untuk siswa.
// =====================================================================
class StudentQuizService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  CollectionReference get _quizzes => _db.collection('kuis');
  CollectionReference get _soal => _db.collection('soal_kuis');
  CollectionReference get _hasil => _db.collection('hasik_kuis');

  /// Semua kuis berstatus 'published'. Kuis yang sudah lewat tanggal_tutup
  /// difilter belakangan di UI lewat getter quiz.isClosed.
  Stream<List<QuizModel>> publishedQuizzesStream() {
    return _quizzes.where('status', isEqualTo: 'published').snapshots().map((
      s,
    ) {
      final list = s.docs.map((d) => QuizModel.fromDoc(d)).toList();
      list.sort((a, b) => a.deadlineAt.compareTo(b.deadlineAt));
      return list;
    });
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

  /// Submission milik siswa ini untuk kuis tertentu (null = belum pernah mulai).
  /// Catatan: query ini butuh composite index (id_kuis + id_siswa). Firestore
  /// akan menampilkan link otomatis di console/log untuk membuatnya saat
  /// pertama kali dijalankan.
  Stream<SubmissionModel?> mySubmissionStream(String quizId, String studentId) {
    return _hasil
        .where('id_kuis', isEqualTo: quizId)
        .where('id_siswa', isEqualTo: studentId)
        .snapshots()
        .map(
          (s) => s.docs.isEmpty ? null : SubmissionModel.fromDoc(s.docs.first),
        );
  }

  Future<String> startQuiz({
    required QuizModel quiz,
    required String studentId,
    required String studentName,
  }) async {
    final doc = await _hasil.add({
      'id_kuis': quiz.id,
      'id_siswa': studentId,
      'nama_siswa': studentName,
      'waktu_mulai': Timestamp.now(),
      'waktu_selesai': null,
      'nilai_awal': 0,
      'total_nilai': quiz.totalPoints,
      'terlambat': false,
      'nilai_akhir': 0,
      'status': 'in_progress',
    });
    return doc.id;
  }

  Future<void> submitQuiz({
    required String submissionId,
    required QuizModel quiz,
    required List<QuestionModel> questions,
    required Map<String, int> answers, // questionId -> index pilihan
  }) async {
    int rawScore = 0;
    for (final q in questions) {
      final chosen = answers[q.id];
      if (chosen != null && chosen == q.correctIndex) {
        rawScore += q.points;
      }
    }
    final now = DateTime.now();
    final isLate = now.isAfter(quiz.deadlineAt);
    final finalScore = isLate
        ? rawScore * (1 - quiz.latePenaltyPercent / 100)
        : rawScore.toDouble();

    await _hasil.doc(submissionId).update({
      'waktu_selesai': Timestamp.fromDate(now),
      'nilai_awal': rawScore,
      'terlambat': isLate,
      'nilai_akhir': finalScore,
      'status': 'selesai',
    });
  }
}

// =====================================================================
// UI: Daftar Kuis (Siswa)
// =====================================================================
class KuisPage extends StatefulWidget {
  const KuisPage({super.key});

  @override
  State<KuisPage> createState() => _KuisPageState();
}

class _KuisPageState extends State<KuisPage> {
  final _service = StudentQuizService();
  String _studentName = 'Siswa';
  bool _loadingName = true;

  String get _studentId => FirebaseAuth.instance.currentUser?.uid ?? '';

  @override
  void initState() {
    super.initState();
    _loadStudentName();
  }

  Future<void> _loadStudentName() async {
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
        _studentName =
            (doc.data()!['name'] as String?) ?? user.displayName ?? 'Siswa';
      } else {
        _studentName = user.displayName ?? 'Siswa';
      }
    } catch (_) {
      _studentName = 'Siswa';
    } finally {
      if (mounted) setState(() => _loadingName = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_studentId.isEmpty) {
      return Scaffold(
        backgroundColor: _SPalette.bg,
        body: const Center(child: Text('Anda belum login sebagai siswa.')),
      );
    }

    return Scaffold(
      backgroundColor: _SPalette.bg,
      appBar: AppBar(
        backgroundColor: _SPalette.primary,
        foregroundColor: Colors.white,
        title: const Text('Kuis'),
      ),
      body: StreamBuilder<List<QuizModel>>(
        stream: _service.publishedQuizzesStream(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  'Gagal memuat kuis:\n${snapshot.error}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: _SPalette.danger),
                ),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(
              child: CircularProgressIndicator(color: _SPalette.primary),
            );
          }
          final quizzes = snapshot.data!.where((q) => !q.isClosed).toList();
          if (quizzes.isEmpty) {
            return const Center(
              child: Text(
                'Belum ada kuis yang tersedia saat ini',
                style: TextStyle(color: _SPalette.textMuted),
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(15),
            itemCount: quizzes.length,
            itemBuilder: (context, i) => _StudentQuizCard(
              quiz: quizzes[i],
              studentId: _studentId,
              studentName: _loadingName ? 'Siswa' : _studentName,
              service: _service,
            ),
          );
        },
      ),
    );
  }
}

class _StudentQuizCard extends StatelessWidget {
  final QuizModel quiz;
  final String studentId;
  final String studentName;
  final StudentQuizService service;

  const _StudentQuizCard({
    required this.quiz,
    required this.studentId,
    required this.studentName,
    required this.service,
  });

  @override
  Widget build(BuildContext context) {
    final df = DateFormat('dd MMM, HH:mm');
    return StreamBuilder<SubmissionModel?>(
      stream: service.mySubmissionStream(quiz.id, studentId),
      builder: (context, snap) {
        final submission = snap.data;
        final isDone = submission != null && submission.status != 'in_progress';
        final isInProgress =
            submission != null && submission.status == 'in_progress';

        // Warna badge kuis: hijau = selesai, kuning = sedang dikerjakan, ungu = belum mulai
        final badgeColor = isDone
            ? _SPalette.success
            : (isInProgress ? _SPalette.warning : _SPalette.primary);
        final badgeIcon = isDone
            ? Icons.check_rounded
            : (isInProgress ? Icons.hourglass_top_rounded : Icons.quiz);

        return Card(
          elevation: 3,
          margin: const EdgeInsets.only(bottom: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: badgeColor,
                      child: Icon(badgeIcon, color: Colors.white),
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: Text(
                        quiz.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                          color: _SPalette.textDark,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(quiz.description, style: const TextStyle(fontSize: 15)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.help_outline, size: 18),
                    const SizedBox(width: 5),
                    Text('${quiz.questionCount} Soal'),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.timer, size: 18),
                    const SizedBox(width: 5),
                    Text('${quiz.durationMinutes} Menit'),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.event_busy, size: 18),
                    const SizedBox(width: 5),
                    Expanded(
                      child: Text('Batas: ${df.format(quiz.deadlineAt)}'),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                if (isDone)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: _SPalette.success.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: Text(
                        'Selesai • Nilai: ${submission.finalScore.toStringAsFixed(1)} / ${submission.totalPoints}'
                        '${submission.isLate ? ' (Telat)' : ''}',
                        style: const TextStyle(
                          color: _SPalette.success,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  )
                else
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      icon: Icon(
                        isInProgress
                            ? Icons.play_circle_fill
                            : Icons.play_arrow,
                      ),
                      label: Text(
                        isInProgress ? 'Lanjutkan Kuis' : 'Mulai Kuis',
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: isInProgress
                            ? _SPalette.warning
                            : _SPalette.primary,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () async {
                        String submissionId;
                        DateTime startedAt;
                        if (isInProgress) {
                          submissionId = submission.id;
                          startedAt = submission.startedAt;
                        } else {
                          submissionId = await service.startQuiz(
                            quiz: quiz,
                            studentId: studentId,
                            studentName: studentName,
                          );
                          startedAt = DateTime.now();
                        }
                        if (context.mounted) {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => QuizTakingScreen(
                                quiz: quiz,
                                submissionId: submissionId,
                                startedAt: startedAt,
                                service: service,
                              ),
                            ),
                          );
                        }
                      },
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

// =====================================================================
// UI: Pengerjaan Kuis (Siswa) - timer, navigasi soal, submit & scoring
// =====================================================================
class QuizTakingScreen extends StatefulWidget {
  final QuizModel quiz;
  final String submissionId;
  final DateTime startedAt;
  final StudentQuizService service;

  const QuizTakingScreen({
    super.key,
    required this.quiz,
    required this.submissionId,
    required this.startedAt,
    required this.service,
  });

  @override
  State<QuizTakingScreen> createState() => _QuizTakingScreenState();
}

class _QuizTakingScreenState extends State<QuizTakingScreen> {
  final Map<String, int> _answers = {};
  int _current = 0;
  late Duration _remaining;
  Timer? _timer;
  bool _submitting = false;
  late final DateTime _endTime;

  @override
  void initState() {
    super.initState();
    _endTime = widget.startedAt.add(
      Duration(minutes: widget.quiz.durationMinutes),
    );
    _remaining = _endTime.difference(DateTime.now());
    if (_remaining.isNegative) _remaining = Duration.zero;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      final left = _endTime.difference(DateTime.now());
      if (left.isNegative || left == Duration.zero) {
        t.cancel();
        setState(() => _remaining = Duration.zero);
        _autoSubmit();
      } else {
        setState(() => _remaining = left);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  String _formatDuration(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return h > 0 ? '$h:$m:$s' : '$m:$s';
  }

  Future<void> _autoSubmit() async {
    if (_submitting) return;
    await _submit(showConfirm: false, timeUp: true);
  }

  Future<void> _submit({bool showConfirm = true, bool timeUp = false}) async {
    if (showConfirm) {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          title: const Text('Kumpulkan Kuis?'),
          content: Text(
            'Anda sudah menjawab ${_answers.length} dari ${widget.quiz.questionCount} soal.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Kumpulkan'),
            ),
          ],
        ),
      );
      if (confirm != true) return;
    }
    setState(() => _submitting = true);
    try {
      final questions = await widget.service
          .questionsStream(widget.quiz.id)
          .first;
      await widget.service.submitQuiz(
        submissionId: widget.submissionId,
        quiz: widget.quiz,
        questions: questions,
        answers: _answers,
      );
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              timeUp
                  ? 'Waktu habis, kuis otomatis dikumpulkan'
                  : 'Kuis berhasil dikumpulkan',
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Gagal mengumpulkan: $e')));
        setState(() => _submitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final leave = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            title: const Text('Keluar dari Kuis?'),
            content: const Text(
              'Jawaban belum disimpan permanen dan timer tetap berjalan di server.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Batal'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Keluar'),
              ),
            ],
          ),
        );
        if (leave == true && context.mounted) Navigator.pop(context);
      },
      child: Scaffold(
        backgroundColor: _SPalette.bg,
        appBar: AppBar(
          backgroundColor: _SPalette.primary,
          foregroundColor: Colors.white,
          title: Text(widget.quiz.title),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: Row(
                  children: [
                    const Icon(Icons.timer, size: 18),
                    const SizedBox(width: 4),
                    Text(
                      _formatDuration(_remaining),
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        body: StreamBuilder<List<QuestionModel>>(
          stream: widget.service.questionsStream(widget.quiz.id),
          builder: (context, snapshot) {
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final questions = snapshot.data!;
            if (questions.isEmpty) {
              return const Center(child: Text('Kuis ini belum memiliki soal'));
            }
            if (_current >= questions.length) _current = questions.length - 1;
            final q = questions[_current];
            return Column(
              children: [
                LinearProgressIndicator(
                  value: (_current + 1) / questions.length,
                  color: _SPalette.primary,
                  backgroundColor: Colors.white,
                ),
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Soal ${_current + 1} / ${questions.length}',
                          style: const TextStyle(
                            color: _SPalette.textMuted,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          q.questionText,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 16),
                        for (int i = 0; i < q.options.length; i++)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: InkWell(
                              onTap: () => setState(() => _answers[q.id] = i),
                              borderRadius: BorderRadius.circular(12),
                              child: Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: _answers[q.id] == i
                                      ? _SPalette.primary.withValues(
                                          alpha: 0.12,
                                        )
                                      : Colors.white,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: _answers[q.id] == i
                                        ? _SPalette.primary
                                        : Colors.grey.shade300,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    CircleAvatar(
                                      radius: 14,
                                      backgroundColor: _answers[q.id] == i
                                          ? _SPalette.primary
                                          : _SPalette.bg,
                                      child: Text(
                                        String.fromCharCode(65 + i),
                                        style: TextStyle(
                                          color: _answers[q.id] == i
                                              ? Colors.white
                                              : _SPalette.textMuted,
                                          fontWeight: FontWeight.bold,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(child: Text(q.options[i])),
                                  ],
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      if (_current > 0)
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => setState(() => _current--),
                            child: const Text('Sebelumnya'),
                          ),
                        ),
                      if (_current > 0) const SizedBox(width: 10),
                      Expanded(
                        child: ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _SPalette.primary,
                            foregroundColor: Colors.white,
                          ),
                          onPressed: _submitting
                              ? null
                              : () {
                                  if (_current < questions.length - 1) {
                                    setState(() => _current++);
                                  } else {
                                    _submit();
                                  }
                                },
                          child: _submitting
                              ? const SizedBox(
                                  height: 18,
                                  width: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : Text(
                                  _current < questions.length - 1
                                      ? 'Selanjutnya'
                                      : 'Kumpulkan',
                                ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
