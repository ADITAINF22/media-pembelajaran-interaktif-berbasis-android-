import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';

/// ═══════════════════════════════════════════════════════════════
/// QUESTION CACHE SERVICE
///
/// Tujuan:
/// 1. Mendeteksi pertanyaan yang "mirip" (bukan harus sama persis huruf
///    demi huruf) dengan cara menormalisasi teks: huruf kecil semua,
///    hapus tanda baca, hapus kata-kata umum (stopword) yang tidak
///    mengandung makna inti ("apa", "itu", "jelaskan", dst), lalu
///    urutkan kata yang tersisa.
/// 2. Mengubah hasil normalisasi itu menjadi hash SHA-256 sebagai
///    "kunci" pertanyaan -> dipakai sebagai document ID di Firestore.
/// 3. Menyimpan & mengambil jawaban dari koleksi `cache_jawaban`
///    di Firestore, supaya SEMUA siswa berbagi cache yang sama dan
///    tidak perlu memanggil API Gemini berulang-ulang untuk
///    pertanyaan yang esensinya sama.
/// ═══════════════════════════════════════════════════════════════
class QuestionCacheService {
  QuestionCacheService({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _col =>
      _firestore.collection('cache_jawaban');

  /// Kata-kata umum dalam Bahasa Indonesia yang TIDAK mengubah makna inti
  /// pertanyaan. Dengan menghapus kata-kata ini, "apa itu variabel" dan
  /// "jelaskan variabel" akan menghasilkan normalisasi yang sama: "variabel".
  static const Set<String> _stopwords = {
    'apa',
    'itu',
    'apakah',
    'adalah',
    'jelaskan',
    'jelasin',
    'tolong',
    'coba',
    'gimana',
    'bagaimana',
    'cara',
    'kak',
    'min',
    'dong',
    'ya',
    'yg',
    'yang',
    'dan',
    'atau',
    'di',
    'ke',
    'dari',
    'untuk',
    'pada',
    'dengan',
    'dalam',
    'sebuah',
    'sebagai',
    'tentang',
    'mengenai',
    'maksudnya',
    'maksud',
    'kenapa',
    'mengapa',
    'kalau',
    'jika',
    'bisa',
    'boleh',
    'mohon',
    'pls',
    'please',
    'bang',
    'gan',
    'aku',
    'saya',
    'kamu',
    'kita',
    'mau',
    'ingin',
    'pengen',
    'sih',
    'nih',
    'tuh',
    'ini',
    'contoh',
    'contohnya',
    'fungsi',
  };

  /// Menormalisasi teks pertanyaan menjadi bentuk "kata kunci inti"
  /// yang konsisten, terlepas dari variasi susunan kalimat.
  ///
  /// Contoh:
  ///   "Apa itu variabel?"        -> "variabel"
  ///   "Jelaskan variabel dong"   -> "variabel"
  ///   "Coba jelasin apa itu variabel di pemrograman" -> "pemrograman variabel"
  String normalize(String question) {
    var text = question.toLowerCase();

    // Hapus tanda baca & karakter selain huruf/angka/spasi
    text = text.replaceAll(RegExp(r'[^\w\s]'), ' ');

    // Pecah jadi kata, hapus stopword & kata kosong
    final words = text
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty && !_stopwords.contains(w))
        .toList();

    // Urutkan supaya susunan kata tidak mempengaruhi hasil
    // ("variabel dan tipe data" vs "tipe data dan variabel" -> sama)
    words.sort();

    return words.join(' ');
  }

  /// Membuat kunci unik (hash) dari hasil normalisasi.
  /// Dipakai sebagai document ID di Firestore.
  String _generateKey(String normalized) {
    final bytes = utf8.encode(normalized);
    return sha256.convert(bytes).toString();
  }

  /// Ambang batas kemiripan (Jaccard similarity) default untuk fuzzy
  /// matching. 1.0 = harus sama persis, 0.0 = apa saja dianggap mirip.
  /// 0.7 artinya minimal 70% kata-kata inti harus beririsan.
  static const double _similarityThreshold = 0.7;

  /// Ambang batas yang lebih longgar, dipakai KHUSUS sebagai jaring
  /// pengaman ketika API Gemini gagal (misal kuota habis). Di situasi
  /// ini kita lebih memilih memberi jawaban yang "cukup mirip"
  /// daripada tidak memberi jawaban sama sekali.
  static const double _relaxedSimilarityThreshold = 0.4;

  /// Menghitung Jaccard similarity antara dua string yang SUDAH
  /// dinormalisasi (kumpulan kata dipisah spasi).
  ///
  /// Rumus: |irisan kata| / |gabungan kata|
  /// Contoh: "variabel tipe data" vs "variabel data"
  ///   irisan = {variabel, data} -> 2
  ///   gabungan = {variabel, tipe, data} -> 3
  ///   similarity = 2/3 = 0.67
  double _jaccardSimilarity(String a, String b) {
    final setA = a.split(' ').where((w) => w.isNotEmpty).toSet();
    final setB = b.split(' ').where((w) => w.isNotEmpty).toSet();
    if (setA.isEmpty || setB.isEmpty) return 0.0;

    final intersection = setA.intersection(setB).length;
    final union = setA.union(setB).length;
    return intersection / union;
  }

  /// Mengecek apakah pertanyaan ini (exact match) sudah pernah dijawab.
  /// Cepat karena langsung ambil by document ID (tidak scan koleksi).
  Future<Map<String, dynamic>?> _getExactMatch(String normalized) async {
    final key = _generateKey(normalized);
    try {
      final doc = await _col.doc(key).get();
      if (doc.exists) return {'id': key, ...doc.data()!};
    } catch (_) {}
    return null;
  }

  /// Mencari pertanyaan yang MIRIP (bukan exact match) di antara cache
  /// yang sudah ada, pakai Jaccard similarity. Ini scan sejumlah dokumen
  /// terbaru/paling sering dipakai, jadi tidak perlu scan seluruh koleksi.
  ///
  /// [threshold] bisa diturunkan (misal saat API Gemini gagal karena
  /// kuota habis) supaya lebih mudah menemukan kandidat jawaban lama,
  /// dengan konsekuensi kecocokan makna yang sedikit lebih longgar.
  Future<Map<String, dynamic>?> _getFuzzyMatch(
    String normalized, {
    double threshold = _similarityThreshold,
  }) async {
    try {
      // Ambil kandidat: dokumen yang paling sering dipakai duluan,
      // supaya pertanyaan populer lebih cepat ketemu & membatasi read.
      final snapshot = await _col
          .orderBy('jumlah_dipakai', descending: true)
          .limit(50)
          .get();

      String? bestId;
      Map<String, dynamic>? bestData;
      double bestScore = 0.0;

      for (final doc in snapshot.docs) {
        final data = doc.data();
        final candidateNormalized =
            data['pertanyaan_dinormalisasi'] as String? ?? '';
        if (candidateNormalized.isEmpty) continue;

        final score = _jaccardSimilarity(normalized, candidateNormalized);
        if (score > bestScore) {
          bestScore = score;
          bestId = doc.id;
          bestData = data;
        }
      }

      if (bestScore >= threshold && bestData != null) {
        return {'id': bestId, ...bestData};
      }
    } catch (_) {
      // Firestore error/offline -> anggap tidak ada fuzzy match.
    }
    return null;
  }

  /// Update statistik pemakaian sebuah dokumen cache (opsional, untuk
  /// analitik guru). Dipisah jadi method sendiri supaya bisa dipakai
  /// ulang oleh getCachedAnswer() maupun getRelaxedFallbackAnswer().
  void _bumpUsageStats(String docId) {
    _col
        .doc(docId)
        .update({
          'jumlah_dipakai': FieldValue.increment(1),
          'terakhir_dipakai': FieldValue.serverTimestamp(),
        })
        .catchError((_) {});
  }

  /// Mengecek apakah pertanyaan ini (atau pertanyaan yang semakna/mirip)
  /// sudah pernah dijawab sebelumnya. Mengembalikan jawaban dari cache
  /// jika ada, atau null jika belum ada / pertanyaan terlalu pendek
  /// untuk dicache (misal cuma 1 kata umum yang ke-filter semua).
  ///
  /// Urutan pencarian:
  /// 1. Exact match (cepat, 1 read) -> kalau ketemu, langsung pakai.
  /// 2. Fuzzy match (Jaccard similarity, threshold ketat) -> kalau tidak
  ///    ada exact match, cari yang paling mirip di antara pertanyaan
  ///    populer.
  Future<String?> getCachedAnswer(String question) async {
    final normalized = normalize(question);
    if (normalized.isEmpty) return null; // terlalu umum, jangan cache

    Map<String, dynamic>? match = await _getExactMatch(normalized);
    match ??= await _getFuzzyMatch(normalized);

    if (match == null) return null;

    final answer = match['jawaban'] as String?;
    if (answer == null || answer.isEmpty) return null;

    final docId = match['id'] as String?;
    if (docId != null) _bumpUsageStats(docId);

    return answer;
  }

  /// Jaring pengaman KHUSUS untuk dipakai saat panggilan ke Gemini gagal
  /// (misal statusCode 429 / kuota API habis). Berbeda dari
  /// [getCachedAnswer], method ini memakai ambang kemiripan yang lebih
  /// longgar ([_relaxedSimilarityThreshold]), supaya siswa tetap punya
  /// peluang dapat jawaban walau tidak 100% identik dengan yang pernah
  /// ditanyakan sebelumnya.
  ///
  /// PENTING: karena ambangnya longgar, jawaban yang didapat bisa saja
  /// kurang pas untuk pertanyaan yang sekarang. Sebaiknya UI menandai
  /// jawaban ini sebagai "jawaban dari cache, mungkin kurang sesuai"
  /// alih-alih menampilkannya seolah jawaban baru dari AI.
  Future<String?> getRelaxedFallbackAnswer(String question) async {
    final normalized = normalize(question);
    if (normalized.isEmpty) return null;

    // Tetap coba exact match dulu (kalau ternyata ada, ini jawaban
    // paling akurat yang bisa didapat).
    Map<String, dynamic>? match = await _getExactMatch(normalized);

    // Kalau tidak ada exact match, turunkan standar kemiripan.
    match ??= await _getFuzzyMatch(
      normalized,
      threshold: _relaxedSimilarityThreshold,
    );

    if (match == null) return null;

    final answer = match['jawaban'] as String?;
    if (answer == null || answer.isEmpty) return null;

    final docId = match['id'] as String?;
    if (docId != null) _bumpUsageStats(docId);

    return answer;
  }

  /// Menyimpan jawaban baru ke cache supaya bisa dipakai ulang oleh
  /// siswa lain yang menanyakan hal yang semakna.
  Future<void> saveAnswer({
    required String question,
    required String answer,
  }) async {
    final normalized = normalize(question);
    if (normalized.isEmpty) return; // jangan cache pertanyaan terlalu umum

    final key = _generateKey(normalized);

    try {
      await _col.doc(key).set({
        'pertanyaan_asli': question,
        'pertanyaan_dinormalisasi': normalized,
        'jawaban': answer,
        'jumlah_dipakai': 1,
        'dibuat_pada': FieldValue.serverTimestamp(),
        'terakhir_dipakai': FieldValue.serverTimestamp(),
      });
    } catch (_) {
      // Kalau gagal simpan cache, tidak masalah — siswa tetap
      // sudah menerima jawabannya, cache hanya optimisasi.
    }
  }
}

/// ═══════════════════════════════════════════════════════════════
/// TOPIC GUARD
///
/// Filter di sisi aplikasi (tanpa panggil API) untuk mengklasifikasi
/// apakah pertanyaan siswa relevan dengan pemrograman dasar.
/// Dipakai untuk dua hal:
///   1. Hard block: pertanyaan yang JELAS di luar topik -> tidak usah
///      panggil API Gemini sama sekali, jawab dengan template lokal.
///   2. Soft signal: pertanyaan yang AMBIGU -> tetap dikirim ke Gemini,
///      tapi dengan instruksi tambahan supaya Gemini lebih waspada.
/// ═══════════════════════════════════════════════════════════════

/// Hasil klasifikasi topik pertanyaan siswa.
enum TopicResult {
  /// Jelas berhubungan dengan pemrograman dasar -> kirim ke Gemini seperti biasa.
  onTopic,

