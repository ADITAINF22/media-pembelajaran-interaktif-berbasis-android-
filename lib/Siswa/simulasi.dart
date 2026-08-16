import 'package:flutter/material.dart';

//  DATA MODELS
enum QuestionLevel { pemula, menengah, lanjutan }

class QuestionData {
  final String question;
  final String answer;
  final List<String> keywords;
  final String expectedOutput;
  final String explanation;
  final QuestionLevel level;
  final String category;

  const QuestionData({
    required this.question,
    required this.answer,
    required this.keywords,
    required this.expectedOutput,
    required this.explanation,
    required this.level,
    required this.category,
  });
}

class AnswerRecord {
  final int questionIndex;
  final String questionText;
  final String userCode;
  final String userOutput;
  final String expectedOutput;
  final bool isCorrect;
  final QuestionLevel level;
  final String category;

  const AnswerRecord({
    required this.questionIndex,
    required this.questionText,
    required this.userCode,
    required this.userOutput,
    required this.expectedOutput,
    required this.isCorrect,
    required this.level,
    required this.category,
  });
}

// ============================================================
//  SIMULASI PAGE — palet & gaya disamakan dengan Dashboard
// ============================================================

class SimulasiPage extends StatefulWidget {
  final VoidCallback? onBack;
  const SimulasiPage({super.key, this.onBack});

  @override
  State<SimulasiPage> createState() => _SimulasiPageState();
}

