import 'dart:math' as math;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

// <-- import halaman player baru
import 'package:media_pembelajaran/Siswa/video/video_player.dart';

// ═══════════════════════════════════════════════════════════════
//  MODEL & REPOSITORY
// ═══════════════════════════════════════════════════════════════
class VideoModel {
  final String id;
  final String judulVideo;
  final String deskripsi;
  final String videoUrl;
  final String durasi;
  final int urutan;
  final Timestamp? createdAt;

  const VideoModel({
    required this.id,
    required this.judulVideo,
    required this.deskripsi,
    required this.videoUrl,
    required this.durasi,
    required this.urutan,
    this.createdAt,
  });

  String get resolvedThumbnail {
    final id = extractYoutubeId(videoUrl);
    return id != null ? 'https://img.youtube.com/vi/$id/hqdefault.jpg' : '';
  }

  factory VideoModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? <String, dynamic>{};
    return VideoModel(
      id: doc.id,
      judulVideo: (d['judul_video']?.toString() ?? '').trim(),
      deskripsi: (d['deskripsi']?.toString() ?? '').trim(),
      videoUrl: (d['video_url']?.toString() ?? '').trim(),
      durasi: (d['durasi']?.toString() ?? '').trim(),
      urutan: (d['urutan'] as num?)?.toInt() ?? 0,
      createdAt: d['createdat'] as Timestamp?,
    );
  }
}

String? extractYoutubeId(String url) {
  final patterns = [
    RegExp(r'youtube\.com/watch\?v=([a-zA-Z0-9_-]{11})'),
    RegExp(r'youtu\.be/([a-zA-Z0-9_-]{11})'),
    RegExp(r'youtube\.com/embed/([a-zA-Z0-9_-]{11})'),
    RegExp(r'youtube\.com/shorts/([a-zA-Z0-9_-]{11})'),
  ];
  for (final pattern in patterns) {
    final match = pattern.firstMatch(url);
    if (match != null) return match.group(1);
  }
  return null;
}

class VideoRepository {
  VideoRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _col =>
      _firestore.collection('video');

  Stream<List<VideoModel>> watchVideo() {
    return _col
        .orderBy('urutan')
        .snapshots()
        .map((snap) => snap.docs.map(VideoModel.fromDoc).toList());
  }
}

// ═══════════════════════════════════════════════════════════════
//  PALETTE WARNA (sama dengan MateriColors)
// ═══════════════════════════════════════════════════════════════
class VideoColors {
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
  ];

  static Color accentForIndex(int index) =>
      cardAccents[index % cardAccents.length];

  static String imageForIndex(int index) =>
      cardImages[index % cardImages.length];
}

// ═══════════════════════════════════════════════════════════════
//  BREAKPOINTS RESPONSIF (sama dengan MateriBreakpoints)
// ═══════════════════════════════════════════════════════════════
class VideoBreakpoints {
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

