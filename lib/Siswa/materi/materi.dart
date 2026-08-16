import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import 'package:path_provider/path_provider.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart'
    if (dart.library.html) 'stub_pdf.dart';
import 'stub_web_pdf.dart' if (dart.library.html) 'web_pdf_view.dart';

// ═══════════════════════════════════════════════════════════════
//  PALETTE WARNA
// ═══════════════════════════════════════════════════════════════
class MateriColors {
  static const primaryDark = Color(0xFF0A0E27);
  static const primaryNavy = Color(0xFF0F1E36);
  static const secondaryBlue = Color(0xFF2563EB);
  static const accentPurple = Color(0xFF7C3AED);
  static const accentPink = Color(0xFFEC4899);
  static const accentOrange = Color(0xFFF59E0B);
  static const accentTeal = Color(0xFF14B8A6);

  static const List<Color> cardAccents = [
    Color(0xFF2563EB), // blue
    Color(0xFF7C3AED), // purple
    Color(0xFF059669), // emerald
    Color(0xFFF59E0B), // amber
    Color(0xFFEC4899), // pink
    Color(0xFF0891B2), // cyan
    Color(0xFFDC2626), // red
    Color(0xFF65A30D), // lime
  ];

  static const List<String> cardImages = [
    'assets/materi/tipe_data.png',
    'assets/materi/operasi.png',
    'assets/materi/perulangan.png',
    'assets/materi/program.png',
    'assets/images/materi/default.png',
    'assets/images/materi/default.png',
    'assets/images/materi/default.png',
    'assets/images/materi/default.png',
    // 'assets/materi/perulangan.jpeg',
    // 'assets/materi/program.jpeg',
  ];

  static Color accentForIndex(int index) =>
      cardAccents[index % cardAccents.length];

  static String imageForIndex(int index) =>
      cardImages[index % cardImages.length];
}

//  BREAKPOINTS RESPONSIF
class MateriBreakpoints {
  static const double tablet = 600;
  static const double smallDesktop = 900;
  static const double desktop = 1200;
  static const double maxContentWidth = 1400;

  static int columnsFor(double width) {
    if (width >= desktop) return 5;
    if (width >= smallDesktop) return 4;
    if (width >= tablet) return 3;
    return 2;
  }

  static double aspectRatioFor(int columns) {
    switch (columns) {
      case 5:
        return 0.80;
      case 4:
        return 0.72;
      case 3:
        return 0.66;
      default:
        return 0.60;
    }
  }

  static double horizontalPaddingFor(double width) {
    if (width >= desktop) return 32;
    if (width >= tablet) return 24;
    return 20;
  }

  // Tinggi banner gambar kartu materi, disesuaikan dengan jumlah kolom
  // supaya proporsi gambar tetap enak dilihat di semua ukuran layar
  // (kartu lebih besar di layar sempit -> banner boleh lebih tinggi).
  static double cardImageHeightFor(int columns) {
    switch (columns) {
      case 5:
        return 74;
      case 4:
        return 84;
      case 3:
        return 96;
      default:
        return 110;
    }
  }
}