  /// Ambigu / tidak cukup sinyal -> tetap kirim ke Gemini, tapi dengan
  /// instruksi tambahan agar berhati-hati dan tidak melebar dari topik.
  ambiguous,

  /// Jelas TIDAK berhubungan (basa-basi umum, topik lain yang eksplisit)
  /// -> blokir di client, jangan panggil API sama sekali.
  offTopic,
}

class TopicGuard {
  // Kata kunci "kuat" — jarang muncul di luar konteks pemrograman,
  // jadi cukup dipakai sendirian untuk menandai onTopic.
  static const List<String> _strongKeywords = [
    'program',
    'coding',
    'ngoding',
    'variabel',
    'tipe data',
    'percabangan',
    'perulangan',
    'looping',
    'fungsi pemrograman',
    'array',
    'struktur data',
    'algoritma',
    'flowchart',
    'pseudocode',
    'compile',
    'debug',
    'syntax',
    'boolean',
    'operator logika',
    'method',
    'parameter fungsi',
    'return value',
    'dart',
    'python',
    'javascript',
    'flutter',
    'c++',
    'kode program',
    'bahasa pemrograman',
  ];

  // Kata kunci "lemah" — umum, ambigu (bisa muncul di konteks lain).
  // Butuh minimal 2 match untuk cukup yakin onTopic.
  static const List<String> _weakKeywords = [
    'kode',
    'data',
    'if',
    'else',
    'loop',
    'for',
    'while',
    'fungsi',
    'function',
    'list',
    'class',
    'objek',
    'error',
    'output',
    'input',
    'integer',
    'string',
    'double',
    'operator',
    'logika',
  ];

