import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:media_pembelajaran/Siswa/dashboard_siswa.dart';

class LatihanSoalPage extends StatefulWidget {
  final String idLatihan;
  final String judulLatihan;

  const LatihanSoalPage({
    super.key,
    required this.idLatihan,
    required this.judulLatihan,
  });

  @override
  State<LatihanSoalPage> createState() => _LatihanSoalPageState();
}

class _LatihanSoalPageState extends State<LatihanSoalPage> {
  List<QueryDocumentSnapshot> _soalList = [];
  bool _isLoading = true;
  bool _isSubmitting = false;
  bool _sudahDikumpulkan = false;

  final Map<String, int> _jawabanTerpilih = {};
  final PageController _pageCtrl = PageController();
  final ScrollController _navScrollCtrl = ScrollController();
  int _currentIndex = 0;

  int _skorTotal = 0;
  int _totalBobot = 0;
  int _jumlahBenar = 0;

  @override
  void initState() {
    super.initState();
    _muatSoal();
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    _navScrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _muatSoal() async {
    final snapshot = await FirebaseFirestore.instance
        .collection('soal_latihan')
        .where('id_latihan', isEqualTo: widget.idLatihan)
        .get();

    setState(() {
      _soalList = snapshot.docs;
      _isLoading = false;
    });
  }

  Future<void> _submitJawaban() async {
    if (_jawabanTerpilih.length < _soalList.length) {
      _showSnack("Semua soal harus dijawab terlebih dahulu", isError: true);
      _goToQuestion(_indexSoalBelumDijawab());
      return;
    }

    setState(() => _isSubmitting = true);

    int skor = 0;
    int totalBobot = 0;
    int jumlahBenar = 0;
    final List<Map<String, dynamic>> jawabanList = [];

    for (final doc in _soalList) {
      final data = doc.data() as Map<String, dynamic>;
      final idSoal = doc.id;
      final jawabanBenar = data['jawaban_benar'] ?? 0;
      final bobot = ((data['bobot_nilai'] ?? 0) as num).toInt();
      final jawabanDipilih = _jawabanTerpilih[idSoal] ?? -1;

      totalBobot += bobot;
      if (jawabanDipilih == jawabanBenar) {
        skor += bobot;
        jumlahBenar++;
      }

      jawabanList.add({'id_soal': idSoal, 'jawaban_dipilih': jawabanDipilih});
    }

    final uidSiswa = FirebaseAuth.instance.currentUser!.uid;

    try {
      await FirebaseFirestore.instance.collection('hasil_latihan').add({
        'id_latihan': widget.idLatihan,
        'uid': uidSiswa,
        'jawaban': jawabanList,
        'skor': skor,
        'waktu_mengerjakan': FieldValue.serverTimestamp(),
      });

      setState(() {
        _skorTotal = skor;
        _totalBobot = totalBobot;
        _jumlahBenar = jumlahBenar;
        _sudahDikumpulkan = true;
        _isSubmitting = false;
      });
      HapticFeedback.mediumImpact();
    } catch (e) {
      if (mounted) {
        _showSnack("Gagal mengirim jawaban: $e", isError: true);
        setState(() => _isSubmitting = false);
      }
    }
  }

  int _indexSoalBelumDijawab() {
    for (var i = 0; i < _soalList.length; i++) {
      if (!_jawabanTerpilih.containsKey(_soalList[i].id)) return i;
    }
    return 0;
  }

  void _showSnack(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? AppColors.red : AppColors.primary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  void _goToQuestion(int index) {
    _pageCtrl.animateToPage(
      index,
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeOutCubic,
    );
    _scrollNavTo(index);
  }

  void _scrollNavTo(int index) {
    if (!_navScrollCtrl.hasClients) return;
    const itemWidth = 42.0;
    final target = (itemWidth * index) - 100;
    _navScrollCtrl.animateTo(
      target.clamp(0.0, _navScrollCtrl.position.maxScrollExtent),
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOut,
    );
  }

  Future<bool> _confirmKeluar() async {
    if (_sudahDikumpulkan || _jawabanTerpilih.isEmpty) return true;
    final keluar = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: const Text(
          'Keluar dari Latihan?',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
        content: const Text(
          'Jawaban yang sudah kamu isi belum dikumpulkan dan akan hilang jika keluar sekarang.',
          style: TextStyle(color: AppColors.textMid),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Lanjutkan Mengerjakan'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.red,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Keluar'),
          ),
        ],
      ),
    );
    return keluar ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _sudahDikumpulkan || _jawabanTerpilih.isEmpty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final keluar = await _confirmKeluar();
        if (keluar && mounted) Navigator.pop(context);
      },
      child: Scaffold(
        backgroundColor: AppColors.pageBg,
        appBar: AppBar(
          backgroundColor: AppColors.primary,
          foregroundColor: Colors.white,
          elevation: 0,
          title: Text(
            _sudahDikumpulkan ? "Hasil Latihan" : widget.judulLatihan,
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
          ),
          automaticallyImplyLeading: !_sudahDikumpulkan,
          leading: _sudahDikumpulkan
              ? null
              : IconButton(
                  icon: const Icon(Icons.arrow_back_rounded),
                  onPressed: () async {
                    final keluar = await _confirmKeluar();
                    if (keluar && mounted) Navigator.pop(context);
                  },
                ),
        ),
        body: _isLoading
            ? _buildLoading()
            : _soalList.isEmpty
            ? _buildEmpty()
            : _sudahDikumpulkan
            ? _buildTampilanHasil()
            : _buildTampilanSoal(),
      ),
    );
  }

  Widget _buildLoading() {
    return const Center(
      child: CircularProgressIndicator(color: AppColors.primary),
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
                color: AppColors.surfaceBlue,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.quiz_rounded,
                color: AppColors.primary,
                size: 40,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              "Belum Ada Soal",
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w800,
                color: AppColors.textDark,
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              "Soal untuk latihan ini belum tersedia.",
              style: TextStyle(fontSize: 12.5, color: AppColors.textLight),
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  //  MODE MENGERJAKAN — swipeable per soal + progress bar + navigator dot
  // ═══════════════════════════════════════════════════════════
  Widget _buildTampilanSoal() {
    final labelHuruf = ['A', 'B', 'C', 'D', 'E'];
    final progress = (_currentIndex + 1) / _soalList.length;

    return Column(
      children: [
        _buildProgressHeader(progress),
        Expanded(
          child: PageView.builder(
            controller: _pageCtrl,
            itemCount: _soalList.length,
            onPageChanged: (i) {
              setState(() => _currentIndex = i);
              _scrollNavTo(i);
            },
            itemBuilder: (context, index) {
              final doc = _soalList[index];
              final data = doc.data() as Map<String, dynamic>;
              final idSoal = doc.id;
              final pertanyaan = data['pertanyaan'] ?? '-';
              final pilihan = List<String>.from(data['pilihan_jawaban'] ?? []);

              return AnimatedBuilder(
                animation: _pageCtrl,
                builder: (context, child) {
                  double offsetValue = 0;
                  if (_pageCtrl.position.haveDimensions) {
                    offsetValue =
                        (_pageCtrl.page ?? _currentIndex.toDouble()) - index;
                  } else {
                    offsetValue = (_currentIndex - index).toDouble();
                  }
                  final clamped = offsetValue.clamp(-1.0, 1.0);
                  return Opacity(
                    opacity: 1 - clamped.abs() * 0.4,
                    child: Transform.scale(
                      scale: 1 - clamped.abs() * 0.06,
                      child: child,
                    ),
                  );
                },
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(18, 16, 18, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.primary.withValues(alpha: 0.06),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Container(
                                  width: 30,
                                  height: 30,
                                  decoration: const BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        AppColors.primary,
                                        AppColors.electric,
                                      ],
                                      begin: Alignment.topLeft,
                                      end: Alignment.bottomRight,
                                    ),
                                    shape: BoxShape.circle,
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    "${index + 1}",
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  "Soal ${index + 1} dari ${_soalList.length}",
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: AppColors.textLight,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Text(
                              pertanyaan,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 16,
                                color: AppColors.textDark,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      ...List.generate(pilihan.length, (i) {
                        final selected = _jawabanTerpilih[idSoal] == i;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _JawabanOption(
                            label: labelHuruf[i],
                            text: pilihan[i],
                            selected: selected,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() => _jawabanTerpilih[idSoal] = i);
                              if (index < _soalList.length - 1) {
                                Future.delayed(
                                  const Duration(milliseconds: 260),
                                  () {
                                    if (mounted && _currentIndex == index) {
                                      _goToQuestion(index + 1);
                                    }
                                  },
                                );
                              }
                            },
                          ),
                        );
                      }),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        _buildBottomNav(),
      ],
    );
  }

  Widget _buildProgressHeader(double progress) {
    final answeredCount = _jawabanTerpilih.length;
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 14),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: progress),
                    duration: const Duration(milliseconds: 320),
                    builder: (_, value, _) => LinearProgressIndicator(
                      value: value,
                      minHeight: 8,
                      backgroundColor: AppColors.surfaceBlue,
                      valueColor: const AlwaysStoppedAnimation(
                        AppColors.primaryLight,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 250),
                transitionBuilder: (child, anim) =>
                    ScaleTransition(scale: anim, child: child),
                child: Container(
                  key: ValueKey(answeredCount),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceBlue,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '$answeredCount/${_soalList.length}',
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      color: AppColors.primary,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 34,
            child: ListView.separated(
              controller: _navScrollCtrl,
              scrollDirection: Axis.horizontal,
              itemCount: _soalList.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, i) {
                final doc = _soalList[i];
                final idSoal = doc.id;
                final answered = _jawabanTerpilih.containsKey(idSoal);
                final isCurrent = i == _currentIndex;
                return GestureDetector(
                  onTap: () => _goToQuestion(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: isCurrent
                          ? AppColors.primary
                          : answered
                          ? AppColors.primary.withValues(alpha: 0.12)
                          : AppColors.surfaceBlue,
                      shape: BoxShape.circle,
                      border: isCurrent
                          ? Border.all(color: AppColors.electric, width: 2)
                          : null,
                    ),
                    alignment: Alignment.center,
                    child: answered && !isCurrent
                        ? const Icon(
                            Icons.check_rounded,
                            size: 16,
                            color: AppColors.primary,
                          )
                        : Text(
                            "${i + 1}",
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: isCurrent
                                  ? Colors.white
                                  : AppColors.textLight,
                            ),
                          ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomNav() {
    final isLast = _currentIndex == _soalList.length - 1;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          if (_currentIndex > 0)
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () => _goToQuestion(_currentIndex - 1),
                icon: const Icon(Icons.arrow_back_rounded, size: 18),
                label: const Text("Sebelumnya"),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primary,
                  side: const BorderSide(color: AppColors.surfaceBlue),
                  padding: const EdgeInsets.symmetric(vertical: 13),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          if (_currentIndex > 0) const SizedBox(width: 10),
          Expanded(
            flex: _currentIndex > 0 ? 1 : 2,
            child: ElevatedButton.icon(
              onPressed: _isSubmitting
                  ? null
                  : isLast
                  ? _submitJawaban
                  : () => _goToQuestion(_currentIndex + 1),
              icon: _isSubmitting
                  ? const SizedBox.shrink()
                  : Icon(
                      isLast
                          ? Icons.check_circle_rounded
                          : Icons.arrow_forward_rounded,
                      size: 18,
                    ),
              label: _isSubmitting
                  ? const SizedBox(
                      height: 18,
                      width: 18,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2,
                      ),
                    )
                  : Text(
                      isLast
                          ? "Kumpulkan (${_jawabanTerpilih.length}/${_soalList.length})"
                          : "Selanjutnya",
                    ),
              style: ElevatedButton.styleFrom(
                backgroundColor: isLast ? AppColors.teal : AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 13),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  //  MODE HASIL
  // ═══════════════════════════════════════════════════════════
  Widget _buildTampilanHasil() {
    final labelHuruf = ['A', 'B', 'C', 'D', 'E'];
    final persentase = _totalBobot == 0 ? 0.0 : _skorTotal / _totalBobot;
    final lulus = persentase >= 0.7;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Container(
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF060E2B), Color(0xFF1A3578), Color(0xFF1D4ED8)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(22),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withValues(alpha: 0.25),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Column(
              children: [
                Text(
                  widget.judulLatihan,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: persentase),
                  duration: const Duration(milliseconds: 900),
                  curve: Curves.easeOutCubic,
                  builder: (_, value, _) => Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 120,
                        height: 120,
                        child: CircularProgressIndicator(
                          value: value,
                          strokeWidth: 9,
                          backgroundColor: Colors.white.withValues(alpha: 0.14),
                          valueColor: const AlwaysStoppedAnimation(
                            Color(0xFF38BDF8),
                          ),
                        ),
                      ),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            "$_skorTotal",
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 32,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          Text(
                            "/ $_totalBobot",
                            style: const TextStyle(
                              color: Colors.white60,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0, end: 1),
                  duration: const Duration(milliseconds: 700),
                  curve: Curves.easeOut,
                  builder: (_, value, child) => Opacity(
                    opacity: value,
                    child: Transform.scale(
                      scale: 0.85 + value * 0.15,
                      child: child,
                    ),
                  ),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: (lulus ? AppColors.teal : AppColors.red)
                          .withValues(alpha: 0.85),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          lulus
                              ? Icons.emoji_events_rounded
                              : Icons.trending_up_rounded,
                          color: Colors.white,
                          size: 15,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          lulus ? 'Kerja Bagus!' : 'Perlu Belajar Lagi',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    "Benar $_jumlahBenar dari ${_soalList.length} soal",
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Container(
              width: 4,
              height: 20,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.headerMid, AppColors.headerAccent],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 10),
            const Text(
              "Pembahasan",
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 16,
                color: AppColors.textDark,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ...List.generate(_soalList.length, (index) {
          final doc = _soalList[index];
          final data = doc.data() as Map<String, dynamic>;
          final idSoal = doc.id;
          final pertanyaan = data['pertanyaan'] ?? '-';
          final pilihan = List<String>.from(data['pilihan_jawaban'] ?? []);
          final jawabanBenar = data['jawaban_benar'] ?? 0;
          final jawabanDipilih = _jawabanTerpilih[idSoal] ?? -1;
          final benar = jawabanDipilih == jawabanBenar;

          return _PembahasanCard(
            index: index,
            delay: index * 70,
            benar: benar,
            child: Padding(
              padding: const EdgeInsets.all(16),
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
                        color: benar ? AppColors.teal : AppColors.red,
                        size: 22,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          "${index + 1}. $pertanyaan",
                          style: const TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 14,
                            color: AppColors.textDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: (benar ? AppColors.tealBg : AppColors.redBg),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      "Jawaban kamu: ${jawabanDipilih >= 0 ? '${labelHuruf[jawabanDipilih]}. ${pilihan[jawabanDipilih]}' : '-'}",
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: benar ? AppColors.teal : AppColors.red,
                      ),
                    ),
                  ),
                  if (!benar) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: AppColors.tealBg,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        "Jawaban benar: ${labelHuruf[jawabanBenar]}. ${pilihan[jawabanBenar]}",
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: AppColors.teal,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        }),
        const SizedBox(height: 8),
        SizedBox(
          width: double.infinity,
          height: 50,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            onPressed: () => Navigator.pop(context),
            icon: const Icon(Icons.arrow_back_rounded, size: 18),
            label: const Text(
              "Kembali ke Daftar Latihan",
              style: TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  KARTU PEMBAHASAN — muncul bertahap (staggered fade + slide)
// ═══════════════════════════════════════════════════════════
class _PembahasanCard extends StatefulWidget {
  final int index;
  final int delay;
  final bool benar;
  final Widget child;

  const _PembahasanCard({
    required this.index,
    required this.delay,
    required this.benar,
    required this.child,
  });

  @override
  State<_PembahasanCard> createState() => _PembahasanCardState();
}

class _PembahasanCardState extends State<_PembahasanCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
  );
  late final Animation<double> _fade = CurvedAnimation(
    parent: _ctrl,
    curve: Curves.easeOut,
  );
  late final Animation<Offset> _slide = Tween<Offset>(
    begin: const Offset(0, 0.08),
    end: Offset.zero,
  ).animate(CurvedAnimation(parent: _ctrl, curve: Curves.easeOutCubic));

  @override
  void initState() {
    super.initState();
    Future.delayed(Duration(milliseconds: widget.delay), () {
      if (mounted) _ctrl.forward();
    });
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(
        position: _slide,
        child: Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: (widget.benar ? AppColors.teal : AppColors.red).withValues(
                alpha: 0.2,
              ),
              width: 0.8,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: widget.child,
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════
//  OPSI JAWABAN — kartu pilihan interaktif dengan efek tekan
// ═══════════════════════════════════════════════════════════
class _JawabanOption extends StatefulWidget {
  final String label;
  final String text;
  final bool selected;
  final VoidCallback onTap;

  const _JawabanOption({
    required this.label,
    required this.text,
    required this.selected,
    required this.onTap,
  });

  @override
  State<_JawabanOption> createState() => _JawabanOptionState();
}

class _JawabanOptionState extends State<_JawabanOption> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: _pressed ? 0.97 : 1.0,
      duration: const Duration(milliseconds: 100),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          onTap: widget.onTap,
          onTapDown: (_) => setState(() => _pressed = true),
          onTapCancel: () => setState(() => _pressed = false),
          onTapUp: (_) => setState(() => _pressed = false),
          borderRadius: BorderRadius.circular(14),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: widget.selected ? AppColors.surfaceBlue : Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: widget.selected
                    ? AppColors.primary
                    : const Color(0xFFE5E9F5),
                width: widget.selected ? 1.6 : 1,
              ),
              boxShadow: widget.selected
                  ? [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.12),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ]
                  : [],
            ),
            child: Row(
              children: [
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: widget.selected
                        ? AppColors.primary
                        : AppColors.surfaceBlue,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    widget.label,
                    style: TextStyle(
                      color: widget.selected ? Colors.white : AppColors.textMid,
                      fontWeight: FontWeight.w800,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    widget.text,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: widget.selected
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: AppColors.textDark,
                      height: 1.3,
                    ),
                  ),
                ),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 180),
                  child: widget.selected
                      ? const Icon(
                          Icons.check_circle_rounded,
                          key: ValueKey('checked'),
                          color: AppColors.primary,
                          size: 20,
                        )
                      : const SizedBox(key: ValueKey('unchecked')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