// ═══════════════════════════════════════════════════════════════
//  FLOATING ICON PARTICLES (header)
//  Ikon-ikon kecil bertema materi (buku, kode, data, loop, dst)
//  yang melayang perlahan dari bawah ke atas header lalu mengulang.
//  Dibangun dengan widget Icon biasa (bukan CustomPainter) supaya
//  ringan dan tetap tajam di semua kepadatan layar & di web.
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
      icon: Icons.menu_book_rounded,
      dxBase: 0.08,
      size: 32,
      speed: 0.8,
      phase: 0.00,
      sway: 14,
      opacity: 0.55,
      color: MateriColors.secondaryBlue,
    ),
    _HeaderParticleSpec(
      icon: Icons.code_rounded,
      dxBase: 0.28,
      size: 26,
      speed: 1.05,
      phase: 0.35,
      sway: 12,
      opacity: 0.50,
      color: MateriColors.accentPink,
    ),
    _HeaderParticleSpec(
      icon: Icons.data_object_rounded,
      dxBase: 0.50,
      size: 29,
      speed: 0.65,
      phase: 0.60,
      sway: 16,
      opacity: 0.48,
      color: MateriColors.accentOrange,
    ),
    _HeaderParticleSpec(
      icon: Icons.loop_rounded,
      dxBase: 0.70,
      size: 24,
      speed: 1.2,
      phase: 0.15,
      sway: 13,
      opacity: 0.52,
      color: MateriColors.accentTeal,
    ),
    _HeaderParticleSpec(
      icon: Icons.calculate_rounded,
      dxBase: 0.88,
      size: 27,
      speed: 0.9,
      phase: 0.80,
      sway: 14,
      opacity: 0.46,
      color: MateriColors.accentPurple,
    ),
    _HeaderParticleSpec(
      icon: Icons.terminal_rounded,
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
class MateriSiswaPage extends StatefulWidget {
  const MateriSiswaPage({super.key});

  @override
  State<MateriSiswaPage> createState() => _MateriSiswaPageState();
}

class _MateriSiswaPageState extends State<MateriSiswaPage>
    with TickerProviderStateMixin {
  late AnimationController _headerAnimController;
  late AnimationController _bgParticleController;
  String _searchQuery = '';
  bool _sortDescending = false;
  final TextEditingController _searchController = TextEditingController();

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
    _searchController.dispose();
    super.dispose();
  }

  void _bukaMateri(
    BuildContext context,
    String url,
    String judul,
    String heroTag,
    Color accent,
    String imageAsset,
  ) {
    if (kIsWeb) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => WebPdfViewPage(url: url, judul: judul),
        ),
      );
    } else {
      Navigator.push(
        context,
        PageRouteBuilder(
          transitionDuration: const Duration(milliseconds: 380),
          pageBuilder: (context, animation, secondaryAnimation) =>
              FadeTransition(
                opacity: animation,
                child: PdfViewerPage(
                  url: url,
                  judul: judul,
                  heroTag: heroTag,
                  accent: accent,
                  imageAsset: imageAsset,
                ),
              ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FA),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            return Column(
              children: [
                _buildAnimatedHeader(width),
                _buildSearchAndSortBar(width),
                Expanded(
                  child: FutureBuilder<QuerySnapshot>(
                    future: FirebaseFirestore.instance
                        .collection("materi")
                        .orderBy("urutan", descending: _sortDescending)
                        .get(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return _buildShimmerGrid(width);
                      }
                      if (snapshot.hasError) {
                        return _buildErrorState();
                      }
                      if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                        return _buildEmptyState();
                      }

                      final docs = snapshot.data!.docs;
                      final filteredDocs = _searchQuery.isEmpty
                          ? docs
                          : docs.where((doc) {
                              final data = doc.data() as Map<String, dynamic>;
                              final judul =
                                  data["judul_materi"] as String? ?? '';
                              final deskripsi =
                                  data["deskripsi"] as String? ?? '';
                              final q = _searchQuery.toLowerCase();
                              return judul.toLowerCase().contains(q) ||
                                  deskripsi.toLowerCase().contains(q);
                            }).toList();

                      if (filteredDocs.isEmpty) {
                        return _buildEmptySearchState();
                      }

                      return _buildMateriGrid(filteredDocs, width);
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════
  //  WIDGET BUILDERS
  // ═══════════════════════════════════════════════════════════════

  Widget _buildAnimatedHeader(double width) {
    final hPad = MateriBreakpoints.horizontalPaddingFor(width);
    final isWide = width >= MateriBreakpoints.tablet;

    return AnimatedBuilder(
      animation: _headerAnimController,
      builder: (context, child) {
        return Container(
          width: double.infinity,
          clipBehavior: Clip.antiAlias,
          padding: EdgeInsets.fromLTRB(hPad, 24, hPad, 28),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [MateriColors.primaryNavy, Color(0xFF15356B)],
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
                    maxWidth: MateriBreakpoints.maxContentWidth,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          _buildBackButton(),
                          const Spacer(),
                          _buildTotalModulBadge(),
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
                                'Materi Pembelajaran',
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
                                'Pelajarilah setiap Materi dengan baik dan teliti supaya kamu dapat memahami materi',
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

  Widget _buildTotalModulBadge() {
    return FutureBuilder<QuerySnapshot>(
      future: FirebaseFirestore.instance.collection("materi").get(),
      builder: (context, snapshot) {
        final count = snapshot.hasData ? snapshot.data!.docs.length : 0;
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
                '$count Materi',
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
      },
    );
  }

  Widget _buildSearchAndSortBar(double width) {
    final hPad = MateriBreakpoints.horizontalPaddingFor(width);
    return Padding(
      padding: EdgeInsets.fromLTRB(hPad, 20, hPad, 8),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: MateriBreakpoints.maxContentWidth,
          ),
          child: Row(
            children: [
              Expanded(
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFEEF0F4)),
                  ),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (value) => setState(() => _searchQuery = value),
                    style: const TextStyle(
                      color: Color(0xFF1E293B),
                      fontSize: 14,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Cari materi...',
                      hintStyle: TextStyle(
                        color: Colors.grey.shade400,
                        fontSize: 13,
                      ),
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
              _buildSortToggle(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSortToggle() {
    return Tooltip(
      message: _sortDescending
          ? 'Urutan: Terbaru ke Awal'
          : 'Urutan: Awal ke Terbaru',
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () => setState(() => _sortDescending = !_sortDescending),
        child: Container(
          height: 48,
          width: 48,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFEEF0F4)),
          ),
          child: AnimatedRotation(
            duration: const Duration(milliseconds: 250),
            turns: _sortDescending ? 0.5 : 0,
            child: Icon(
              Icons.swap_vert_rounded,
              color: MateriColors.secondaryBlue,
              size: 22,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.error_outline_rounded,
            color: Colors.red.shade300,
            size: 48,
          ),
          const SizedBox(height: 12),
          Text(
            'Gagal memuat materi',
            style: TextStyle(color: Colors.grey.shade500, fontSize: 15),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: () => setState(() {}),
            child: const Text(
              'Coba Lagi',
              style: TextStyle(color: Color(0xFF3B82F6)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.menu_book_rounded, color: Colors.grey.shade300, size: 64),
          const SizedBox(height: 12),
          Text(
            'Belum ada materi tersedia',
            style: TextStyle(color: Colors.grey.shade500, fontSize: 15),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptySearchState() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.search_off_rounded, color: Colors.grey.shade300, size: 56),
          const SizedBox(height: 12),
          Text(
            'Materi tidak ditemukan',
            style: TextStyle(color: Colors.grey.shade500, fontSize: 15),
          ),
          const SizedBox(height: 4),
          Text(
            'Coba dengan kata kunci lain',
            style: TextStyle(color: Colors.grey.shade400),
          ),
        ],
      ),
    );
  }

  Widget _buildShimmerGrid(double width) {
    final columns = MateriBreakpoints.columnsFor(width);
    final aspect = MateriBreakpoints.aspectRatioFor(columns);
    final hPad = MateriBreakpoints.horizontalPaddingFor(width);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: MateriBreakpoints.maxContentWidth,
        ),
        child: GridView.builder(
          padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 28),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 14,
            mainAxisSpacing: 14,
            childAspectRatio: aspect,
          ),
          itemCount: columns * 3,
          itemBuilder: (context, index) => _ShimmerCard(
            imageHeight: MateriBreakpoints.cardImageHeightFor(columns),
          ),
        ),
      ),
    );
  }

  Widget _buildMateriGrid(List<QueryDocumentSnapshot> docs, double width) {
    final columns = MateriBreakpoints.columnsFor(width);
    final aspect = MateriBreakpoints.aspectRatioFor(columns);
    final hPad = MateriBreakpoints.horizontalPaddingFor(width);
    final imageHeight = MateriBreakpoints.cardImageHeightFor(columns);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: MateriBreakpoints.maxContentWidth,
        ),
        child: GridView.builder(
          padding: EdgeInsets.fromLTRB(hPad, 12, hPad, 28),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 14,
            mainAxisSpacing: 14,
            childAspectRatio: aspect,
          ),
          physics: const BouncingScrollPhysics(),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final doc = docs[index];
            final data = doc.data() as Map<String, dynamic>;
            final url = data["file_materi"] as String? ?? "";
            final judul = data["judul_materi"] as String? ?? "";
            final deskripsi = data["deskripsi"] as String? ?? "";
            final urutan = data["urutan"] as int? ?? (index + 1);
            final accent = MateriColors.accentForIndex(index);
            final imageAsset = MateriColors.imageForIndex(index);
            final heroTag = 'materi-icon-${doc.id}';

            return _ModulCard(
              judul: judul,
              deskripsi: deskripsi,
              urutan: urutan,
              accent: accent,
              imageAsset: imageAsset,
              imageHeight: imageHeight,
              heroTag: heroTag,
              onTap: () =>
                  _bukaMateri(context, url, judul, heroTag, accent, imageAsset),
            );
          },
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
//  SHIMMER CARD (skeleton loading)
// ═══════════════════════════════════════════════════════════════
class _ShimmerCard extends StatefulWidget {
  final double imageHeight;

  const _ShimmerCard({this.imageHeight = 84});

  @override
  State<_ShimmerCard> createState() => _ShimmerCardState();
}

class _ShimmerCardState extends State<_ShimmerCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _bar({double? width, double height = 12}) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(6),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = _controller.value;
        return ShaderMask(
          shaderCallback: (bounds) {
            return LinearGradient(
              begin: Alignment(-1 + 3 * t, 0),
              end: Alignment(0 + 3 * t, 0),
              colors: [
                Colors.grey.shade200,
                Colors.grey.shade100,
                Colors.grey.shade200,
              ],
              stops: const [0.35, 0.5, 0.65],
            ).createShader(bounds);
          },
          child: child,
        );
      },
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFEEF0F4)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: double.infinity,
              height: widget.imageHeight,
              color: Colors.white,
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  _bar(width: double.infinity, height: 14),
                  const SizedBox(height: 6),
                  _bar(width: 100, height: 14),
                  const SizedBox(height: 10),
                  _bar(width: double.infinity, height: 10),
                  const SizedBox(height: 4),
                  _bar(width: 80, height: 10),
                  const SizedBox(height: 14),
                  _bar(width: 70, height: 20),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
//  MODUL CARD (GRID VERSION)
//
class _ModulCard extends StatefulWidget {
  final String judul;
  final String deskripsi;
  final int urutan;
  final Color accent;
  final String imageAsset;
  final double imageHeight;
  final String heroTag;
  final VoidCallback onTap;

  const _ModulCard({
    required this.judul,
    required this.deskripsi,
    required this.urutan,
    required this.accent,
    required this.imageAsset,
    required this.heroTag,
    required this.onTap,
    this.imageHeight = 84,
  });

  @override
  State<_ModulCard> createState() => _ModulCardState();
}

class _ModulCardState extends State<_ModulCard> {
  bool _isPressed = false;
  bool _isHovered = false;

  Widget _buildImageFallback(Color accent) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            accent.withValues(alpha: 0.18),
            accent.withValues(alpha: 0.06),
          ],
        ),
      ),
      child: Center(
        child: Icon(Icons.menu_book_rounded, color: accent, size: 30),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final accent = widget.accent;

    return GestureDetector(
      onTapDown: (_) => setState(() => _isPressed = true),
      onTapUp: (_) => setState(() => _isPressed = false),
      onTapCancel: () => setState(() => _isPressed = false),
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
                    : const Color(0xFFEEF0F4),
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Banner gambar materi. Tinggi mengikuti jumlah kolom grid
                // (imageHeight) supaya proporsinya tetap enak dilihat di
                // semua ukuran layar, dan diberi overlay gradient tipis
                // di bagian bawah agar badge nomor urut selalu terbaca
                // meski gambarnya terang.
                Stack(
                  children: [
                    Hero(
                      tag: widget.heroTag,
                      child: Material(
                        color: Colors.transparent,
                        child: SizedBox(
                          height: widget.imageHeight,
                          width: double.infinity,
                          child: Image.asset(
                            widget.imageAsset,
                            fit: BoxFit.cover,
                            alignment: Alignment.center,
                            errorBuilder: (context, error, stack) =>
                                _buildImageFallback(accent),
                          ),
                        ),
                      ),
                    ),
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.black.withValues(alpha: 0.0),
                              Colors.black.withValues(alpha: 0.22),
                            ],
                            stops: const [0.55, 1.0],
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.45),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '#${widget.urutan}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.2,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Expanded(
                          child: ShaderMask(
                            blendMode: BlendMode.dstIn,
                            shaderCallback: (rect) => const LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [
                                Colors.black,
                                Colors.black,
                                Colors.transparent,
                              ],
                              stops: [0.0, 0.86, 1.0],
                            ).createShader(rect),
                            child: SingleChildScrollView(
                              physics: const BouncingScrollPhysics(),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    widget.judul,
                                    style: const TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w800,
                                      color: Color(0xFF1E293B),
                                      height: 1.25,
                                      letterSpacing: -0.2,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    widget.deskripsi,
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade600,
                                      height: 1.45,
                                      fontWeight: FontWeight.w400,
                                      letterSpacing: 0.05,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.08),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.picture_as_pdf_rounded,
                                size: 11,
                                color: accent,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                'PDF',
                                style: TextStyle(
                                  color: accent,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.2,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Baca Materi',
                              style: TextStyle(
                                color: accent,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.1,
                              ),
                            ),
                            AnimatedSlide(
                              duration: const Duration(milliseconds: 180),
                              offset: _isHovered
                                  ? const Offset(0.15, 0)
                                  : Offset.zero,
                              child: Icon(
                                Icons.arrow_forward_rounded,
                                color: accent,
                                size: 16,
                              ),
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

// ═══════════════════════════════════════════════════════════════
//  PDF VIEWER PAGE (HANYA UNTUK MOBILE)
//  Caching: file PDF hanya didownload sekali, disimpan permanen di
//  Application Documents Directory. Materi yang sudah pernah dibuka
//  akan langsung tampil tanpa download ulang.
// ═══════════════════════════════════════════════════════════════
class PdfViewerPage extends StatefulWidget {
  final String url;
  final String judul;
  final String? heroTag;
  final Color accent;
  final String imageAsset;

  const PdfViewerPage({
    super.key,
    required this.url,
    required this.judul,
    this.heroTag,
    this.accent = MateriColors.secondaryBlue,
    this.imageAsset = 'assets/images/materi/default.png',
  });

  @override
  State<PdfViewerPage> createState() => _PdfViewerPageState();
}

class _PdfViewerPageState extends State<PdfViewerPage> {
  String? localPath;
  bool isLoading = true;
  bool isFromCache = false;
  String? errorMessage;
  double downloadProgress = 0;
  final CancelToken _cancelToken = CancelToken();

  @override
  void initState() {
    super.initState();
    _loadPdf();
  }

  @override
  void dispose() {
    _cancelToken.cancel("Page closed");
    super.dispose();
  }

  String getDirectDownloadUrl(String url) {
    final regExp = RegExp(r'/file/d/([a-zA-Z0-9_-]+)');
    final match = regExp.firstMatch(url);
    if (match != null) {
      final fileId = match.group(1);
      return "https://drive.google.com/uc?export=download&id=$fileId";
    }
    return url;
  }

  String _generateFileName(String url) {
    final bytes = utf8.encode(url);
    final hash = sha256.convert(bytes);
    return "materi_$hash.pdf";
  }

  Future<void> _loadPdf() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final fileName = _generateFileName(widget.url);
      final filePath = "${dir.path}/$fileName";
      final valid = await _fileExistsAndValid(filePath);

      if (valid) {
        if (mounted) {
          setState(() {
            localPath = filePath;
            isLoading = false;
            isFromCache = true;
          });
        }
        return;
      }

      await _downloadPdf(filePath);
    } catch (e) {
      if (mounted) {
        setState(() {
          errorMessage = "Gagal memuat dokumen pembelajaran.";
          isLoading = false;
        });
      }
    }
  }

  Future<bool> _fileExistsAndValid(String filePath) async {
    try {
      final file = File(filePath);
      if (!await file.exists()) return false;
      final size = await file.length();
      return size > 0;
    } catch (_) {
      return false;
    }
  }

  Future<void> _downloadPdf(String filePath) async {
    try {
      final downloadUrl = getDirectDownloadUrl(widget.url);

      await Dio().download(
        downloadUrl,
        filePath,
        cancelToken: _cancelToken,
        onReceiveProgress: (received, total) {
          if (total != -1 && mounted) {
            setState(() => downloadProgress = received / total);
          }
        },
      );

      if (mounted) {
        setState(() {
          localPath = filePath;
          isLoading = false;
          isFromCache = false;
        });
      }
    } catch (e) {
      final partialFile = File(filePath);
      if (await partialFile.exists()) {
        await partialFile.delete();
      }
      if (e is DioException && CancelToken.isCancel(e)) return;
      if (mounted) {
        setState(() {
          errorMessage = "Gagal memuat dokumen pembelajaran.";
          isLoading = false;
        });
      }
    }
  }

  void _retry() {
    setState(() {
      isLoading = true;
      errorMessage = null;
      downloadProgress = 0;
    });
    _loadPdf();
  }

  Future<void> _forceRedownload() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final fileName = _generateFileName(widget.url);
      final filePath = "${dir.path}/$fileName";
      final file = File(filePath);
      if (await file.exists()) {
        await file.delete();
      }
      setState(() {
        isLoading = true;
        errorMessage = null;
        downloadProgress = 0;
        isFromCache = false;
      });
      await _downloadPdf(filePath);
    } catch (_) {
      if (mounted) {
        setState(() {
          errorMessage = "Gagal memperbarui dokumen.";
          isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F1E36),
      appBar: AppBar(
        title: Row(
          children: [
            if (widget.heroTag != null)
              Hero(
                tag: widget.heroTag!,
                child: Material(
                  color: Colors.transparent,
                  child: Container(
                    width: 30,
                    height: 30,
                    margin: const EdgeInsets.only(right: 10),
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: widget.accent.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(9),
                    ),
                    child: Image.asset(
                      widget.imageAsset,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stack) => Icon(
                        Icons.menu_book_rounded,
                        color: widget.accent,
                        size: 16,
                      ),
                    ),
                  ),
                ),
              ),
            Expanded(
              child: Text(
                widget.judul,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: Colors.white,
                  letterSpacing: -0.1,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        centerTitle: false,
        backgroundColor: const Color(0xFF0A0E27),
        foregroundColor: Colors.white,
        elevation: 0,
        leading: Container(
          margin: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: IconButton(
            icon: const Icon(
              Icons.arrow_back_ios_new_rounded,
              color: Colors.white,
              size: 18,
            ),
            onPressed: () => Navigator.maybePop(context),
            padding: const EdgeInsets.all(8),
          ),
        ),
        actions: [
          if (!isLoading)
            Container(
              margin: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: IconButton(
                icon: const Icon(
                  Icons.refresh_rounded,
                  color: Colors.white,
                  size: 18,
                ),
                tooltip: 'Perbarui materi',
                onPressed: _forceRedownload,
                padding: const EdgeInsets.all(8),
              ),
            ),
        ],
      ),
      body: Builder(
        builder: (context) {
          if (isLoading) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 80,
                        height: 80,
                        child: CircularProgressIndicator(
                          value: downloadProgress > 0 ? downloadProgress : null,
                          color: const Color(0xFF3B82F6),
                          strokeWidth: 4,
                        ),
                      ),
                      if (downloadProgress > 0)
                        Text(
                          '${(downloadProgress * 100).toInt()}%',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Mengunduh Materi...',
                    style: TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Mohon tunggu sebentar',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.3),
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            );
          }

          if (errorMessage != null) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.error_outline_rounded,
                    color: Colors.red.shade300,
                    size: 48,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    errorMessage!,
                    style: const TextStyle(color: Colors.white70, fontSize: 15),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: _retry,
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Coba Lagi'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF3B82F6),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 12,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }

          return Stack(
            children: [
              PDFView(
                filePath: localPath!,
                enableSwipe: true,
                autoSpacing: true,
                pageFling: true,
                onError: (error) {
                  setState(() {
                    errorMessage = "Gagal menampilkan PDF: $error";
                  });
                },
              ),
              if (isFromCache)
                Positioned(
                  top: 12,
                  right: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.offline_pin_rounded,
                          color: Colors.greenAccent,
                          size: 14,
                        ),
                        SizedBox(width: 4),
                        Text(
                          'Tersimpan offline',
                          style: TextStyle(color: Colors.white, fontSize: 11),
                        ),
                      ],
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
