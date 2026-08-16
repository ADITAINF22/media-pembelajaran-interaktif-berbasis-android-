import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:media_pembelajaran/login/login.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:media_pembelajaran/Guru/materi/kelola_materi.dart';
import 'package:media_pembelajaran/Guru/video/kelola_video.dart';
import 'package:media_pembelajaran/Guru/kuis/kelola_kuis.dart';
import 'package:media_pembelajaran/Guru/latihan/kelola_latihan.dart';
import 'package:media_pembelajaran/Guru/hasil/hasil_latihan.dart';
import 'package:media_pembelajaran/Guru/siswa/data_siswa.dart';
import 'package:media_pembelajaran/Guru/hasil/hasil_kuis.dart';
import 'package:media_pembelajaran/Siswa/profil.dart';

// KUNCI PENYIMPANAN LOKAL UNTUK LOGO
// → Di mobile/desktop: menyimpan PATH file lokal.
// → Di web: menyimpan gambar sebagai base64 (tidak ada filesystem asli
//   di browser, jadi path_provider + dart:io File tidak bisa dipakai).
const String _kLogoPathPrefKey = 'logo_path_lokal';

// TOKEN DESAIN
class _Palette {
  static const inkNavyDark = Color(0xFF101B30);
  static const inkNavy = Color(0xFF1B2C4C);
  static const inkNavyLight = Color(0xFF2D4674);
  static const paper = Color(0xFFFAF7F1);
  static const paperDark = Color(0xFF14181F);
  static const cardLight = Colors.white;
  static const cardDark = Color(0xFF1C212B);
  static const ink = Color(0xFF1A1F2B);

  static const teal = Color(0xFF2F8F86);
  static const indigo = Color(0xFF3B5BA0);
  static const coral = Color(0xFFE3603F);
  static const plum = Color(0xFF7C5295);
  static const mustard = Color(0xFFC98A2A);
  static const slate = Color(0xFF45618C);
  static const forest = Color(0xFF3D7A5C);
  static const danger = Color(0xFFD1473A);
}

TextStyle _display({
  required double size,
  Color? color,
  FontWeight weight = FontWeight.w600,
}) => GoogleFonts.fraunces(
  fontSize: size,
  color: color,
  fontWeight: weight,
  letterSpacing: -0.2,
);

TextStyle _body({
  required double size,
  Color? color,
  FontWeight weight = FontWeight.w500,
  double? letterSpacing,
  double? height,
}) => GoogleFonts.plusJakartaSans(
  fontSize: size,
  color: color,
  fontWeight: weight,
  letterSpacing: letterSpacing,
  height: height,
);

class DashboardGuru extends StatefulWidget {
  const DashboardGuru({super.key});

  @override
  State<DashboardGuru> createState() => _DashboardGuruState();
}

class _DashboardGuruState extends State<DashboardGuru> {
  int _currentIndex = 0;
  bool _loadingGuru = true;

  // ── logo lokal ──
  // _logoPath  → dipakai di mobile/desktop (path file di storage aplikasi)
  // _logoBytes → dipakai di web (gambar disimpan sebagai bytes/base64)
  String? _logoPath;
  Uint8List? _logoBytes;

  Map<String, dynamic> _guruData = {
    "nama": "",
    "sekolah": "SMK Negeri 1 Koto XI Tarusan",
  };

  final List<Map<String, dynamic>> _allMenus = const [
    {
      "title": "Kelola Materi",
      "icon": Icons.menu_book_rounded,
      "color": _Palette.teal,
      "route": "materi",
    },
    {
      "title": "Kelola Video",
      "icon": Icons.play_circle_filled_rounded,
      "color": _Palette.indigo,
      "route": "video",
    },
    {
      "title": "Kelola Kuis",
      "icon": Icons.quiz_rounded,
      "color": _Palette.coral,
      "route": "kuis",
    },
    {
      "title": "Kelola Latihan",
      "icon": Icons.assignment_rounded,
      "color": _Palette.plum,
      "route": "latihan",
    },
    {
      "title": "Hasil Kuis",
      "icon": Icons.bar_chart_rounded,
      "color": _Palette.slate,
      "route": "hasil_kuis",
    },
    {
      "title": "Hasil Latihan",
      "icon": Icons.assessment_rounded,
      "color": _Palette.forest,
      "route": "hasil_latihan",
    },
    {
      "title": "Data Pengguna",
      "icon": Icons.people_rounded,
      "color": _Palette.mustard,
      "route": "siswa",
    },
  ];

  static const _kelolaRoutes = ["materi", "video", "kuis", "latihan"];
  static const _hasilRoutes = ["hasil_kuis", "hasil_latihan"];

  @override
  void initState() {
    super.initState();
    _loadGuruData();
    _loadLocalLogo();
  }

  Future<void> _loadGuruData() async {
    try {
      final users = FirebaseAuth.instance.currentUser;
      if (users == null) {
        setState(() => _loadingGuru = false);
        return;
      }

      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(users.uid)
          .get();

      if (doc.exists && doc.data() != null) {
        final data = doc.data()!;
        _guruData = {
          "nama":
              data["name"] ??
              users.displayName ??
              "Guru Rekayasa Perangkat Lunak </>",
          "sekolah": data["sekolah"] ?? "SMK Negeri 1 Koto XI Tarusan",
        };
      } else {
        _guruData = {
          "nama": users.displayName ?? "Guru Rekayasa Perangkat Lunak </>",
          "sekolah": "SMK Negeri 1 Koto XI Tarusan",
        };
      }
    } catch (e) {
      debugPrint("Gagal memuat data guru: $e");
      _guruData = {
        "nama": "Guru Rekayasa Perangkat Lunak </>",
        "sekolah": "SMK Negeri 1 Koto XI Tarusan",
      };
    } finally {
      if (mounted) setState(() => _loadingGuru = false);
    }
  }

