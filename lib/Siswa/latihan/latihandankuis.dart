import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:media_pembelajaran/Siswa/kuis/kuis.dart';
import 'package:media_pembelajaran/Siswa/latihan/daftar_latihan.dart';
import 'package:media_pembelajaran/Siswa/dashboard_siswa.dart';

// ═══════════════════════════════════════════════════════════════
//  DESIGN TOKENS
//  Diselaraskan dengan MateriSiswaPage (MateriColors & MateriBreakpoints)
//  supaya tampilan antar halaman konsisten. Kalau MateriColors /
//  MateriBreakpoints sudah bisa diimport langsung dari file materi,
//  kelas-kelas kecil di bawah ini bisa dihapus dan diganti import.
// ═══════════════════════════════════════════════════════════════
class _EvalPalette {
  static const primaryNavy = Color(0xFF0F1E36);
  static const headerEnd = Color(0xFF15356B);
  static const border = Color(0xFFEEF0F4);
}

class _EvalBreakpoints {
  static const double tablet = 600;
  static const double smallDesktop = 900;
  static const double maxContentWidth = 1400;

  static double horizontalPaddingFor(double width) {
    if (width >= smallDesktop) return 32;
    if (width >= tablet) return 24;
    return 20;
  }

  static int columnsFor(double width) => width >= tablet ? 2 : 1;
}

// ═══════════════════════════════════════════════════════════════
//  FLOATING ICON PARTICLES (header)
//  Versi bertema evaluasi (kuis, penilaian, lencana, dst), dibangun
//  dengan pendekatan yang sama seperti di MateriSiswaPage.
// ═══════════════════════════════════════════════════════════════
class _HeaderParticleSpec {
  final IconData icon;
  final double dxBase; // posisi horizontal dasar, relatif (0-1)
  final double size;
  final double speed; // makin besar makin cepat siklusnya
  final double phase; // offset awal siklus (0-1)
  final double sway; // amplitudo goyangan horizontal (px)
  final double opacity;
  final Color color;

  const _HeaderParticleSpec({
    required this.icon,
    required this.dxBase,
    required this.size,
    required this.speed,
    required this.phase,
    required this.sway,
    required this.opacity,
    this.color = Colors.white,
  });
}

class _FloatingHeaderParticles extends StatelessWidget {
  final Animation<double> animation;

  const _FloatingHeaderParticles({required this.animation});