  // Topik yang eksplisit di luar cakupan pemrograman dasar.
  static const List<String> _offTopicHints = [
    'resep',
    'masak',
    'cuaca',
    'film',
    'lagu',
    'artis',
    'bola',
    'sepak bola',
    'politik',
    'presiden',
    'cinta',
    'pacar',
    'jodoh',
    'agama',
    'sholat',
    'zodiak',
    'ramalan',
    'harga saham',
    'kripto',
    'game online',
    'gosip',
  ];

  static int _countMatches(String lower, List<String> keywords) {
    return keywords.where((kw) => lower.contains(kw)).length;
  }

  /// Klasifikasi tiga-tingkat. Dipakai untuk memutuskan apakah perlu
  /// blokir di client, kirim dengan pengingat ekstra, atau kirim normal.
  static TopicResult classify(String question) {
    final lower = question.toLowerCase().trim();
    if (lower.isEmpty) return TopicResult.ambiguous;

    final strongHits = _countMatches(lower, _strongKeywords);
    final weakHits = _countMatches(lower, _weakKeywords);
    final offTopicHits = _countMatches(lower, _offTopicHints);

    // Ada kata kunci kuat -> pasti onTopic, walau ada kata "offTopic" juga
    // (misal: "jelaskan variabel dengan analogi resep masakan" -> tetap dilayani).
    if (strongHits > 0) return TopicResult.onTopic;

    // Tidak ada kata kunci pemrograman sama sekali, tapi ada sinyal offTopic
    // yang jelas -> blokir.
    if (weakHits == 0 && offTopicHits > 0) return TopicResult.offTopic;

    // Ada minimal 2 kata kunci lemah -> anggap cukup yakin onTopic.
    if (weakHits >= 2) return TopicResult.onTopic;

    // 1 kata kunci lemah, atau tidak ada sinyal apapun -> ambigu,
    // biar Gemini yang memutuskan (dengan instruksi ketat).
    return TopicResult.ambiguous;
  }

  /// Dipertahankan untuk kompatibilitas dengan kode lama yang sudah ada.
  static bool looksLikeProgrammingTopic(String question) {
    return classify(question) != TopicResult.offTopic;
  }
}