  // ── Baca logo lokal yang tersimpan dari sesi sebelumnya ──
  // Web: baca base64 dari SharedPreferences → decode ke bytes.
  // Mobile/Desktop: baca path file dari SharedPreferences, pastikan
  // file-nya masih ada di storage.
  Future<void> _loadLocalLogo() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      if (kIsWeb) {
        final b64 = prefs.getString(_kLogoPathPrefKey);
        if (b64 != null && b64.isNotEmpty) {
          final bytes = base64Decode(b64);
          if (mounted) setState(() => _logoBytes = bytes);
        }
      } else {
        final path = prefs.getString(_kLogoPathPrefKey);
        if (path != null && await File(path).exists()) {
          if (mounted) setState(() => _logoPath = path);
        }
      }
    } catch (e) {
      debugPrint("Gagal memuat logo lokal: $e");
    }
  }

  // ── Tampilkan pilihan sumber gambar (Kamera / Galeri) ──
  Future<void> _showPilihSumberGambar() async {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: isDark ? _Palette.cardDark : _Palette.cardLight,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.grey.withValues(alpha: 0.4),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                "Ganti gambar profil?",
                style: _display(
                  size: 16,
                  color: isDark ? Colors.white : _Palette.ink,
                ),
              ),
              const SizedBox(height: 8),
              ListTile(
                leading: const Icon(
                  Icons.photo_library_rounded,
                  color: _Palette.indigo,
                ),
                title: Text(
                  "Pilih dari Galeri",
                  style: _body(
                    size: 14,
                    weight: FontWeight.w600,
                    color: isDark ? Colors.white : _Palette.ink,
                  ),
                ),
                onTap: () => Navigator.pop(ctx, ImageSource.gallery),
              ),
              // Kamera hanya masuk akal di mobile/desktop dengan kamera
              // fisik. Di web browser tetap didukung oleh image_picker
              // (akan membuka kamera lewat browser jika tersedia), jadi
              // opsinya tetap ditampilkan di semua platform.
              ListTile(
                leading: const Icon(
                  Icons.camera_alt_rounded,
                  color: _Palette.teal,
                ),
                title: Text(
                  "Ambil dari Kamera",
                  style: _body(
                    size: 14,
                    weight: FontWeight.w600,
                    color: isDark ? Colors.white : _Palette.ink,
                  ),
                ),
                onTap: () => Navigator.pop(ctx, ImageSource.camera),
              ),
              const SizedBox(height: 8),
            ],
          ),
        );
      },
    );

    if (source == null) return;
    await _pilihDanSimpanLogo(source);
  }

  // ── Pilih gambar & simpan secara lokal, dengan jalur berbeda per platform ──
  // Web      : baca sebagai bytes, simpan base64 di SharedPreferences,
  //            lalu tampilkan lewat Image.memory.
  // Mobile/  : salin file ke folder dokumen aplikasi, simpan PATH-nya
  // Desktop    di SharedPreferences, tampilkan lewat Image.file.
  Future<void> _pilihDanSimpanLogo(ImageSource source) async {
    try {
      final picker = ImagePicker();
      final picked = await picker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 800,
      );
      if (picked == null) return;

      final prefs = await SharedPreferences.getInstance();

      if (kIsWeb) {
        final bytes = await picked.readAsBytes();
        await prefs.setString(_kLogoPathPrefKey, base64Encode(bytes));

        if (mounted) {
          setState(() {
            _logoBytes = bytes;
            _logoPath = null;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Logo berhasil diperbarui"),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
        return;
      }

      final dir = await getApplicationDocumentsDirectory();
      final ext = picked.path.split('.').last;
      // Nama file tetap (bukan berdasar timestamp) supaya path lama
      // otomatis tertimpa & tidak menumpuk file logo lama di storage.
      final newPath = '${dir.path}/logo_sekolah_guru.$ext';

      final savedFile = await File(picked.path).copy(newPath);

      await prefs.setString(_kLogoPathPrefKey, savedFile.path);

      if (mounted) {
        setState(() {
          _logoPath = savedFile.path;
          _logoBytes = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Logo berhasil diperbarui"),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      debugPrint("Gagal menyimpan logo: $e");
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Gagal memperbarui logo, coba lagi"),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _logout() async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: isDark ? _Palette.cardDark : _Palette.cardLight,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        title: Text(
          "Keluar Aplikasi",
          style: _body(
            size: 17,
            weight: FontWeight.w700,
            color: isDark ? Colors.white : _Palette.ink,
          ),
        ),
        content: Text(
          "Apakah Anda yakin ingin keluar?",
          style: _body(
            size: 14,
            color: isDark ? Colors.grey[300] : Colors.grey[700],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(
              "Batal",
              style: _body(size: 14, weight: FontWeight.w600),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _Palette.danger,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(
              "Keluar",
              style: _body(
                size: 14,
                weight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    await FirebaseAuth.instance.signOut();
    if (!mounted) return;

    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (_) => const LoginPage()),
      (route) => false,
    );
  }

  void _navigateTo(BuildContext context, String route) {
    Widget page;
    switch (route) {
      case "materi":
        page = const KelolaMateriPage();
        break;
      case "video":
        page = const KelolaVideoPage();
        break;
      case "kuis":
        page = const KelolaLKuisPage();
        break;
      case "latihan":
        page = const KelolaLatihanPage();
        break;
      case "siswa":
        page = const KelolaPenggunaPage();
        break;
      case "hasil_kuis":
        page = const HasilKuisPage();
        break;
      case "hasil_latihan":
        page = const HasilLatihanGuruPage();
        break;
      case "profil":
        page = const ProfilPage();
        break;
      default:
        page = const Placeholder(child: Text("Halaman tidak ditemukan"));
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => page,
        settings: RouteSettings(name: route),
      ),
    );
  }

  // Handler tap navbar bawah. Semua tab (termasuk Profil) hanya mengganti
  // konten di dalam Scaffold yang sama lewat _currentIndex, sehingga
  // _FloatingNavbar tetap terlihat saat tab Profil aktif. Body memakai
  // IndexedStack (bukan AnimatedSwitcher+KeyedSubtree) supaya state tiap
  // tab (mis. posisi scroll) tidak ikut hilang saat pindah tab.
  void _onNavbarTap(int index) {
    if (_currentIndex == index) return;
    setState(() => _currentIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmall = screenWidth < 600;

    final kelolaMenus = _allMenus
        .where((m) => _kelolaRoutes.contains(m["route"]))
        .toList();
    final hasilMenus = _allMenus
        .where((m) => _hasilRoutes.contains(m["route"]))
        .toList();

    final tabs = <Widget>[
      _MenuGridTab(
        title: "Menu Kelola",
        menus: _allMenus,
        isDark: isDark,
        isSmall: isSmall,
        onMenuTap: (route) => _navigateTo(context, route),
        banner: _PromoBanner(menuCount: _allMenus.length),
        formation: const [3, 3, 1],
      ),
      _MenuGridTab(
        title: "Kelola Konten",
        menus: kelolaMenus,
        isDark: isDark,
        isSmall: isSmall,
        onMenuTap: (route) => _navigateTo(context, route),
      ),
      _MenuGridTab(
        title: "Hasil Latihan & Kuis",
        menus: hasilMenus,
        isDark: isDark,
        isSmall: isSmall,
        onMenuTap: (route) => _navigateTo(context, route),
      ),
      // Tab Profil menampilkan ProfilPage sebagai konten tab (bukan
      // Navigator.push) supaya _FloatingNavbar tetap terlihat.
      const ProfilPage(),
    ];

    return Scaffold(
      backgroundColor: isDark ? _Palette.paperDark : _Palette.paper,
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            // Header dashboard guru disembunyikan saat tab Profil (index 3)
            // aktif, karena ProfilPage sudah punya header sendiri.
            if (_currentIndex != 3)
              _GuruHeader(
                guruData: _guruData,
                loading: _loadingGuru,
                isSmall: isSmall,
                onLogout: _logout,
                logoPath: _logoPath,
                logoBytes: _logoBytes,
                onEditLogo: _showPilihSumberGambar,
              ),
            Expanded(
              // ── IndexedStack: semua tab tetap hidup di memori, jadi
              //    posisi scroll & state lokal tiap tab tidak ter-reset
              //    setiap kali user berpindah tab (beda dari perilaku
              //    AnimatedSwitcher+KeyedSubtree sebelumnya) ──
              child: IndexedStack(index: _currentIndex, children: tabs),
            ),
          ],
        ),
      ),
      bottomNavigationBar: _FloatingNavbar(
        currentIndex: _currentIndex,
        isDark: isDark,
        onTap: _onNavbarTap,
      ),
    );
  }
}

// LATAR PARTIKEL BERGERAK — HEADER
// → Titik-titik kecil yang melayang naik perlahan lalu muncul lagi
//   dari bawah secara loop (seperti gelembung/kunang-kunang), dengan
//   kecepatan, ukuran, dan fase acak per partikel supaya gerakannya
//   tidak seragam/kaku. Warnanya dari palet aksen guru (teal, indigo,
//   coral, mustard) dengan opacity rendah, jadi tetap kalem dan tidak
//   mengganggu keterbacaan teks header.
class _HeaderParticlesBackground extends StatefulWidget {
  const _HeaderParticlesBackground();

  @override
  State<_HeaderParticlesBackground> createState() =>
      _HeaderParticlesBackgroundState();
}

class _HeaderParticlesBackgroundState extends State<_HeaderParticlesBackground>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;
  late final List<_HeaderParticle> _particles;

  static const _colors = [
    _Palette.teal,
    _Palette.indigo,
    _Palette.coral,
    _Palette.mustard,
  ];

  @override
  void initState() {
    super.initState();
    final rng = math.Random(7);
    _particles = List.generate(16, (i) {
      return _HeaderParticle(
        dx: rng.nextDouble(),
        startY: rng.nextDouble(),
        speed: 0.05 + rng.nextDouble() * 0.09,
        radius: 1.2 + rng.nextDouble() * 2.0,
        drift: (rng.nextDouble() - 0.5) * 0.4,
        color: _colors[i % _colors.length],
        opacity: 0.25 + rng.nextDouble() * 0.35,
      );
    });
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 20),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, _) => CustomPaint(
        painter: _HeaderParticlesPainter(particles: _particles, t: _ctrl.value),
        child: const SizedBox.expand(),
      ),
    );
  }
}