  static const List<_HeaderParticleSpec> _particles = [
    _HeaderParticleSpec(
      icon: Icons.quiz_rounded,
      dxBase: 0.10,
      size: 29,
      speed: 0.85,
      phase: 0.05,
      sway: 14,
      opacity: 0.50,
      color: Color(0xFFF59E0B),
    ),
    _HeaderParticleSpec(
      icon: Icons.check_circle_rounded,
      dxBase: 0.30,
      size: 24,
      speed: 1.1,
      phase: 0.40,
      sway: 12,
      opacity: 0.48,
      color: Color(0xFF7C3AED),
    ),
    _HeaderParticleSpec(
      icon: Icons.assignment_rounded,
      dxBase: 0.52,
      size: 27,
      speed: 0.7,
      phase: 0.65,
      sway: 15,
      opacity: 0.46,
      color: Color(0xFF2563EB),
    ),
    _HeaderParticleSpec(
      icon: Icons.emoji_events_rounded,
      dxBase: 0.72,
      size: 26,
      speed: 1.15,
      phase: 0.20,
      sway: 13,
      opacity: 0.50,
      color: Color(0xFFEC4899),
    ),
    _HeaderParticleSpec(
      icon: Icons.timer_outlined,
      dxBase: 0.90,
      size: 24,
      speed: 0.95,
      phase: 0.85,
      sway: 12,
      opacity: 0.45,
      color: Color(0xFF14B8A6),
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final w = constraints.maxWidth;
          final h = constraints.maxHeight;

          return AnimatedBuilder(
            animation: animation,
            builder: (context, _) {
              return Stack(
                children: _particles.map((p) {
                  final t = (animation.value * p.speed + p.phase) % 1.0;
                  final dyFactor = 1.15 - (t * 1.35);
                  final sway = math.sin(t * 2 * math.pi) * p.sway;

                  double opacity = p.opacity;
                  if (t < 0.12) {
                    opacity *= (t / 0.12);
                  } else if (t > 0.85) {
                    opacity *= ((1 - t) / 0.15);
                  }

                  return Positioned(
                    left: (p.dxBase * w) + sway,
                    top: dyFactor * h,
                    child: Opacity(
                      opacity: opacity.clamp(0.0, 1.0),
                      child: Icon(p.icon, size: p.size, color: p.color),
                    ),
                  );
                }).toList(),
              );
            },
          );
        },
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
//  MENU EVALUASI PAGE
// ═══════════════════════════════════════════════════════════════
class MenuEvaluasiPage extends StatefulWidget {
  const MenuEvaluasiPage({super.key});

  @override
  State<MenuEvaluasiPage> createState() => _MenuEvaluasiPageState();
}

class _MenuEvaluasiPageState extends State<MenuEvaluasiPage>
    with TickerProviderStateMixin {
  late AnimationController _headerAnimController;
  late AnimationController _bgParticleController;

  @override
  void initState() {
    super.initState();
    _headerAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    )..forward();

    _bgParticleController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();
  }

  @override
  void dispose() {
    _headerAnimController.dispose();
    _bgParticleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.pageBg,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            return Column(
              children: [
                _buildAnimatedHeader(width),
                Expanded(child: _buildBody(width)),
              ],
            );
          },
        ),
      ),
    );
  }

  // ─────────────────────────────────────────────────────────
  //  HEADER — gaya & animasi sama seperti MateriSiswaPage
  // ─────────────────────────────────────────────────────────
  Widget _buildAnimatedHeader(double width) {
    final hPad = _EvalBreakpoints.horizontalPaddingFor(width);
    final isWide = width >= _EvalBreakpoints.tablet;

    return AnimatedBuilder(
      animation: _headerAnimController,
      builder: (context, child) {
        return Container(
          width: double.infinity,
          clipBehavior: Clip.antiAlias,
          padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 28),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [_EvalPalette.primaryNavy, _EvalPalette.headerEnd],
            ),
            borderRadius: BorderRadius.only(
              bottomLeft: Radius.circular(28),
              bottomRight: Radius.circular(28),
            ),
          ),
          child: Stack(
            children: [
              // --- lapisan partikel ikon melayang, di belakang konten ---
              Positioned.fill(
                child: RepaintBoundary(
                  child: _FloatingHeaderParticles(
                    animation: _bgParticleController,
                  ),
                ),
              ),
              // --- konten header ---
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(
                    maxWidth: _EvalBreakpoints.maxContentWidth,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          _buildBackButton(),
                          const Spacer(),
                          _buildMenuBadge(),
                        ],
                      ),
                      const SizedBox(height: 24),
                      SlideTransition(
                        position:
                            Tween<Offset>(
                              begin: const Offset(-0.1, 0),
                              end: Offset.zero,
                            ).animate(
                              CurvedAnimation(
                                parent: _headerAnimController,
                                curve: Curves.easeOutCubic,
                              ),
                            ),
                        child: FadeTransition(
                          opacity: _headerAnimController,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Evaluasi',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: isWide ? 32 : 26,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: -0.4,
                                  height: 1.15,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                'Kerjakan latihan dan kuis berikut untuk mengasah '
                                'dan menguji pemahamanmu',
                                style: TextStyle(
                                  color: Colors.white.withValues(alpha: 0.55),
                                  fontSize: isWide ? 16 : 14,
                                  fontWeight: FontWeight.w400,
                                  letterSpacing: 0.1,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildBackButton() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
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
    );
  }

  Widget _buildMenuBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.menu_book_rounded,
            color: Colors.white.withValues(alpha: 0.6),
            size: 15,
          ),
          const SizedBox(width: 6),
          Text(
            '2 Menu',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.9),
              fontWeight: FontWeight.w600,
              fontSize: 13,
              letterSpacing: 0.1,
            ),
          ),
        ],
      ),
    );
  }

  // ─────────────────────────────────────────────────────────
  //  BODY — grid responsif, konsisten dengan grid materi
  // ─────────────────────────────────────────────────────────
  Widget _buildBody(double width) {
    final hPad = _EvalBreakpoints.horizontalPaddingFor(width);
    final columns = _EvalBreakpoints.columnsFor(width);

    final cards = <Widget>[
      _EvaluasiCard(
        title: 'Latihan',
        subtitle: 'Kerjakan soal latihan untuk mengasah pemahamanmu',
        imagePath: 'assets/images/latihan.jpg',
        fallbackIcon: Icons.menu_book_rounded,
        bgIcon: Icons.layers_rounded,
        color: AppColors.purple,
        bg: AppColors.purpleBg,
        gradientColors: const [Color(0xFF4C1D95), Color(0xFF7C3AED)],
        onTap: () =>
            _showKeteranganSheet(context, jenis: _JenisEvaluasi.latihan),
      ),
      _EvaluasiCard(
        title: 'Kuis',
        subtitle: 'Uji kemampuanmu lewat kuis interaktif',
        imagePath: 'assets/images/kuis.jpg',
        fallbackIcon: Icons.quiz_rounded,
        bgIcon: Icons.emoji_events_rounded,
        color: AppColors.amber,
        bg: AppColors.amberBg,
        gradientColors: const [Color(0xFF78350F), Color(0xFFF59E0B)],
        onTap: () => _showKeteranganSheet(context, jenis: _JenisEvaluasi.kuis),
      ),
    ];

    // Tinggi kartu dibuat tetap (bukan mengikuti sisa layar) supaya
    // kartu Latihan & Kuis lebih ringkas dan tidak menyisakan area
    // kosong yang besar di bawahnya.
    const cardHeight = 88.0;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(hPad, 20, hPad, 28),
      physics: const BouncingScrollPhysics(),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: _EvalBreakpoints.maxContentWidth,
          ),
          child: columns == 1
              ? Column(
                  children: [
                    for (int i = 0; i < cards.length; i++) ...[
                      if (i > 0) const SizedBox(height: 12),
                      SizedBox(height: cardHeight, child: cards[i]),
                    ],
                  ],
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (int i = 0; i < cards.length; i++) ...[
                      if (i > 0) const SizedBox(width: 14),
                      Expanded(
                        child: SizedBox(height: cardHeight, child: cards[i]),
                      ),
                    ],
                  ],
                ),
        ),
      ),
    );
  }

  void _showKeteranganSheet(
    BuildContext context, {
    required _JenisEvaluasi jenis,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _KeteranganSheet(jenis: jenis),
    );
  }
}