class _SimulasiPageState extends State<SimulasiPage>
    with TickerProviderStateMixin {
  final TextEditingController _controller = TextEditingController();

  int currentQuestion = 0;
  int score = 0;
  String output = "";
  bool? isCorrect;
  Set<int> soalSudahDinilai = {};
  int hintQuota = 3;
  List<String> shownHints = [];
  bool hintVisible = false;
  bool explanationVisible = false;
  List<AnswerRecord> answerRecords = [];

  late AnimationController _cardController;
  late AnimationController _outputController;
  late AnimationController _hintController;
  late AnimationController _explanationController;
  late Animation<double> _cardFade;
  late Animation<Offset> _cardSlide;
  late Animation<double> _outputFade;
  late Animation<double> _hintFade;

  // ── PALET WARNA (disamakan dengan AppColors di Dashboard) ──
  static const Color kHeaderDeep = Color(0xFF060E2B);
  static const Color kHeaderMid = Color(0xFF0F2460);
  static const Color kPrimary = Color(0xFF1A3578);
  static const Color kElectric = Color(0xFF1D4ED8);

  static const Color kPageBg = Color(0xFFF0F4FF);
  static const Color kSurfaceBlue = Color(0xFFE8EEFF);
  static const Color kTextDark = Color(0xFF0D1B4B);
  static const Color kTextMid = Color(0xFF475569);
  static const Color kTextLight = Color(0xFF94A3B8);

  static const Color kTerminalBg = Color(0xFF0D1117);
  static const Color kTerminalBorder = Color(0xFF30363D);
  static const Color kTerminalText = Color(0xFFE6EDF3);

  // status / level (persis token warna Dashboard)
  static const Color kSuccess = Color(0xFF0F766E); // teal → benar & Pemula
  static const Color kDanger = Color(0xFFDC2626); // red → salah & Lanjutan
  static const Color kWarning = Color(0xFFD97706); // amber → hint & Menengah
  static const Color kWarningBg = Color(0xFFFFFAEB);
  static const Color kStar = Color(0xFFFFD54F);

  final List<QuestionData> questions = const [
    // ── PEMULA ──────────────────────────────────────────────
    QuestionData(
      question: "📦 Tipe Data\nTampilkan teks 'Belajar Python' ke layar.",
      answer: 'print("Belajar Python")',
      keywords: ["print(...)", '"Belajar Python"', "tanda kutip"],
      expectedOutput: "Belajar Python",
      explanation:
          "Gunakan fungsi print() untuk menampilkan teks. Teks (string) harus diapit tanda kutip, baik \" maupun '.",
      level: QuestionLevel.pemula,
      category: "Tipe Data",
    ),
    QuestionData(
      question:
          "📦 Variabel\nBuat variabel 'umur' berisi angka 17, lalu tampilkan.",
      answer: 'umur = 17\nprint(umur)',
      keywords: ["umur = 17", "print(umur)", "2 baris kode"],
      expectedOutput: "17",
      explanation:
          "Variabel dibuat dengan nama = nilai. Angka tidak perlu tanda kutip. Gunakan print(nama_variabel) untuk menampilkannya.",
      level: QuestionLevel.pemula,
      category: "Variabel",
    ),
    QuestionData(
      question:
          "📦 Variabel String\nBuat variabel 'nama' berisi teks 'Python', lalu tampilkan.",
      answer: 'nama = "Python"\nprint(nama)',
      keywords: ['nama = "Python"', "print(nama)", "tanda kutip untuk teks"],
      expectedOutput: "Python",
      explanation:
          "String (teks) harus diapit tanda kutip saat diisi ke variabel. Saat print, cukup tulis nama variabelnya tanpa kutip.",
      level: QuestionLevel.pemula,
      category: "Variabel",
    ),
    QuestionData(
      question:
          "📦 Boolean\nBuat variabel 'lulus' bernilai True, lalu tampilkan.",
      answer: 'lulus = True\nprint(lulus)',
      keywords: ["lulus = True", "print(lulus)", "True huruf kapital"],
      expectedOutput: "True",
      explanation:
          "Boolean hanya bernilai True atau False. Perhatikan huruf kapital di awal — Python membedakan 'true' dan 'True'.",
      level: QuestionLevel.pemula,
      category: "Tipe Data",
    ),
    QuestionData(
      question:
          "📦 Konstanta\nTampilkan nilai PI yaitu 3.14 menggunakan variabel 'PI'.",
      answer: 'PI = 3.14\nprint(PI)',
      keywords: ["PI = 3.14", "print(PI)", "gunakan huruf kapital PI"],
      expectedOutput: "3.14",
      explanation:
          "Konstanta biasanya ditulis HURUF_KAPITAL sebagai konvensi. Nilai desimal (float) langsung ditulis dengan titik, bukan koma.",
      level: QuestionLevel.pemula,
      category: "Tipe Data",
    ),
    // ── MENENGAH ────────────────────────────────────────────
    QuestionData(
      question: "➕ Aritmatika\nTampilkan hasil dari 10 dikali 5.",
      answer: 'print(10*5)',
      keywords: ["print(...)", "10 * 5", "operator *"],
      expectedOutput: "50",
      explanation:
          "Operator perkalian di Python adalah *. Operasi matematika bisa langsung ditulis di dalam print().",
      level: QuestionLevel.menengah,
      category: "Aritmatika",
    ),
    QuestionData(
      question: "➕ Aritmatika\nTampilkan hasil dari 20 dibagi 4 (bulat).",
      answer: 'print(20//4)',
      keywords: ["print(...)", "20 // 4", "gunakan // untuk bagi bulat"],
      expectedOutput: "5",
      explanation:
          "Ada dua operator pembagian: / menghasilkan float (5.0), sedangkan // menghasilkan integer (5). Gunakan // untuk hasil bulat.",
      level: QuestionLevel.menengah,
      category: "Aritmatika",
    ),
    QuestionData(
      question: "➕ Aritmatika\nTampilkan sisa bagi dari 10 dibagi 3.",
      answer: 'print(10%3)',
      keywords: ["print(...)", "10 % 3", "operator % (modulo)"],
      expectedOutput: "1",
      explanation:
          "Operator % (modulo) menghasilkan sisa pembagian. 10 dibagi 3 = 3 sisa 1, jadi hasilnya 1.",
      level: QuestionLevel.menengah,
      category: "Aritmatika",
    ),
    QuestionData(
      question: "🔗 Logika\nTampilkan hasil dari: apakah 5 lebih besar dari 3?",
      answer: 'print(5 > 3)',
      keywords: ["print(...)", "5 > 3", "operator perbandingan >"],
      expectedOutput: "True",
      explanation:
          "Operator perbandingan (>, <, >=, <=, ==, !=) menghasilkan nilai Boolean. Karena 5 memang lebih besar dari 3, hasilnya True.",
      level: QuestionLevel.menengah,
      category: "Logika",
    ),
    QuestionData(
      question: "🔗 Logika\nTampilkan hasil dari: apakah 10 sama dengan 10?",
      answer: 'print(10 == 10)',
      keywords: ["print(...)", "10 == 10", "gunakan == bukan ="],
      expectedOutput: "True",
      explanation:
          "= digunakan untuk assign nilai ke variabel, sedangkan == digunakan untuk membandingkan dua nilai. Jangan tertukar!",
      level: QuestionLevel.menengah,
      category: "Logika",
    ),
    // ── LANJUTAN ────────────────────────────────────────────
    QuestionData(
      question:
          "🔀 Percabangan\nNilai 'x' adalah 10. Tampilkan 'Positif' jika x lebih besar dari 0.",
      answer: 'x = 10\nif x > 0:\n    print("Positif")',
      keywords: [
        "x = 10",
        "if x > 0:",
        '    print("Positif")',
        "indentasi 4 spasi",
      ],
      expectedOutput: "Positif",
      explanation:
          "Struktur if membutuhkan tanda titik dua (:) di akhir kondisi, lalu isi blok ditulis dengan indentasi 4 spasi. Python sangat ketat soal indentasi!",
      level: QuestionLevel.lanjutan,
      category: "Percabangan",
    ),
    QuestionData(
      question:
          "🔀 Percabangan\nNilai 'nilai' adalah 80. Tampilkan 'Lulus' jika nilai >= 75, tampilkan 'Gagal' jika tidak.",
      answer:
          'nilai = 80\nif nilai >= 75:\n    print("Lulus")\nelse:\n    print("Gagal")',
      keywords: [
        "nilai = 80",
        "if nilai >= 75:",
        '    print("Lulus")',
        "else:",
      ],
      expectedOutput: "Lulus",
      explanation:
          "if-else digunakan untuk dua kemungkinan. Blok else dijalankan jika kondisi if tidak terpenuhi. Keduanya butuh indentasi 4 spasi.",
      level: QuestionLevel.lanjutan,
      category: "Percabangan",
    ),
    QuestionData(
      question:
          "🔁 Perulangan\nGunakan perulangan for untuk menampilkan angka 1 sampai 3.",
      answer: 'for i in range(1, 4):\n    print(i)',
      keywords: ["for i in range(1, 4):", "print(i)", "range(1, 4) → 1,2,3"],
      expectedOutput: "1\n2\n3",
      explanation:
          "range(1, 4) menghasilkan angka 1, 2, 3 — angka akhir tidak termasuk. Variabel i menyimpan nilai setiap iterasi, lalu print(i) menampilkannya.",
      level: QuestionLevel.lanjutan,
      category: "Perulangan",
    ),
  ];

  @override
  void initState() {
    super.initState();
    _cardController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _outputController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );
    _hintController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );
    _explanationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _cardFade = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(parent: _cardController, curve: Curves.easeOut));
    _cardSlide = Tween<Offset>(
      begin: const Offset(0.04, 0),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _cardController, curve: Curves.easeOut));
    _outputFade = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _outputController, curve: Curves.easeOut),
    );
    _hintFade = Tween<double>(
      begin: 0,
      end: 1,
    ).animate(CurvedAnimation(parent: _hintController, curve: Curves.easeOut));

    _cardController.forward();
  }

  @override
  void dispose() {
    _cardController.dispose();
    _outputController.dispose();
    _hintController.dispose();
    _explanationController.dispose();
    _controller.dispose();
    super.dispose();
  }

  // ── Validator kode yang lebih presisi ──────────────────────────
  String runCode(String rawCode) {
    final lines = rawCode.trim().split('\n').map((l) => l.trimRight()).toList();
    final c = lines.join('\n');

    if (_matchPrint(c, 'Belajar Python')) {
      return "Belajar Python";
    }
    if (_matchAssignment(c, 'umur', '17') && _matchPrintVar(c, 'umur')) {
      return "17";
    }
    if (_matchAssignment(c, 'nama', '"Python"') && _matchPrintVar(c, 'nama')) {
      return "Python";
    }
    if (_matchAssignment(c, 'lulus', 'True') && _matchPrintVar(c, 'lulus')) {
      return "True";
    }
    if (_matchAssignment(c, 'PI', '3.14') && _matchPrintVar(c, 'PI')) {
      return "3.14";
    }
    if (RegExp(r'print\s*\(\s*10\s*\*\s*5\s*\)').hasMatch(c) ||
        RegExp(r'print\s*\(\s*50\s*\)').hasMatch(c)) {
      return "50";
    }
    if (RegExp(r'print\s*\(\s*20\s*//\s*4\s*\)').hasMatch(c)) {
      return "5";
    }
    if (RegExp(r'print\s*\(\s*10\s*%\s*3\s*\)').hasMatch(c)) {
      return "1";
    }
    if (RegExp(r'print\s*\(\s*5\s*>\s*3\s*\)').hasMatch(c)) {
      return "True";
    }
    if (RegExp(r'print\s*\(\s*10\s*==\s*10\s*\)').hasMatch(c)) {
      return "True";
    }
    if (RegExp(r'x\s*=\s*10').hasMatch(c) &&
        RegExp(r'if\s+x\s*>\s*0\s*:').hasMatch(c) &&
        RegExp(r'''print\s*\(\s*['"]Positif['"]\s*\)''').hasMatch(c)) {
      return "Positif";
    }
    if (RegExp(r'nilai\s*=\s*80').hasMatch(c) &&
        RegExp(r'if\s+nilai\s*>=\s*75\s*:').hasMatch(c) &&
        RegExp(r'''print\s*\(\s*['"]Lulus['"]\s*\)''').hasMatch(c)) {
      return "Lulus";
    }
    if (RegExp(r'for\s+i\s+in\s+range\s*\(\s*1\s*,\s*4\s*\)\s*:').hasMatch(c) &&
        RegExp(r'print\s*\(\s*i\s*\)').hasMatch(c)) {
      return "1\n2\n3";
    }

    return "❌ Output tidak sesuai";
  }

  bool _matchPrint(String code, String text) {
    return RegExp('print\\s*\\(\\s*[\'"]$text[\'"]\\s*\\)').hasMatch(code);
  }

  bool _matchAssignment(String code, String varName, String value) {
    final pattern = '$varName\\s*=\\s*$value';
    return RegExp(pattern).hasMatch(code);
  }

  bool _matchPrintVar(String code, String varName) {
    return RegExp('print\\s*\\(\\s*$varName\\s*\\)').hasMatch(code);
  }

  void checkAnswer() {
    final userOutput = runCode(_controller.text);
    final q = questions[currentQuestion];
    final correct = userOutput == q.expectedOutput;

    final record = AnswerRecord(
      questionIndex: currentQuestion,
      questionText: q.question,
      userCode: _controller.text,
      userOutput: userOutput,
      expectedOutput: q.expectedOutput,
      isCorrect: correct,
      level: q.level,
      category: q.category,
    );

    setState(() {
      output = userOutput;
      isCorrect = correct;
      if (correct && !soalSudahDinilai.contains(currentQuestion)) {
        score += 10;
        soalSudahDinilai.add(currentQuestion);
      }
      final existingIdx = answerRecords.indexWhere(
        (r) => r.questionIndex == currentQuestion,
      );
      if (existingIdx >= 0) {
        answerRecords[existingIdx] = record;
      } else {
        answerRecords.add(record);
      }
    });

    _outputController
      ..reset()
      ..forward();
  }

  void useHint() {
    if (hintQuota <= 0) return;
    final keywords = List<String>.from(questions[currentQuestion].keywords);
    final nextHint = shownHints.length < keywords.length
        ? keywords[shownHints.length]
        : null;
    if (nextHint == null) return;

    setState(() {
      hintQuota--;
      shownHints.add(nextHint);
      hintVisible = true;
      if (!explanationVisible && isCorrect != true) {
        explanationVisible = true;
        _explanationController
          ..reset()
          ..forward();
      }
    });
    _hintController
      ..reset()
      ..forward();
  }

  void showExplanationDirectly() {
    if (explanationVisible) return;
    setState(() {
      explanationVisible = true;
    });
    _explanationController
      ..reset()
      ..forward();
  }

  void goNext() {
    if (currentQuestion >= questions.length - 1) {
      _showResult();
      return;
    }
    _cardController.reset();
    _outputController.reset();
    _hintController.reset();
    _explanationController.reset();

    setState(() {
      currentQuestion++;
      _controller.clear();
      output = "";
      isCorrect = null;
      shownHints = [];
      hintVisible = false;
      explanationVisible = false;
    });
    _cardController.forward();
  }

  void _showResult() {
    final percentage = (score / (questions.length * 10) * 100).toInt();
    String emoji;
    String message;
    Color resultColor;

    if (percentage >= 80) {
      emoji = '🏆';
      message = 'Luar Biasa!';
      resultColor = kSuccess;
    } else if (percentage >= 50) {
      emoji = '💪';
      message = 'Cukup Baik!\nTerus Semangat!';
      resultColor = kPrimary;
    } else {
      emoji = '📚';
      message = 'Yuk Pelajari Lagi!';
      resultColor = kDanger;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      isDismissible: false,
      enableDrag: false,
      builder: (_) => _ResultSheet(
        score: score,
        total: questions.length * 10,
        percentage: percentage,
        emoji: emoji,
        message: message,
        resultColor: resultColor,
        answerRecords: answerRecords,
        questions: questions,
        onRetry: () {
          Navigator.pop(context);
          _cardController.reset();
          _outputController.reset();
          _explanationController.reset();
          setState(() {
            currentQuestion = 0;
            score = 0;
            output = "";
            isCorrect = null;
            soalSudahDinilai.clear();
            shownHints = [];
            hintVisible = false;
            explanationVisible = false;
            hintQuota = 3;
            answerRecords.clear();
            _controller.clear();
          });
          _cardController.forward();
        },
      ),
    );
  }

  Color _levelColor(QuestionLevel level) {
    switch (level) {
      case QuestionLevel.pemula:
        return kSuccess;
      case QuestionLevel.menengah:
        return kWarning;
      case QuestionLevel.lanjutan:
        return kDanger;
    }
  }

  String _levelLabel(QuestionLevel level) {
    switch (level) {
      case QuestionLevel.pemula:
        return 'PEMULA';
      case QuestionLevel.menengah:
        return 'MENENGAH';
      case QuestionLevel.lanjutan:
        return 'LANJUTAN';
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = questions[currentQuestion];

    return Scaffold(
      backgroundColor: kPageBg,
      resizeToAvoidBottomInset: true,
      body: Column(
        children: [
          _buildHeader(q),
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              child: FadeTransition(
                opacity: _cardFade,
                child: SlideTransition(
                  position: _cardSlide,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ── Soal card (gaya kartu putih seperti Dashboard) ──
                      _questionCard(q),

                      const SizedBox(height: 14),

                      // ── Terminal editor ───────────────────
                      _buildEditor(),

                      const SizedBox(height: 14),

                      // ── Output ────────────────────────────
                      _buildOutput(),

                      // ── Tombol tambahan: Lihat Penjelasan ──
                      if (isCorrect == false && !explanationVisible) ...[
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: showExplanationDirectly,
                            icon: const Icon(Icons.lightbulb_outline, size: 16),
                            label: const Text('Lihat Penjelasan'),
                            style: TextButton.styleFrom(
                              foregroundColor: kWarning,
                              textStyle: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],

                      // ── Hint & Penjelasan ──────────────────
                      if (hintVisible && shownHints.isNotEmpty)
                        FadeTransition(
                          opacity: _hintFade,
                          child: _buildHintCard(),
                        ),

                      const SizedBox(height: 110),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: _buildBottomBar(),
    );
  }

  // ── HEADER (gradient gelap + rounded bottom, mengikuti gaya Dashboard) ──
  Widget _buildHeader(QuestionData q) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [kHeaderDeep, kHeaderMid, kPrimary, kElectric],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: [0.0, 0.3, 0.65, 1.0],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(32),
          bottomRight: Radius.circular(32),
        ),
      ),
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.20),
                      ),
                    ),
                    child: const Icon(
                      Icons.terminal_rounded,
                      color: Colors.white,
                      size: 19,
                    ),
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Text(
                      "Simulasi Python",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.1,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.28),
                      ),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.star_rounded, color: kStar, size: 15),
                        const SizedBox(width: 4),
                        Text(
                          '$score',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                            fontSize: 13,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // ── Kotak info progres, gaya "spotlight" seperti Dashboard ──
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 13,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.30),
                    width: 0.8,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Soal ${currentQuestion + 1} dari ${questions.length}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: _levelColor(q.level).withValues(alpha: 0.28),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(
                              color: _levelColor(
                                q.level,
                              ).withValues(alpha: 0.55),
                            ),
                          ),
                          child: Text(
                            _levelLabel(q.level),
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: LinearProgressIndicator(
                        value: (currentQuestion + 1) / questions.length,
                        minHeight: 7,
                        backgroundColor: Colors.white.withValues(alpha: 0.2),
                        valueColor: const AlwaysStoppedAnimation<Color>(kStar),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Kartu soal (kartu putih dengan aksen warna level, gaya Dashboard) ──
  Widget _questionCard(QuestionData q) {
    final color = _levelColor(q.level);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: color.withValues(alpha: 0.22)),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.10),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 4,
                height: 20,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [kPrimary, kElectric],
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                  ),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'SOAL ${currentQuestion + 1} · ${q.category}',
                  style: TextStyle(
                    color: color,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.6,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            q.question,
            style: const TextStyle(
              color: kTextDark,
              fontSize: 17,
              fontWeight: FontWeight.w600,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }

  // ── Editor terminal (tema gelap dipertahankan untuk nuansa "kode") ──
  Widget _buildEditor() {
    return Container(
      decoration: BoxDecoration(
        color: kTerminalBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: kTerminalBorder),
        boxShadow: [
          BoxShadow(
            color: kPrimary.withValues(alpha: 0.18),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFF161B22),
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(16),
              ),
              border: Border(bottom: BorderSide(color: kTerminalBorder)),
            ),
            child: Row(
              children: [
                _dot(const Color(0xFFFF5F56)),
                const SizedBox(width: 6),
                _dot(const Color(0xFFFFBD2E)),
                const SizedBox(width: 6),
                _dot(const Color(0xFF27C93F)),
                const SizedBox(width: 12),
                Text(
                  'main.py',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.5),
                    fontSize: 12,
                    fontFamily: 'monospace',
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Column(
                  children: List.generate(5, (i) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: Text(
                        '${i + 1}',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.25),
                          fontSize: 13,
                          fontFamily: 'monospace',
                          height: 1.6,
                        ),
                      ),
                    );
                  }),
                ),
                const SizedBox(width: 16),
                Container(width: 1, height: 5 * 20.8, color: kTerminalBorder),
                const SizedBox(width: 14),
                Expanded(
                  child: TextField(
                    controller: _controller,
                    maxLines: 5,
                    style: const TextStyle(
                      color: kTerminalText,
                      fontFamily: 'monospace',
                      fontSize: 13,
                      height: 1.6,
                    ),
                    decoration: const InputDecoration(
                      hintText: '# Ketik kode Python di sini...',
                      hintStyle: TextStyle(
                        color: Color(0xFF484F58),
                        fontFamily: 'monospace',
                        fontSize: 13,
                      ),
                      border: InputBorder.none,
                      isDense: true,
                      contentPadding: EdgeInsets.zero,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Panel output ──
  Widget _buildOutput() {
    return AnimatedBuilder(
      animation: _outputFade,
      builder: (context, child) => Opacity(
        opacity: output.isEmpty ? 1 : _outputFade.value,
        child: child,
      ),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          color: kTerminalBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isCorrect == null
                ? kTerminalBorder
                : isCorrect!
                ? kSuccess.withValues(alpha: 0.6)
                : kDanger.withValues(alpha: 0.6),
            width: isCorrect != null ? 1.5 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF161B22),
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(16),
                ),
                border: Border(bottom: BorderSide(color: kTerminalBorder)),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.terminal,
                    color: Colors.white.withValues(alpha: 0.4),
                    size: 14,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    'OUTPUT',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.4),
                      fontSize: 11,
                      fontFamily: 'monospace',
                      letterSpacing: 1,
                    ),
                  ),
                  const Spacer(),
                  if (isCorrect != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: isCorrect!
                            ? kSuccess.withValues(alpha: 0.15)
                            : kDanger.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        isCorrect! ? '✓ Benar' : '✗ Salah',
                        style: TextStyle(
                          color: isCorrect! ? kSuccess : kDanger,
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                output.isEmpty ? '> _' : '> $output',
                style: TextStyle(
                  color: isCorrect == null
                      ? Colors.white38
                      : isCorrect!
                      ? kSuccess
                      : kDanger,
                  fontFamily: 'monospace',
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Kartu hint & penjelasan (kartu putih, gaya Dashboard) ──
  Widget _buildHintCard() {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 14),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: kSurfaceBlue),
        boxShadow: [
          BoxShadow(
            color: kPrimary.withValues(alpha: 0.06),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Text('🔍', style: TextStyle(fontSize: 14)),
              SizedBox(width: 6),
              Text(
                'Petunjuk',
                style: TextStyle(
                  color: kWarning,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: shownHints
                .map(
                  (hint) => Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: kWarningBg,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: kWarning.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Text(
                      hint,
                      style: const TextStyle(
                        color: kPrimary,
                        fontFamily: 'monospace',
                        fontSize: 13,
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
          if (explanationVisible && isCorrect == false) ...[
            const SizedBox(height: 14),
            Divider(color: kSurfaceBlue, thickness: 1),
            const SizedBox(height: 10),
            Row(
              children: const [
                Text('💡', style: TextStyle(fontSize: 14)),
                SizedBox(width: 6),
                Text(
                  'Penjelasan',
                  style: TextStyle(
                    color: kSuccess,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              questions[currentQuestion].explanation,
              style: const TextStyle(
                color: kTextMid,
                fontSize: 12.5,
                height: 1.6,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Jawaban yang benar:',
              style: TextStyle(color: kTextLight, fontSize: 11),
            ),
            const SizedBox(height: 6),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: kTerminalBg,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: kSuccess.withValues(alpha: 0.4)),
              ),
              child: Text(
                questions[currentQuestion].answer,
                style: const TextStyle(
                  color: kSuccess,
                  fontFamily: 'monospace',
                  fontSize: 12,
                  height: 1.5,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ── Bottom bar mengambang, gaya nav-bar putih seperti Dashboard ──
  Widget _buildBottomBar() {
    return SafeArea(
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: kPrimary.withValues(alpha: 0.14),
              blurRadius: 28,
              offset: const Offset(0, 8),
            ),
            BoxShadow(
              color: kElectric.withValues(alpha: 0.06),
              blurRadius: 48,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Row(
          children: [
            // Tombol hint
            GestureDetector(
              onTap: hintQuota > 0 && isCorrect != true ? useHint : null,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 14,
                ),
                decoration: BoxDecoration(
                  color: hintQuota > 0 && isCorrect != true
                      ? kWarningBg
                      : kSurfaceBlue.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: hintQuota > 0 && isCorrect != true
                        ? kWarning.withValues(alpha: 0.35)
                        : kSurfaceBlue,
                  ),
                ),
                child: Row(
                  children: [
                    Text(
                      '💡',
                      style: TextStyle(
                        fontSize: 16,
                        color: hintQuota > 0 && isCorrect != true
                            ? kWarning
                            : kTextLight,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      '$hintQuota',
                      style: TextStyle(
                        color: hintQuota > 0 && isCorrect != true
                            ? kWarning
                            : kTextLight,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 10),
            // Tombol RUN
            Expanded(
              child: ElevatedButton.icon(
                onPressed: isCorrect == true ? null : checkAnswer,
                icon: const Icon(Icons.play_arrow_rounded, size: 20),
                label: const Text(
                  'RUN',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: kPrimary,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: kSurfaceBlue,
                  disabledForegroundColor: kTextLight,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 0,
                ),
              ),
            ),
            // Tombol NEXT / HASIL (hanya muncul jika benar)
            if (isCorrect == true) ...[
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: goNext,
                  icon: Icon(
                    currentQuestion < questions.length - 1
                        ? Icons.arrow_forward_rounded
                        : Icons.emoji_events_rounded,
                    size: 18,
                  ),
                  label: Text(
                    currentQuestion < questions.length - 1 ? 'NEXT' : 'HASIL',
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: kSuccess,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    elevation: 2,
                    shadowColor: kSuccess.withValues(alpha: 0.4),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _dot(Color color) => Container(
    width: 11,
    height: 11,
    decoration: BoxDecoration(color: color, shape: BoxShape.circle),
  );
}

// ============================================================
//  RESULT BOTTOM SHEET — palet disamakan dengan Dashboard
// ============================================================

class _ResultSheet extends StatefulWidget {
  final int score;
  final int total;
  final int percentage;
  final String emoji;
  final String message;
  final Color resultColor;
  final List<AnswerRecord> answerRecords;
  final List<QuestionData> questions;
  final VoidCallback onRetry;

  const _ResultSheet({
    required this.score,
    required this.total,
    required this.percentage,
    required this.emoji,
    required this.message,
    required this.resultColor,
    required this.answerRecords,
    required this.questions,
    required this.onRetry,
  });

  @override
  State<_ResultSheet> createState() => _ResultSheetState();
}

class _ResultSheetState extends State<_ResultSheet>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnim;
  late Animation<double> _fadeAnim;
  late Animation<double> _scoreAnim;
  bool _showHistory = false;

  static const Color kPrimary = Color(0xFF1A3578);
  static const Color kSuccess = Color(0xFF0F766E);
  static const Color kDanger = Color(0xFFDC2626);
  static const Color kWarning = Color(0xFFD97706);
  static const Color kTextDark = Color(0xFF0D1B4B);
  static const Color kSurfaceBlue = Color(0xFFE8EEFF);

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _scaleAnim = Tween<double>(begin: 0.6, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.6, curve: Curves.elasticOut),
      ),
    );
    _fadeAnim = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.3, 1.0, curve: Curves.easeOut),
      ),
    );
    _scoreAnim = Tween<double>(begin: 0, end: widget.percentage.toDouble())
        .animate(
          CurvedAnimation(
            parent: _controller,
            curve: const Interval(0.4, 1.0, curve: Curves.easeOut),
          ),
        );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Color _levelColor(QuestionLevel level) {
    switch (level) {
      case QuestionLevel.pemula:
        return kSuccess;
      case QuestionLevel.menengah:
        return kWarning;
      case QuestionLevel.lanjutan:
        return kDanger;
    }
  }

  String _levelLabel(QuestionLevel level) {
    switch (level) {
      case QuestionLevel.pemula:
        return 'Pemula';
      case QuestionLevel.menengah:
        return 'Menengah';
      case QuestionLevel.lanjutan:
        return 'Lanjutan';
    }
  }

  @override
  Widget build(BuildContext context) {
    final correctCount = widget.answerRecords.where((r) => r.isCorrect).length;
    final wrongCount = widget.answerRecords.where((r) => !r.isCorrect).length;

    return DraggableScrollableSheet(
      initialChildSize: 0.92,
      minChildSize: 0.6,
      maxChildSize: 0.95,
      builder: (_, scrollCtrl) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: ListView(
          controller: scrollCtrl,
          padding: const EdgeInsets.fromLTRB(28, 16, 28, 32),
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 24),
            ScaleTransition(
              scale: _scaleAnim,
              child: Center(
                child: Container(
                  width: 90,
                  height: 90,
                  decoration: BoxDecoration(
                    color: widget.resultColor.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: widget.resultColor.withValues(alpha: 0.3),
                      width: 3,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      widget.emoji,
                      style: const TextStyle(fontSize: 44),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            FadeTransition(
              opacity: _fadeAnim,
              child: Text(
                widget.message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: widget.resultColor,
                  height: 1.3,
                ),
              ),
            ),
            const SizedBox(height: 20),
            FadeTransition(
              opacity: _fadeAnim,
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      widget.resultColor.withValues(alpha: 0.06),
                      widget.resultColor.withValues(alpha: 0.12),
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: widget.resultColor.withValues(alpha: 0.2),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: _statCol(
                        'Skor',
                        '${widget.score}',
                        'dari ${widget.total}',
                        widget.resultColor,
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 55,
                      color: widget.resultColor.withValues(alpha: 0.2),
                    ),
                    Expanded(
                      child: AnimatedBuilder(
                        animation: _scoreAnim,
                        builder: (_, _) => _statCol(
                          'Persentase',
                          '${_scoreAnim.value.toInt()}%',
                          'benar',
                          widget.resultColor,
                        ),
                      ),
                    ),
                    Container(
                      width: 1,
                      height: 55,
                      color: widget.resultColor.withValues(alpha: 0.2),
                    ),
                    Expanded(
                      child: _statCol(
                        'Dijawab',
                        '${widget.answerRecords.length}',
                        'soal',
                        widget.resultColor,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            FadeTransition(
              opacity: _fadeAnim,
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: kSuccess.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: kSuccess.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            '✓ Benar',
                            style: TextStyle(
                              color: kSuccess,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '$correctCount soal',
                            style: TextStyle(
                              color: kSuccess.withValues(alpha: 0.7),
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      decoration: BoxDecoration(
                        color: kDanger.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: kDanger.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Column(
                        children: [
                          Text(
                            '✗ Salah',
                            style: TextStyle(
                              color: kDanger,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '$wrongCount soal',
                            style: TextStyle(
                              color: kDanger.withValues(alpha: 0.7),
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            FadeTransition(
              opacity: _fadeAnim,
              child: GestureDetector(
                onTap: () => setState(() => _showHistory = !_showHistory),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF5F7FF),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: kSurfaceBlue),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.history_rounded,
                        color: kPrimary,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      const Text(
                        'Riwayat Jawaban',
                        style: TextStyle(
                          color: kPrimary,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
                        ),
                      ),
                      const Spacer(),
                      Icon(
                        _showHistory
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        color: kPrimary,
                        size: 20,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (_showHistory) ...[
              const SizedBox(height: 10),
              ...widget.answerRecords.map((record) {
                return Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: record.isCorrect
                        ? kSuccess.withValues(alpha: 0.05)
                        : kDanger.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: record.isCorrect
                          ? kSuccess.withValues(alpha: 0.3)
                          : kDanger.withValues(alpha: 0.3),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: _levelColor(
                                record.level,
                              ).withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              _levelLabel(record.level),
                              style: TextStyle(
                                color: _levelColor(record.level),
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 6),
                          Text(
                            record.category,
                            style: TextStyle(
                              color: Colors.grey.shade500,
                              fontSize: 11,
                            ),
                          ),
                          const Spacer(),
                          Icon(
                            record.isCorrect
                                ? Icons.check_circle_rounded
                                : Icons.cancel_rounded,
                            color: record.isCorrect ? kSuccess : kDanger,
                            size: 18,
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        record.questionText
                            .split('\n')
                            .last
                            .replaceAll(RegExp(r'^[📦➕🔗🔀🔁]\s*'), ''),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: kTextDark,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (!record.isCorrect) ...[
                        const SizedBox(height: 8),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: const Color(0xFF0D1117),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Jawaban kamu:',
                                style: TextStyle(
                                  color: Colors.white38,
                                  fontSize: 10,
                                ),
                              ),
                              Text(
                                record.userCode.trim().isEmpty
                                    ? '(kosong)'
                                    : record.userCode.trim(),
                                style: const TextStyle(
                                  color: kDanger,
                                  fontFamily: 'monospace',
                                  fontSize: 11,
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Jawaban benar:',
                                style: TextStyle(
                                  color: Colors.white38,
                                  fontSize: 10,
                                ),
                              ),
                              Text(
                                widget.questions[record.questionIndex].answer,
                                style: const TextStyle(
                                  color: kSuccess,
                                  fontFamily: 'monospace',
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              }),
            ],
            const SizedBox(height: 20),
            FadeTransition(
              opacity: _fadeAnim,
              child: ElevatedButton.icon(
                onPressed: widget.onRetry,
                icon: const Icon(Icons.refresh_rounded, size: 18),
                label: const Text(
                  'Ulangi Latihan',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  backgroundColor: kPrimary,
                  foregroundColor: Colors.white,
                  elevation: 3,
                  shadowColor: kPrimary.withValues(alpha: 0.4),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _statCol(String label, String value, String sub, Color color) {
    return Column(
      children: [
        Text(
          label,
          style: TextStyle(
            color: color.withValues(alpha: 0.8),
            fontSize: 12,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 28,
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(
          sub,
          style: TextStyle(color: color.withValues(alpha: 0.6), fontSize: 11),
        ),
      ],
    );
  }
}