class _HeaderParticle {
  final double dx;
  final double startY;
  final double speed;
  final double radius;
  final double drift;
  final Color color;
  final double opacity;

  _HeaderParticle({
    required this.dx,
    required this.startY,
    required this.speed,
    required this.radius,
    required this.drift,
    required this.color,
    required this.opacity,
  });
}

class _HeaderParticlesPainter extends CustomPainter {
  final List<_HeaderParticle> particles;
  final double t;
  _HeaderParticlesPainter({required this.particles, required this.t});

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in particles) {
      // posisi vertikal: naik terus lalu wrap kembali ke bawah (mod 1.0)
      final progress = (p.startY - t * p.speed * 6) % 1.0;
      final y = size.height * (progress < 0 ? progress + 1 : progress);
      final x =
          size.width * p.dx +
          math.sin((t * 2 * math.pi) + p.dx * 10) * p.drift * 18;
      // memudar di dekat tepi atas & bawah biar transisi wrap halus
      final edgeFade = (y < size.height * 0.12)
          ? (y / (size.height * 0.12))
          : (y > size.height * 0.88)
          ? (1 - (y - size.height * 0.88) / (size.height * 0.12))
          : 1.0;
      canvas.drawCircle(
        Offset(x, y),
        p.radius,
        Paint()
          ..color = p.color.withValues(
            alpha: p.opacity * edgeFade.clamp(0.0, 1.0),
          ),
      );
    }
  }

  @override
  bool shouldRepaint(_HeaderParticlesPainter old) => old.t != t;
}