enum _JenisEvaluasi { latihan, kuis }

// ═══════════════════════════════════════════════════════════════
//  BOTTOM SHEET KETERANGAN — muncul sebelum siswa memulai
// ═══════════════════════════════════════════════════════════════
class _KeteranganSheet extends StatelessWidget {
  final _JenisEvaluasi jenis;
  const _KeteranganSheet({required this.jenis});

  bool get _isLatihan => jenis == _JenisEvaluasi.latihan;

  Color get _color => _isLatihan ? AppColors.purple : AppColors.amber;
  List<Color> get _gradient => _isLatihan
      ? const [Color(0xFF4C1D95), Color(0xFF7C3AED)]
      : const [Color(0xFF78350F), Color(0xFFF59E0B)];

  String get _imagePath =>
      _isLatihan ? 'assets/images/latihan.jpg' : 'assets/images/kuis.jpg';
  IconData get _fallbackIcon =>
      _isLatihan ? Icons.menu_book_rounded : Icons.quiz_rounded;
  String get _judul => _isLatihan ? 'Latihan' : 'Kuis';

  List<_PoinKeterangan> get _poin => _isLatihan
      ? const [
          _PoinKeterangan(
            icon: Icons.assignment_rounded,
            text: 'Pilih salah satu latihan dari daftar yang tersedia',
          ),
          _PoinKeterangan(
            icon: Icons.check_circle_outline_rounded,
            text: 'Jawab semua soal sebelum mengumpulkan jawaban',
          ),
          _PoinKeterangan(
            icon: Icons.swap_horiz_rounded,
            text: 'Kamu bisa berpindah antar soal secara bebas',
          ),
          _PoinKeterangan(
            icon: Icons.bar_chart_rounded,
            text: 'Hasil dan pembahasan langsung tampil setelah selesai',
          ),
          _PoinKeterangan(
            icon: Icons.repeat_rounded,
            text: 'Latihan bisa dikerjakan berulang kali untuk berlatih',
          ),
        ]
      : const [
          _PoinKeterangan(
            icon: Icons.timer_outlined,
            text: 'Kerjakan kuis dengan teliti, waktu bisa dibatasi',
          ),
          _PoinKeterangan(
            icon: Icons.check_circle_outline_rounded,
            text: 'Jawab semua soal sebelum mengumpulkan jawaban',
          ),
          _PoinKeterangan(
            icon: Icons.priority_high_rounded,
            text: 'Pastikan jawaban sudah benar sebelum submit',
          ),
          _PoinKeterangan(
            icon: Icons.bar_chart_rounded,
            text: 'Nilai kuis akan tercatat sebagai hasil evaluasi',
          ),
          _PoinKeterangan(
            icon: Icons.block_rounded,
            text: 'Kuis umumnya hanya dapat dikerjakan sekali',
          ),
        ];

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.62,
      minChildSize: 0.4,
      maxChildSize: 0.9,
      expand: false,
      builder: (context, scrollCtrl) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                  color: AppColors.surfaceBlue,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              Expanded(
                child: ListView(
                  controller: scrollCtrl,
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 56,
                          height: 56,
                          clipBehavior: Clip.antiAlias,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: _gradient,
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                            ),
                            borderRadius: BorderRadius.circular(16),
                            boxShadow: [
                              BoxShadow(
                                color: _color.withValues(alpha: 0.28),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: Image.asset(
                            _imagePath,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) => Icon(
                              _fallbackIcon,
                              color: Colors.white,
                              size: 28,
                            ),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Sebelum Mengerjakan $_judul',
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w800,
                                  color: AppColors.textDark,
                                ),
                              ),
                              const SizedBox(height: 2),
                              const Text(
                                'Baca ketentuan berikut ini',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: AppColors.textLight,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 22),
                    ..._poin.map(
                      (p) => Padding(
                        padding: const EdgeInsets.only(bottom: 14),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: _color.withValues(alpha: 0.10),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(p.icon, color: _color, size: 18),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(
                                  p.text,
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    color: AppColors.textMid,
                                    height: 1.4,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: AppColors.amberBg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: AppColors.amber.withValues(alpha: 0.25),
                        ),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.info_outline_rounded,
                            color: AppColors.amber,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              _isLatihan
                                  ? 'Pastikan koneksi internet stabil selama mengerjakan.'
                                  : 'Jangan tutup aplikasi selama kuis berlangsung.',
                              style: const TextStyle(
                                fontSize: 12,
                                color: AppColors.textMid,
                                height: 1.3,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          HapticFeedback.mediumImpact();
                          Navigator.pop(context);
                          Navigator.push(
                            context,
                            PageRouteBuilder(
                              pageBuilder: (_, _, _) => _isLatihan
                                  ? const LatihanPage()
                                  : const KuisPage(),
                              transitionsBuilder: (_, animation, _, child) =>
                                  FadeTransition(
                                    opacity: animation,
                                    child: child,
                                  ),
                              transitionDuration: const Duration(
                                milliseconds: 260,
                              ),
                            ),
                          );
                        },
                        icon: const Icon(Icons.play_arrow_rounded),
                        label: Text('Mulai $_judul'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _color,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: TextButton(
                        onPressed: () => Navigator.pop(context),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.textLight,
                        ),
                        child: const Text('Batal'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _PoinKeterangan {
  final IconData icon;
  final String text;
  const _PoinKeterangan({required this.icon, required this.text});
}

// ═══════════════════════════════════════════════════════════════
//  EVALUASI CARD
//  Diselaraskan dengan _ModulCard di MateriSiswaPage: hover/press
//  animation, radius 20, border & shadow accent saat hover, dan
//  footer "Buka" + panah bergeser saat hover.
// ═══════════════════════════════════════════════════════════════
class _EvaluasiCard extends StatefulWidget {
  final String title;
  final String subtitle;
  final String imagePath;
  final IconData fallbackIcon;
  final IconData bgIcon;
  final Color color;
  final Color bg;
  final List<Color> gradientColors;
  final VoidCallback onTap;

  const _EvaluasiCard({
    required this.title,
    required this.subtitle,
    required this.imagePath,
    required this.fallbackIcon,
    required this.bgIcon,
    required this.color,
    required this.bg,
    required this.gradientColors,
    required this.onTap,
  });

  @override
  State<_EvaluasiCard> createState() => _EvaluasiCardState();
}

class _EvaluasiCardState extends State<_EvaluasiCard> {
  bool _isPressed = false;
  bool _isHovered = false;

  void _onTapDown(TapDownDetails _) {
    setState(() => _isPressed = true);
    HapticFeedback.lightImpact();
  }

  void _onTapUp(TapUpDetails _) => setState(() => _isPressed = false);

  void _onTapCancel() => setState(() => _isPressed = false);

  Widget _buildImageFallback() {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: widget.gradientColors,
        ),
      ),
      child: Center(
        child: Icon(widget.fallbackIcon, color: Colors.white, size: 30),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final accent = widget.color;

    return GestureDetector(
      onTapDown: _onTapDown,
      onTapUp: _onTapUp,
      onTapCancel: _onTapCancel,
      onTap: widget.onTap,
      child: MouseRegion(
        onEnter: (_) => setState(() => _isHovered = true),
        onExit: (_) => setState(() => _isHovered = false),
        cursor: SystemMouseCursors.click,
        child: AnimatedScale(
          duration: const Duration(milliseconds: 140),
          curve: Curves.easeOut,
          scale: _isPressed ? 0.97 : (_isHovered ? 1.015 : 1.0),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            curve: Curves.easeOut,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: _isHovered
                    ? accent.withValues(alpha: 0.3)
                    : _EvalPalette.border,
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: (_isHovered ? accent : Colors.black).withValues(
                    alpha: _isHovered ? 0.12 : 0.03,
                  ),
                  blurRadius: _isHovered ? 18 : 8,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Banner gambar di kiri (analog banner atas di kartu materi)
                SizedBox(
                  width: 78,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(
                        widget.imagePath,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stack) =>
                            _buildImageFallback(),
                      ),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black.withValues(alpha: 0.0),
                              Colors.black.withValues(alpha: 0.20),
                            ],
                            stops: const [0.55, 1.0],
                          ),
                        ),
                      ),
                      Positioned(
                        right: -6,
                        bottom: -6,
                        child: Icon(
                          widget.bgIcon,
                          color: Colors.white.withValues(alpha: 0.18),
                          size: 34,
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          widget.title,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textDark,
                            letterSpacing: -0.2,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.subtitle,
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey.shade600,
                            height: 1.25,
                            fontWeight: FontWeight.w400,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: accent.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(7),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    widget.fallbackIcon,
                                    size: 10,
                                    color: accent,
                                  ),
                                  const SizedBox(width: 3),
                                  Text(
                                    widget.title,
                                    style: TextStyle(
                                      color: accent,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 0.2,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  'Buka',
                                  style: TextStyle(
                                    color: accent,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.1,
                                  ),
                                ),
                                const SizedBox(width: 2),
                                AnimatedSlide(
                                  duration: const Duration(milliseconds: 180),
                                  offset: _isHovered
                                      ? const Offset(0.15, 0)
                                      : Offset.zero,
                                  child: Icon(
                                    Icons.arrow_forward_rounded,
                                    color: accent,
                                    size: 14,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
