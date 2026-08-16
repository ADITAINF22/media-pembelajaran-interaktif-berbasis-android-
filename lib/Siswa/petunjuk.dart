import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

// ═══════════════════════════════════════════════════════════════
//  BREAKPOINTS RESPONSIF (sama pola dengan MateriBreakpoints)
// ═══════════════════════════════════════════════════════════════
class PetunjukBreakpoints {
  static const double tablet = 600;
  static const double smallDesktop = 900;
  static const double desktop = 1200;
  static const double maxContentWidth = 900;

  static double horizontalPaddingFor(double width) {
    if (width >= desktop) return 32;
    if (width >= tablet) return 24;
    return 20;
  }
}

// ═══════════════════════════════════════════════════════════════
//  FLOATING ICON PARTICLES (header)
//  Ikon-ikon kecil bertema petunjuk/panduan (info, lampu ide, buku,
//  kompas, dst) yang melayang perlahan dari bawah ke atas header lalu
//  mengulang. Dibangun dengan widget Icon biasa (bukan CustomPainter)
//  supaya ringan dan tetap tajam di semua kepadatan layar & di web.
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
      icon: Icons.help_outline_rounded,
      dxBase: 0.08,
      size: 32,
      speed: 0.8,
      phase: 0.00,
      sway: 14,
      opacity: 0.55,
      color: Color(0xFF42A5F5),
    ),
    _HeaderParticleSpec(
      icon: Icons.lightbulb_rounded,
      dxBase: 0.28,
      size: 26,
      speed: 1.05,
      phase: 0.35,
      sway: 12,
      opacity: 0.50,
      color: Color(0xFFF59E0B),
    ),
    _HeaderParticleSpec(
      icon: Icons.info_rounded,
      dxBase: 0.50,
      size: 29,
      speed: 0.65,
      phase: 0.60,
      sway: 16,
      opacity: 0.48,
      color: Color(0xFF14B8A6),
    ),
    _HeaderParticleSpec(
      icon: Icons.explore_rounded,
      dxBase: 0.70,
      size: 24,
      speed: 1.2,
      phase: 0.15,
      sway: 13,
      opacity: 0.52,
      color: Color(0xFFEC4899),
    ),
    _HeaderParticleSpec(
      icon: Icons.checklist_rounded,
      dxBase: 0.88,
      size: 27,
      speed: 0.9,
      phase: 0.80,
      sway: 14,
      opacity: 0.46,
      color: Color(0xFF7C3AED),
    ),
    _HeaderParticleSpec(
      icon: Icons.touch_app_rounded,
      dxBase: 0.40,
      size: 22,
      speed: 1.1,
      phase: 0.50,
      sway: 10,
      opacity: 0.50,
      color: Color(0xFF65A30D),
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
                  // t: posisi siklus 0..1, dipercepat/diperlambat oleh speed
                  final t = (animation.value * p.speed + p.phase) % 1.0;

                  // Bergerak dari bawah header (di luar area terlihat)
                  // naik ke atas header (juga di luar area terlihat),
                  // lalu mengulang dari bawah lagi (efek loop mulus).
                  final dyFactor = 1.15 - (t * 1.35);
                  final sway = math.sin(t * 2 * math.pi) * p.sway;

                  // Fade in saat muncul dari bawah, fade out saat
                  // menghilang ke atas, supaya transisi loop tidak
                  // terlihat "patah".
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
//  MAIN PAGE
// ═══════════════════════════════════════════════════════════════
class PetunjukPage extends StatefulWidget {
  const PetunjukPage({super.key});

  @override
  State<PetunjukPage> createState() => _PetunjukPageState();
}

class _PetunjukPageState extends State<PetunjukPage>
    with TickerProviderStateMixin {
  late final AnimationController _headerAnimController;
  late final AnimationController _bgParticleController;
  late final Animation<double> _fadeAnimation;

  final List<Map<String, dynamic>> _items = const [
    {
      'icon': Icons.home_rounded,
      'title': 'Halaman Utama',
      'desc': 'Berisi menu Materi, Video, Evaluasi dan Petunjuk.',
    },
    {
      'icon': Icons.menu_book_rounded,
      'title': 'Menu Materi',
      'desc': 'Pelajari materi dalam bentuk PDF.',
    },
    {
      'icon': Icons.play_circle_rounded,
      'title': 'Menu Video',
      'desc': 'Pelajari materi dalam bentuk Video Pembelajaran.',
    },
    {
      'icon': Icons.assignment_rounded,
      'title': 'Menu Evalasi',
      'desc': 'Kerjakan soal latihan + kuis dan lihat jawaban.',
    },
    {
      'icon': Icons.code_rounded,
      'title': 'Navbar Simulasi',
      'desc': 'Kerjakan simulasi untuk mengukur kemampuan dasar.',
    },
    {
      'icon': Icons.smart_toy_outlined,
      'title': 'Navbar Chatbot',
      'desc': 'Silahkan bertanya tentang materi pemrograman dasar.',
    },
    {
      'icon': Icons.person_outline_rounded,
      'title': 'Navbar Profile',
      'desc': 'Berisi profile pengembang Media Pembelajaran .',
    },
    {
      'icon': Icons.login_rounded,
      'title': 'Login',
      'desc': 'Login sebagai siswa atau guru untuk mengakses fitur.',
    },
    {
      'icon': Icons.arrow_back_ios_new,
      'title': 'Untuk Back',
      'desc': 'Kembali ke halaman sebelumnya',
    },
    {
      'icon': Icons.arrow_forward_ios_outlined,
      'title': 'Untuk Next',
      'desc': 'Berpindah ke halaman selanjutnya',
    },
  ];

  @override
  void initState() {
    super.initState();
    _headerAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _headerAnimController,
      curve: Curves.easeOut,
    );
    _headerAnimController.forward();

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
      body: Stack(
        children: [
          _buildBackground(),
          SafeArea(
            top: false,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                final hPad = PetunjukBreakpoints.horizontalPaddingFor(width);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeroHeader(context, width),
                    Expanded(
                      child: FadeTransition(
                        opacity: _fadeAnimation,
                        child: Center(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(
                              maxWidth: PetunjukBreakpoints.maxContentWidth,
                            ),
                            child: ListView(
                              padding: EdgeInsets.fromLTRB(hPad, 24, hPad, 36),
                              children: [
                                ..._items.asMap().entries.map(
                                  (e) => Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: _buildItemCard(e.value),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                _buildCtaButton(context),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  /// Background halaman dibuat putih polos.
  Widget _buildBackground() {
    return Container(color: Colors.white);
  }

  /// Header hero gabungan: tombol back + badge jumlah poin + judul besar +
  /// deskripsi, dengan sudut bawah membulat dan lapisan partikel ikon
  /// melayang — mengikuti gaya header pada halaman "Materi Pembelajaran".
  Widget _buildHeroHeader(BuildContext context, double width) {
    final hPad = PetunjukBreakpoints.horizontalPaddingFor(width);
    final isWide = width >= PetunjukBreakpoints.tablet;

    return AnimatedBuilder(
      animation: _headerAnimController,
      builder: (context, child) {
        return Container(
          width: double.infinity,
          clipBehavior: Clip.antiAlias,
          padding: EdgeInsets.fromLTRB(
            hPad,
            MediaQuery.of(context).padding.top + 16,
            hPad,
            28,
          ),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF0F1E36), Color(0xFF15356B)],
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
                    maxWidth: PetunjukBreakpoints.maxContentWidth,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          _buildBackButton(context),
                          const Spacer(),
                          _buildPoinBadge(),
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
                                "Petunjuk Aplikasi",
                                style: GoogleFonts.poppins(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  fontSize: isWide ? 32 : 26,
                                  letterSpacing: -0.5,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                "Panduan & petunjuk penggunaan aplikasi media pembelajaran",
                                style: GoogleFonts.poppins(
                                  color: Colors.white.withValues(alpha: 0.55),
                                  fontSize: isWide ? 16 : 13,
                                  height: 1.5,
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

  Widget _buildBackButton(BuildContext context) {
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
        onPressed: () {
          HapticFeedback.lightImpact();
          Navigator.maybePop(context);
        },
        padding: const EdgeInsets.all(10),
      ),
    );
  }

  Widget _buildPoinBadge() {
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
            Icons.checklist_rounded,
            color: Colors.white.withValues(alpha: 0.6),
            size: 15,
          ),
          const SizedBox(width: 6),
          Text(
            '${_items.length} Poin',
            style: GoogleFonts.poppins(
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

  Widget _buildItemCard(Map<String, dynamic> item) {
    const themeColors = [Color(0xFF1565C0), Color(0xFF42A5F5)];
    const pastelColors = [Color(0xFFE3F0FF), Color(0xFFBBD6FB)];
    const accentColor = Color(0xFF1565C0);

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(20),
      child: Ink(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: pastelColors,
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: accentColor.withValues(alpha: 0.15),
            width: 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: accentColor.withValues(alpha: 0.16),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.05),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(colors: themeColors),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: accentColor.withValues(alpha: 0.35),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Icon(
                  item['icon'] as IconData,
                  color: Colors.white,
                  size: 20,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item['title'] as String,
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                        color: const Color(0xFF0D1B2A),
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      item['desc'] as String,
                      style: GoogleFonts.poppins(
                        fontSize: 11,
                        color: Colors.blueGrey.shade500,
                        height: 1.4,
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

  Widget _buildCtaButton(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1565C0), Color(0xFF42A5F5)],
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1565C0).withValues(alpha: 0.35),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () {
            HapticFeedback.mediumImpact();
            Navigator.pop(context);
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  "Mengerti, Kembali",
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(width: 6),
                const Icon(
                  Icons.check_circle_rounded,
                  color: Colors.white,
                  size: 16,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