// PELUKIS POLA GRID
class _GridPatternPainter extends CustomPainter {
  const _GridPatternPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withValues(alpha: 0.055)
      ..strokeWidth = 1;
    const step = 22.0;
    for (double x = 0; x < size.width; x += step) {
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (double y = 0; y < size.height; y += step) {
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant _GridPatternPainter oldDelegate) => false;
}

// PELUKIS CINCIN PUTUS-PUTUS
class _DashedRingPainter extends CustomPainter {
  final Color color;

  const _DashedRingPainter(this.color);

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width / 2;
    final paint = Paint()
      ..color = color.withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;

    const dashCount = 28;
    const gapFraction = 0.45;
    for (int i = 0; i < dashCount; i++) {
      final startAngle = (i / dashCount) * 2 * math.pi;
      final sweep = (1 / dashCount) * 2 * math.pi * (1 - gapFraction);
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweep,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _DashedRingPainter oldDelegate) =>
      oldDelegate.color != color;
}

// CINCIN PUTUS-PUTUS BERPUTAR (animasi berkelanjutan)
class _RotatingDashedRing extends StatefulWidget {
  final Color color;
  final double size;
  final Duration duration;

  const _RotatingDashedRing({
    required this.color,
    required this.size,
    this.duration = const Duration(seconds: 10),
  });

  @override
  State<_RotatingDashedRing> createState() => _RotatingDashedRingState();
}

class _RotatingDashedRingState extends State<_RotatingDashedRing>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: widget.duration)
      ..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final turns = _controller.value * 2 * math.pi;
        return Transform.rotate(angle: turns, child: child);
      },
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: CustomPaint(painter: _DashedRingPainter(widget.color)),
      ),
    );
  }
}

// HEADER
// → Sekarang StatefulWidget: begitu widget ini pertama kali tampil,
//   seluruh isi header (badge sekolah, nama guru, sapaan, tombol logout)
//   masuk dengan fade + slide dari atas, staggered ringan antar elemen,
//   senada dengan pola entrance di dashboard siswa. Saat data dari
//   Firestore masih loading lalu selesai (`didUpdateWidget`), entrance
//   diputar ulang sekali supaya transisi shimmer -> data terasa halus,
//   bukan berubah tiba-tiba.
// → Tombol logout ditambah haptic feedback + animasi tekan (scale).
// → Badge logo (_StampBadge) sekarang bisa di-tap untuk mengganti logo
//   sekolah dengan foto dari galeri/kamera, tersimpan lokal (path file
//   di mobile/desktop, bytes di web).
class _GuruHeader extends StatefulWidget {
  final Map<String, dynamic> guruData;
  final bool loading;
  final bool isSmall;
  final VoidCallback onLogout;
  final String? logoPath;
  final Uint8List? logoBytes;
  final VoidCallback? onEditLogo;

  const _GuruHeader({
    required this.guruData,
    required this.loading,
    required this.isSmall,
    required this.onLogout,
    this.logoPath,
    this.logoBytes,
    this.onEditLogo,
  });

  @override
  State<_GuruHeader> createState() => _GuruHeaderState();
}