  // Tinggi banner thumbnail video, disesuaikan dengan jumlah kolom
  // supaya proporsinya tetap enak dilihat di semua ukuran layar.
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
//  Ikon-ikon kecil bertema video (play, film, tv, dst) yang melayang
//  perlahan dari bawah ke atas header lalu mengulang. Dibangun
//  dengan widget Icon biasa (bukan CustomPainter) supaya ringan dan
//  tetap tajam di semua kepadatan layar & di web.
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
      icon: Icons.play_circle_fill_rounded,
      dxBase: 0.08,
      size: 32,
      speed: 0.8,
      phase: 0.00,
      sway: 14,
      opacity: 0.55,
      color: VideoColors.secondaryBlue,
    ),
    _HeaderParticleSpec(
      icon: Icons.movie_rounded,
      dxBase: 0.28,
      size: 26,
      speed: 1.05,
      phase: 0.35,
      sway: 12,
      opacity: 0.50,
      color: VideoColors.accentPink,
    ),
    _HeaderParticleSpec(
      icon: Icons.smart_display_rounded,
      dxBase: 0.50,
      size: 29,
      speed: 0.65,
      phase: 0.60,
      sway: 16,
      opacity: 0.48,
      color: VideoColors.accentOrange,
    ),
    _HeaderParticleSpec(
      icon: Icons.subtitles_rounded,
      dxBase: 0.70,
      size: 24,
      speed: 1.2,
      phase: 0.15,
      sway: 13,
      opacity: 0.52,
      color: VideoColors.accentTeal,
    ),
    _HeaderParticleSpec(
      icon: Icons.video_library_rounded,
      dxBase: 0.88,
      size: 27,
      speed: 0.9,
      phase: 0.80,
      sway: 14,
      opacity: 0.46,
      color: VideoColors.accentPurple,
    ),
    _HeaderParticleSpec(
      icon: Icons.live_tv_rounded,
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
class VideoPage extends StatefulWidget {
  const VideoPage({super.key});

  @override
  State<VideoPage> createState() => _VideoPageState();
}

class _VideoPageState extends State<VideoPage> with TickerProviderStateMixin {
  late AnimationController _headerAnimController;
  late AnimationController _bgParticleController;
  String _searchQuery = '';
  bool _sortDescending = false;
  final TextEditingController _searchController = TextEditingController();
  final VideoRepository _repo = VideoRepository();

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

  void _putarVideo(BuildContext context, String url, String judul) {
    final videoId = extractYoutubeId(url);

    if (videoId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Link video tidak valid: $judul'),
          behavior: SnackBarBehavior.floating,
          backgroundColor: Colors.red.shade400,
        ),
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => VideoPlayerScreen(videoId: videoId, judulVideo: judul),
      ),
    );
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
                  child: StreamBuilder<List<VideoModel>>(
                    stream: _repo.watchVideo(),
                    builder: (context, snapshot) {
                      if (snapshot.connectionState == ConnectionState.waiting) {
                        return _buildShimmerGrid(width);
                      }
                      if (snapshot.hasError) {
                        return _buildErrorState();
                      }
                      if (!snapshot.hasData || snapshot.data!.isEmpty) {
                        return _buildEmptyState();
                      }

                      final videos = snapshot.data!;
                      var filteredVideos = _searchQuery.isEmpty
                          ? videos
                          : videos.where((v) {
                              final judul = v.judulVideo.toLowerCase();
                              final deskripsi = v.deskripsi.toLowerCase();
                              final q = _searchQuery.toLowerCase();
                              return judul.contains(q) || deskripsi.contains(q);
                            }).toList();

                      if (_sortDescending) {
                        filteredVideos = filteredVideos.reversed.toList();
                      }

                      if (filteredVideos.isEmpty) {
                        return _buildEmptySearchState();
                      }

                      return _buildVideoGrid(filteredVideos, width);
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
    final hPad = VideoBreakpoints.horizontalPaddingFor(width);
    final isWide = width >= VideoBreakpoints.tablet;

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
              colors: [VideoColors.primaryNavy, Color(0xFF15356B)],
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
                    maxWidth: VideoBreakpoints.maxContentWidth,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          _buildBackButton(),
                          const Spacer(),
                          _buildTotalVideoBadge(),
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
                                'Video Pembelajaran',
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
                                'Tonton video tutorial untuk memahami materi',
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

  Widget _buildTotalVideoBadge() {
    return StreamBuilder<List<VideoModel>>(
      stream: _repo.watchVideo(),
      builder: (context, snapshot) {
        final count = snapshot.hasData ? snapshot.data!.length : 0;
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
                Icons.video_library_rounded,
                color: Colors.white.withValues(alpha: 0.6),
                size: 15,
              ),
              const SizedBox(width: 6),
              Text(
                '$count Video',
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
    final hPad = VideoBreakpoints.horizontalPaddingFor(width);
    return Padding(
      padding: EdgeInsets.fromLTRB(hPad, 20, hPad, 8),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: VideoBreakpoints.maxContentWidth,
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
                      hintText: 'Cari video...',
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
              color: VideoColors.secondaryBlue,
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
            'Gagal memuat video',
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
          Icon(
            Icons.video_library_outlined,
            color: Colors.grey.shade300,
            size: 64,
          ),
          const SizedBox(height: 12),
          Text(
            'Belum ada video tersedia',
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
            'Video tidak ditemukan',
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
    final columns = VideoBreakpoints.columnsFor(width);
    final aspect = VideoBreakpoints.aspectRatioFor(columns);
    final hPad = VideoBreakpoints.horizontalPaddingFor(width);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: VideoBreakpoints.maxContentWidth,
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
            imageHeight: VideoBreakpoints.cardImageHeightFor(columns),
          ),
        ),
      ),
    );
  }

  Widget _buildVideoGrid(List<VideoModel> videos, double width) {
    final columns = VideoBreakpoints.columnsFor(width);
    final aspect = VideoBreakpoints.aspectRatioFor(columns);
    final hPad = VideoBreakpoints.horizontalPaddingFor(width);
    final imageHeight = VideoBreakpoints.cardImageHeightFor(columns);

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          maxWidth: VideoBreakpoints.maxContentWidth,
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
          itemCount: videos.length,
          itemBuilder: (context, index) {
            final video = videos[index];
            final accent = VideoColors.accentForIndex(index);
            final imageAsset = VideoColors.imageForIndex(index);
            final heroTag = 'video-thumb-${video.id}';

            return _VideoCard(
              video: video,
              accent: accent,
              imageAsset: imageAsset,
              imageHeight: imageHeight,
              heroTag: heroTag,
              onTap: () =>
                  _putarVideo(context, video.videoUrl, video.judulVideo),
            );
          },
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
//  SHIMMER CARD (skeleton loading) — sama dengan materi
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
//  VIDEO CARD (GRID VERSION) — mengikuti gaya _ModulCard di materi
// ═══════════════════════════════════════════════════════════════
class _VideoCard extends StatefulWidget {
  final VideoModel video;
  final Color accent;
  final String imageAsset;
  final double imageHeight;
  final String heroTag;
  final VoidCallback onTap;

  const _VideoCard({
    required this.video,
    required this.accent,
    required this.imageAsset,
    required this.heroTag,
    required this.onTap,
    this.imageHeight = 84,
  });

  @override
  State<_VideoCard> createState() => _VideoCardState();
}

class _VideoCardState extends State<_VideoCard> {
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
        child: Icon(Icons.play_circle_fill_rounded, color: accent, size: 30),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final accent = widget.accent;
    final video = widget.video;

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
                // Banner thumbnail video. Tinggi mengikuti jumlah kolom grid
                // (imageHeight) supaya proporsinya tetap enak dilihat di
                // semua ukuran layar, dengan overlay gradient tipis di
                // bagian bawah agar badge nomor urut selalu terbaca, dan
                // ikon play kecil di tengah sebagai penanda video.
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
                    Center(
                      child: Container(
                        padding: const EdgeInsets.all(6),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.35),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.play_arrow_rounded,
                          color: Colors.white,
                          size: 18,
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
                          '#${video.urutan}',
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
                                    video.judulVideo,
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
                                    video.deskripsi,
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
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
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
                                    Icons.smart_display_rounded,
                                    size: 11,
                                    color: accent,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'VIDEO',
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
                            if (video.durasi.isNotEmpty) ...[
                              const SizedBox(width: 6),
                              Icon(
                                Icons.access_time_rounded,
                                size: 11,
                                color: Colors.grey.shade400,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                video.durasi,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  color: Colors.grey.shade500,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Tonton Video',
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