class _GuruHeaderState extends State<_GuruHeader>
    with SingleTickerProviderStateMixin {
  late AnimationController _entranceCtrl;
  late Animation<double> _rowFade;
  late Animation<Offset> _rowSlide;
  late Animation<double> _greetFade;
  late Animation<Offset> _greetSlide;

  bool _logoutPressed = false;

  @override
  void initState() {
    super.initState();
    _entranceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _rowFade = CurvedAnimation(
      parent: _entranceCtrl,
      curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
    );
    _rowSlide = Tween<Offset>(begin: const Offset(0, -0.25), end: Offset.zero)
        .animate(
          CurvedAnimation(
            parent: _entranceCtrl,
            curve: const Interval(0.0, 0.6, curve: Curves.easeOutCubic),
          ),
        );
    _greetFade = CurvedAnimation(
      parent: _entranceCtrl,
      curve: const Interval(0.25, 1.0, curve: Curves.easeOut),
    );
    _greetSlide = Tween<Offset>(begin: const Offset(-0.15, 0), end: Offset.zero)
        .animate(
          CurvedAnimation(
            parent: _entranceCtrl,
            curve: const Interval(0.25, 1.0, curve: Curves.easeOutCubic),
          ),
        );
    _entranceCtrl.forward();
  }

  @override
  void didUpdateWidget(_GuruHeader old) {
    super.didUpdateWidget(old);
    // ── data guru baru selesai dimuat (loading true -> false): putar
    //    ulang entrance sekali supaya transisi dari shimmer ke data asli
    //    terasa hidup, bukan berganti secara instan ──
    if (old.loading && !widget.loading) {
      _entranceCtrl.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _entranceCtrl.dispose();
    super.dispose();
  }

  String get _sapaan {
    final hour = DateTime.now().hour;
    if (hour < 11) return "Selamat Pagi";
    if (hour < 15) return "Selamat Siang";
    if (hour < 18) return "Selamat Sore";
    return "Selamat Malam";
  }

  @override
  Widget build(BuildContext context) {
    final guruData = widget.guruData;
    final loading = widget.loading;
    final isSmall = widget.isSmall;

    final namaGuru = (guruData["nama"] as String?)?.trim().isNotEmpty == true
        ? guruData["nama"] as String
        : "Guru Rekayasa Perangkat Lunak </>";
    final namaSekolah = guruData["sekolah"] as String? ?? "";

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(28)),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.fromLTRB(
          isSmall ? 18 : 28,
          10,
          isSmall ? 18 : 28,
          14,
        ),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              _Palette.inkNavyDark,
              _Palette.inkNavy,
              _Palette.inkNavyLight,
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black26,
              blurRadius: 14,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Stack(
          children: [
            // ── latar bergerak: partikel kecil yang melayang perlahan
            //    di belakang header, sebagai ganti animasi gelombang
            //    sebelumnya yang dianggap kurang pas ──
            const Positioned.fill(child: _HeaderParticlesBackground()),
            const Positioned.fill(
              child: CustomPaint(painter: _GridPatternPainter()),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                FadeTransition(
                  opacity: _rowFade,
                  child: SlideTransition(
                    position: _rowSlide,
                    child: Row(
                      children: [
                        // ── LOGO: bisa di-tap untuk ganti foto lokal ──
                        _StampBadge(
                          size: isSmall ? 44 : 52,
                          logoPath: widget.logoPath,
                          logoBytes: widget.logoBytes,
                          onTap: widget.onEditLogo,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (loading)
                                _ShimmerLine(width: 110, height: 10)
                              else if (namaSekolah.isNotEmpty)
                                Text(
                                  namaSekolah.toUpperCase(),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: _body(
                                    size: isSmall ? 9.5 : 10.5,
                                    color: Colors.white.withValues(alpha: 0.7),
                                    weight: FontWeight.w700,
                                    letterSpacing: 1.0,
                                  ),
                                ),
                              const SizedBox(height: 2),
                              if (loading)
                                _ShimmerLine(width: 140, height: 14)
                              else
                                Text(
                                  namaGuru,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: _display(
                                    size: isSmall ? 15 : 17,
                                    color: Colors.white,
                                    weight: FontWeight.w600,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        // ── TOMBOL LOGOUT: haptic + animasi tekan ──
                        GestureDetector(
                          onTapDown: (_) {
                            setState(() => _logoutPressed = true);
                            HapticFeedback.lightImpact();
                          },
                          onTapUp: (_) {
                            setState(() => _logoutPressed = false);
                            widget.onLogout();
                          },
                          onTapCancel: () =>
                              setState(() => _logoutPressed = false),
                          child: AnimatedScale(
                            scale: _logoutPressed ? 0.88 : 1.0,
                            duration: const Duration(milliseconds: 120),
                            curve: Curves.easeOut,
                            child: Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(11),
                                border: Border.all(
                                  color: Colors.white.withValues(alpha: 0.18),
                                ),
                              ),
                              child: const Icon(
                                Icons.logout_rounded,
                                color: Colors.white,
                                size: 18,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                FadeTransition(
                  opacity: _greetFade,
                  child: SlideTransition(
                    position: _greetSlide,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          loading ? "Memuat data…" : _sapaan,
                          style: _body(
                            size: isSmall ? 11 : 12,
                            color: Colors.white.withValues(alpha: 0.65),
                            weight: FontWeight.w600,
                            letterSpacing: 0.3,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          loading
                              ? "Selamat datang kembali"
                              : "Pak/Bu $namaGuru 👋",
                          style: _display(
                            size: isSmall ? 16 : 19,
                            color: Colors.white,
                            weight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          "Kelola pembelajaran dengan mudah hari ini",
                          style: _body(
                            size: isSmall ? 11 : 12.5,
                            color: Colors.white.withValues(alpha: 0.62),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── shimmer sekarang benar-benar "berkilau": gradient tipis bergerak
//    dari kiri ke kanan secara loop, bukan kotak abu-abu diam ──
class _ShimmerLine extends StatefulWidget {
  final double width;
  final double height;
  const _ShimmerLine({required this.width, required this.height});

  @override
  State<_ShimmerLine> createState() => _ShimmerLineState();
}

class _ShimmerLineState extends State<_ShimmerLine>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(6),
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (_, _) {
          return Container(
            width: widget.width,
            height: widget.height,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment(-1.0 - _ctrl.value * 2, 0),
                end: Alignment(1.0 - _ctrl.value * 2, 0),
                colors: [
                  Colors.white.withValues(alpha: 0.16),
                  Colors.white.withValues(alpha: 0.38),
                  Colors.white.withValues(alpha: 0.16),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// STAMP BADGE — logo sekolah
// → Sekarang bisa di-tap (jika `onTap` diberikan) untuk mengganti logo.
//   Prioritas tampilan:
//     1. `logoBytes` (web) → Image.memory
//     2. `logoPath` (mobile/desktop) → Image.file
//     3. asset bawaan `assets/images/rpl.jpg`
//     4. ikon sekolah polos (jika asset gagal dimuat)
class _StampBadge extends StatelessWidget {
  final double size;
  final String? logoPath;
  final Uint8List? logoBytes;
  final VoidCallback? onTap;

  const _StampBadge({
    required this.size,
    this.logoPath,
    this.logoBytes,
    this.onTap,
  });

  static const _logoAsset = 'assets/images/rpl.jpg';

  Widget _fallbackAsset() => Image.asset(
    _logoAsset,
    fit: BoxFit.cover,
    errorBuilder: (_, _, _) =>
        Icon(Icons.school_rounded, color: Colors.white, size: size * 0.42),
  );

  @override
  Widget build(BuildContext context) {
    final hasBytes = logoBytes != null && logoBytes!.isNotEmpty;
    final hasLocalLogo = !hasBytes && logoPath != null && logoPath!.isNotEmpty;

    Widget content;
    if (hasBytes) {
      content = Image.memory(
        logoBytes!,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => _fallbackAsset(),
      );
    } else if (hasLocalLogo) {
      content = Image.file(
        File(logoPath!),
        fit: BoxFit.cover,
        // Jika file rusak/terhapus dari luar aplikasi,
        // tetap fallback ke asset bawaan.
        errorBuilder: (_, _, _) => _fallbackAsset(),
      );
    } else {
      content = _fallbackAsset();
    }

    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            CustomPaint(
              size: Size(size, size),
              painter: const _DashedRingPainter(Colors.white),
            ),
            Container(
              // Inner circle sedikit lebih besar mengikuti ukuran badge
              width: size - 10,
              height: size - 10,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.14),
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
              ),
              clipBehavior: Clip.antiAlias,
              child: content,
            ),
            // ── indikator kecil "bisa diedit" muncul hanya jika
            //    fitur ganti logo diaktifkan (onTap != null) ──
            if (onTap != null)
              Positioned(
                bottom: -2,
                right: -2,
                child: Container(
                  padding: const EdgeInsets.all(3),
                  decoration: const BoxDecoration(
                    color: _Palette.coral,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.edit_rounded,
                    size: 10,
                    color: Colors.white,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// TAB GRID MENU
class _MenuGridTab extends StatelessWidget {
  final String title;
  final List<Map<String, dynamic>> menus;
  final bool isDark;
  final bool isSmall;
  final void Function(String route) onMenuTap;
  // Banner promo opsional, ditampilkan di atas grid (mis. tab "Menu Kelola")
  final Widget? banner;
  // Formasi baris kustom, mis. [3, 3, 1] artinya baris pertama 3 kartu,
  // baris kedua 3 kartu, baris ketiga 1 kartu (full width).
  // Jika null, tampilan kembali ke GridView responsif seperti biasa.
  final List<int>? formation;

  const _MenuGridTab({
    required this.title,
    required this.menus,
    required this.isDark,
    required this.isSmall,
    required this.onMenuTap,
    this.banner,
    this.formation,
  });

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    int crossAxisCount;
    if (screenWidth < 700) {
      crossAxisCount = 2;
    } else if (screenWidth < 1000) {
      crossAxisCount = 3;
    } else {
      crossAxisCount = 4;
    }

    if (menus.isEmpty) {
      return Center(
        child: Text(
          "Belum ada menu di kategori ini",
          style: _body(
            size: 14,
            color: isDark ? Colors.grey[400] : Colors.grey[600],
          ),
        ),
      );
    }

    return ListView(
      padding: EdgeInsets.fromLTRB(
        isSmall ? 16 : 24,
        18,
        isSmall ? 16 : 24,
        28,
      ),
      children: [
        if (banner != null) ...[banner!, const SizedBox(height: 22)],
        Row(
          children: [
            Container(
              width: 4,
              height: 18,
              decoration: BoxDecoration(
                color: _Palette.coral,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              title,
              style: _display(
                size: 18,
                weight: FontWeight.w600,
                color: isDark ? Colors.white : _Palette.ink,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (formation != null)
          _buildFormationRows(formation!)
        else
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: menus.length,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: crossAxisCount,
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
              childAspectRatio: 1.15,
            ),
            itemBuilder: (context, index) {
              final menu = menus[index];
              return _MenuCard(
                menu: menu,
                index: index,
                isDark: isDark,
                isSmall: isSmall,
                onTap: () => onMenuTap(menu["route"] as String),
              );
            },
          ),
      ],
    );
  }

  // Menyusun kartu menu berdasarkan formasi baris kustom, mis. 3-3-1.
  Widget _buildFormationRows(List<int> pattern) {
    final rowHeight = isSmall ? 118.0 : 134.0;
    final rows = <Widget>[];
    int index = 0;

    for (final count in pattern) {
      if (index >= menus.length) break;
      final rowChildren = <Widget>[];
      final itemsInRow = math.min(count, menus.length - index);

      for (int i = 0; i < itemsInRow; i++) {
        final menu = menus[index];
        final cardIndex = index;
        rowChildren.add(
          Expanded(
            child: _MenuCard(
              menu: menu,
              index: cardIndex,
              isDark: isDark,
              isSmall: isSmall,
              onTap: () => onMenuTap(menu["route"] as String),
            ),
          ),
        );
        index++;
        if (i != itemsInRow - 1) rowChildren.add(const SizedBox(width: 14));
      }

      // ── baris berisi 1 kartu (mis. "Data Pengguna") dibuat lebih
      //    pendek daripada baris 3 kartu, karena full-width dengan
      //    tinggi yang sama terasa kebesaran ──
      final thisRowHeight = itemsInRow == 1
          ? (isSmall ? 100.0 : 110.0)
          : rowHeight;

      rows.add(
        SizedBox(
          height: thisRowHeight,
          child: Row(children: rowChildren),
        ),
      );
      rows.add(const SizedBox(height: 14));
    }
    // Sisa menu (jika ada) yang belum tertampung formasi, tampilkan sebagai baris tambahan
    if (index < menus.length) {
      final rowChildren = <Widget>[];
      for (int i = index; i < menus.length; i++) {
        final menu = menus[i];
        rowChildren.add(
          Expanded(
            child: _MenuCard(
              menu: menu,
              index: i,
              isDark: isDark,
              isSmall: isSmall,
              onTap: () => onMenuTap(menu["route"] as String),
            ),
          ),
        );
        if (i != menus.length - 1) rowChildren.add(const SizedBox(width: 14));
      }
      final leftoverHeight = (menus.length - index) == 1
          ? (isSmall ? 100.0 : 110.0)
          : rowHeight;
      rows.add(
        SizedBox(
          height: leftoverHeight,
          child: Row(children: rowChildren),
        ),
      );
      rows.add(const SizedBox(height: 14));
    }

    if (rows.isNotEmpty) rows.removeLast();
    return Column(children: rows);
  }
}

// BANNER PROMO — header ala "Belajar Jadi Mudah" untuk tab Menu Kelola
// (di sinilah cincin putus-putus sekarang berputar / beranimasi)
class _PromoBanner extends StatelessWidget {
  final int menuCount;

  const _PromoBanner({required this.menuCount});

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: Container(
        width: double.infinity,
        // ── padding diperkecil dari (22,24,16,24) agar banner lebih ringkas ──
        padding: const EdgeInsets.fromLTRB(16, 14, 12, 14),
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              _Palette.inkNavyDark,
              _Palette.inkNavy,
              _Palette.inkNavyLight,
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black26,
              blurRadius: 14,
              offset: Offset(0, 5),
            ),
          ],
        ),
        child: Stack(
          children: [
            const Positioned.fill(
              child: CustomPaint(painter: _GridPatternPainter()),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        // ── badge dipadatkan ──
                        padding: const EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.2),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.school_rounded,
                              color: Colors.white,
                              size: 11,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              "$menuCount MENU • TERSEDIA",
                              style: _body(
                                size: 9.5,
                                color: Colors.white,
                                weight: FontWeight.w700,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        "Kelola Jadi Mudah",
                        style: _display(
                          size: 19,
                          color: Colors.white,
                          weight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        "Pilih menu & mulai mengelola.",
                        style: _body(
                          size: 11.5,
                          color: Colors.white.withValues(alpha: 0.72),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 4),
                // ── kluster ikon: lebar dipatok tetap (bukan Expanded)
                //    supaya ukurannya ikut mengecil bersama banner,
                //    tidak lagi memakan sepertiga lebar banner ──
                const SizedBox(width: 78, child: _BannerIconCluster()),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// Kluster ikon dekoratif di sisi kanan banner — cincin di sini berputar
class _BannerIconCluster extends StatelessWidget {
  const _BannerIconCluster();

  Widget _satellite(IconData icon, double size) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white.withValues(alpha: 0.28)),
      ),
      child: Icon(icon, color: Colors.white, size: size * 0.46),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final s = constraints.maxWidth;
          return Stack(
            alignment: Alignment.center,
            children: [
              // ── CINCIN BERPUTAR (animasi dipindahkan ke sini) ──
              _RotatingDashedRing(
                color: Colors.white,
                size: s * 0.8,
                duration: const Duration(seconds: 10),
              ),
              Container(
                width: s * 0.4,
                height: s * 0.4,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.35),
                  ),
                ),
                child: Icon(
                  Icons.school_rounded,
                  color: Colors.white,
                  size: s * 0.2,
                ),
              ),
              Positioned(
                top: 0,
                left: s * 0.08,
                child: _satellite(Icons.menu_book_rounded, s * 0.26),
              ),
              Positioned(
                top: 2,
                right: 0,
                child: _satellite(Icons.description_rounded, s * 0.24),
              ),
              Positioned(
                bottom: 2,
                left: 0,
                child: _satellite(Icons.book_rounded, s * 0.24),
              ),
              Positioned(
                bottom: 0,
                right: s * 0.06,
                child: _satellite(Icons.article_rounded, s * 0.26),
              ),
              Positioned(
                left: -2,
                top: s * 0.47,
                child: Container(
                  width: 6,
                  height: 6,
                  decoration: const BoxDecoration(
                    color: Colors.white54,
                    shape: BoxShape.circle,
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

// ═══════════════════════════════════════════════════════════════
//  BOTTOM NAVBAR — DISAMAKAN DENGAN GAYA NAVBAR SISWA
//  (pill mengambang, ikon filled/outlined, background pill solid
//  untuk item aktif, animasi bounce, label di samping ikon)
// ═══════════════════════════════════════════════════════════════
class _FloatingNavbar extends StatefulWidget {
  final int currentIndex;
  final bool isDark;
  final void Function(int) onTap;

  const _FloatingNavbar({
    required this.currentIndex,
    required this.isDark,
    required this.onTap,
  });

  @override
  State<_FloatingNavbar> createState() => _FloatingNavbarState();
}

class _FloatingNavbarState extends State<_FloatingNavbar>
    with TickerProviderStateMixin {
  late List<AnimationController> _bounceCtrs;

  static const _items = [
    (Icons.dashboard_rounded, Icons.dashboard_outlined, 'Dashboard'),
    (Icons.edit_note_rounded, Icons.edit_note_outlined, 'Kelola'),
    (Icons.insert_chart_rounded, Icons.insert_chart_outlined, 'Hasil'),
    (Icons.person_rounded, Icons.person_outline_rounded, 'Profil Pengembang'),
  ];

  @override
  void initState() {
    super.initState();
    _bounceCtrs = List.generate(
      _items.length,
      (_) => AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 350),
      ),
    );
  }

  @override
  void didUpdateWidget(_FloatingNavbar old) {
    super.didUpdateWidget(old);
    if (old.currentIndex != widget.currentIndex) {
      _bounceCtrs[widget.currentIndex].forward(from: 0);
      HapticFeedback.lightImpact();
    }
  }

  @override
  void dispose() {
    for (final c in _bounceCtrs) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    return SafeArea(
      top: false,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 14),
        decoration: BoxDecoration(
          color: isDark ? _Palette.cardDark : _Palette.cardLight,
          borderRadius: BorderRadius.circular(36),
          boxShadow: [
            BoxShadow(
              color: _Palette.inkNavy.withValues(alpha: 0.14),
              blurRadius: 28,
              offset: const Offset(0, 8),
            ),
            BoxShadow(
              color: _Palette.indigo.withValues(alpha: 0.06),
              blurRadius: 48,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: List.generate(
              _items.length,
              (i) => _GuruNavItem(
                iconFilled: _items[i].$1,
                iconOutlined: _items[i].$2,
                label: _items[i].$3,
                isSelected: widget.currentIndex == i,
                isDark: isDark,
                bounceCtrl: _bounceCtrs[i],
                onTap: () => widget.onTap(i),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _GuruNavItem extends StatelessWidget {
  final IconData iconFilled, iconOutlined;
  final String label;
  final bool isSelected;
  final bool isDark;
  final AnimationController bounceCtrl;
  final VoidCallback onTap;

  const _GuruNavItem({
    required this.iconFilled,
    required this.iconOutlined,
    required this.label,
    required this.isSelected,
    required this.isDark,
    required this.bounceCtrl,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bounce = TweenSequence<double>([
      TweenSequenceItem(tween: Tween(begin: 1.0, end: 1.28), weight: 40),
      TweenSequenceItem(tween: Tween(begin: 1.28, end: 0.92), weight: 30),
      TweenSequenceItem(tween: Tween(begin: 0.92, end: 1.0), weight: 30),
    ]).animate(CurvedAnimation(parent: bounceCtrl, curve: Curves.easeOut));

    final inactiveColor = isDark ? Colors.grey[500]! : Colors.grey[500]!;

    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        padding: EdgeInsets.symmetric(
          horizontal: isSelected ? 18 : 14,
          vertical: 8,
        ),
        decoration: BoxDecoration(
          color: isSelected ? _Palette.inkNavy : Colors.transparent,
          borderRadius: BorderRadius.circular(28),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: _Palette.inkNavy.withValues(alpha: 0.30),
                    blurRadius: 14,
                    offset: const Offset(0, 4),
                  ),
                ]
              : [],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedBuilder(
              animation: bounce,
              builder: (_, child) => Transform.scale(
                scale: isSelected ? bounce.value : 1.0,
                child: child,
              ),
              child: Icon(
                isSelected ? iconFilled : iconOutlined,
                size: 22,
                color: isSelected ? Colors.white : inactiveColor,
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              child: isSelected
                  ? Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 90),
                        child: Text(
                          label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: _body(
                            size: 13,
                            weight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    )
                  : const SizedBox.shrink(),
            ),
          ],
        ),
      ),
    );
  }
}

// KARTU MENU — background berwarna + border aksen
// → Ditambah: entrance animation (fade + scale) yang muncul bertahap
//   per kartu sesuai `index` (stagger), dan InkWell + splash warna aksen
//   sebagai feedback "ripple" saat kartu disentuh (sebelumnya memakai
//   GestureDetector polos tanpa splash apa pun), plus haptic feedback
//   ringan setiap kali kartu ditekan.
class _MenuCard extends StatefulWidget {
  final Map<String, dynamic> menu;
  final int index;
  final bool isDark;
  final bool isSmall;
  final VoidCallback onTap;

  const _MenuCard({
    required this.menu,
    required this.index,
    required this.isDark,
    required this.isSmall,
    required this.onTap,
  });

  @override
  State<_MenuCard> createState() => _MenuCardState();
}

class _MenuCardState extends State<_MenuCard>
    with SingleTickerProviderStateMixin {
  bool _pressed = false;

  late AnimationController _entranceCtrl;
  late Animation<double> _entranceFade;
  late Animation<double> _entranceScale;

  @override
  void initState() {
    super.initState();
    _entranceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
    _entranceFade = CurvedAnimation(
      parent: _entranceCtrl,
      curve: Curves.easeOut,
    );
    _entranceScale = Tween<double>(begin: 0.85, end: 1.0).animate(
      CurvedAnimation(parent: _entranceCtrl, curve: Curves.easeOutBack),
    );
    // ── stagger ringan per kartu: 40ms + index*55ms ──
    Future.delayed(Duration(milliseconds: 40 + widget.index * 55), () {
      if (mounted) _entranceCtrl.forward();
    });
  }

  @override
  void dispose() {
    _entranceCtrl.dispose();
    super.dispose();
  }

  void _setPressed(bool value) {
    if (_pressed != value) setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.menu["color"] as Color;
    final isDark = widget.isDark;
    final isSmall = widget.isSmall;

    // ── WARNA BACKGROUND CARD ──
    // Light mode : tint sangat tipis dari warna aksen (opacity 0.09)
    // Dark mode  : tint gelap dari warna aksen (opacity 0.18)
    final cardBg = isDark
        ? color.withValues(alpha: 0.18)
        : color.withValues(alpha: 0.09);

    // Warna border mengikuti aksen, lebih terang saat tidak ditekan
    final borderColor = _pressed
        ? color.withValues(alpha: 0.60)
        : color.withValues(alpha: 0.28);

    // Warna teks judul: warna aksen agak gelap di light, putih di dark
    final titleColor = isDark ? Colors.white : color.withValues(alpha: 0.88);

    return FadeTransition(
      opacity: _entranceFade,
      child: ScaleTransition(
        scale: _entranceScale,
        child: AnimatedScale(
          scale: _pressed ? 0.96 : 1.0,
          duration: const Duration(milliseconds: 120),
          curve: Curves.easeOut,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              // ── background berwarna ──
              color: cardBg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: borderColor,
                width: _pressed ? 1.5 : 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: _pressed ? 0.08 : 0.14),
                  blurRadius: _pressed ? 6 : 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTapDown: (_) => _setPressed(true),
                onTapCancel: () => _setPressed(false),
                onTapUp: (_) => _setPressed(false),
                onTap: () {
                  HapticFeedback.lightImpact();
                  widget.onTap();
                },
                splashColor: color.withValues(alpha: 0.18),
                highlightColor: color.withValues(alpha: 0.08),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // strip aksen kiri — sedikit lebih tebal agar mencolok di atas latar berwarna
                    Container(width: 5, color: color),
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              width: isSmall ? 52 : 58,
                              height: isSmall ? 52 : 58,
                              decoration: BoxDecoration(
                                // icon box sedikit lebih opaque agar kontras di atas card berwarna
                                color: color.withValues(alpha: 0.18),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Icon(
                                widget.menu["icon"] as IconData,
                                size: isSmall ? 30 : 34,
                                color: color,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              widget.menu["title"] as String,
                              style: _body(
                                size: isSmall ? 11.5 : 13,
                                weight: FontWeight.w700,
                                // ── warna teks judul mengikuti aksen ──
                                color: titleColor,
                                height: 1.15,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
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
        ),
      ),
    );
  }
}
