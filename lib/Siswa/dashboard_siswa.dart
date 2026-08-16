import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:media_pembelajaran/Login/login.dart';
import 'package:media_pembelajaran/Siswa/materi/materi.dart';
import 'package:media_pembelajaran/Siswa/video/video.dart';
import 'package:media_pembelajaran/Siswa/chatbot.dart';
import 'package:media_pembelajaran/Siswa/menu_simulasi.dart';
import 'package:media_pembelajaran/Siswa/petunjuk.dart';
import 'package:media_pembelajaran/Siswa/profil.dart';
import 'package:media_pembelajaran/Siswa/latihan/latihandankuis.dart';

//  PALETTE
class AppColors {
  static const pageBg = Color(0xFFF0F4FF);
  static const cardWhite = Color(0xFFFFFFFF);
  static const surfaceBlue = Color(0xFFE8EEFF);

  static const headerDeep = Color(0xFF060E2B);
  static const headerMid = Color(0xFF1A3578);
  static const headerAccent = Color(0xFF2563EB);

  static const primary = Color(0xFF1A3578);
  static const primaryLight = Color(0xFF2563EB);
  static const electric = Color(0xFF1D4ED8);

  static const purple = Color(0xFF6D28D9);
  static const purpleBg = Color(0xFFF0ECFF);
  static const red = Color(0xFFDC2626);
  static const redBg = Color(0xFFFFF0F0);
  static const amber = Color(0xFFD97706);
  static const amberBg = Color(0xFFFFFAEB);
  static const teal = Color(0xFF0F766E);
  static const tealBg = Color(0xFFEDFCFA);

  static const textDark = Color(0xFF0D1B4B);
  static const textMid = Color(0xFF475569);
  static const textLight = Color(0xFF94A3B8);

  // ── BARU: palet warna untuk animasi header (gelombang, glow, dekorasi) ──
  static const waveBlue = Color(0xFF60A5FA);
  static const waveCyan = Color(0xFF38BDF8);
  static const wavePurple = Color(0xFFA78BFA);
  static const wavePink = Color(0xFFF472B6);
}

// ── KUNCI PENYIMPANAN LOKAL UNTUK FOTO PROFIL SISWA ──
// Mengikuti pola yang sama seperti logo sekolah di Dashboard Guru:
// → Web              : disimpan sebagai base64 di SharedPreferences.
// → Mobile/Desktop   : disimpan sebagai path file di storage aplikasi,
//                       path-nya disimpan di SharedPreferences.
// Key dibuat per-uid supaya tidak tertukar antar akun siswa yang
// pernah login di device yang sama.
String? _avatarPrefKeyFor(String? uid) {
  if (uid == null) return null;
  return 'siswa_avatar_$uid';
}

//  ANIMATED WAVE PAINTER
class _WavePainter extends CustomPainter {
  final double waveOffset;
  _WavePainter({required this.waveOffset});

  @override
  void paint(Canvas canvas, Size size) {
    _drawWave(
      canvas,
      size,
      amplitude: 18,
      frequency: 1.6,
      phase: waveOffset * 2 * pi,
      yBase: size.height * 0.86,
      color: AppColors.waveBlue.withValues(alpha: 0.18),
    );
    _drawWave(
      canvas,
      size,
      amplitude: 13,
      frequency: 2.0,
      phase: waveOffset * 2 * pi + pi / 3,
      yBase: size.height * 0.93,
      color: AppColors.waveCyan.withValues(alpha: 0.22),
    );
    _drawWave(
      canvas,
      size,
      amplitude: 9,
      frequency: 2.4,
      phase: waveOffset * 2 * pi + pi * 0.7,
      yBase: size.height * 0.98,
      color: AppColors.wavePurple.withValues(alpha: 0.25),
    );
  }

  void _drawWave(
    Canvas canvas,
    Size size, {
    required double amplitude,
    required double frequency,
    required double phase,
    required double yBase,
    required Color color,
  }) {
    final path = Path();
    const step = 2.0;
    path.moveTo(0, yBase);
    for (double x = 0; x <= size.width; x += step) {
      final y =
          yBase +
          amplitude * sin((x / size.width) * frequency * 2 * pi + phase);
      path.lineTo(x, y);
    }
    path.lineTo(size.width, size.height);
    path.lineTo(0, size.height);
    path.close();
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.fill,
    );
    final linePath = Path();
    linePath.moveTo(0, yBase);
    for (double x = 0; x <= size.width; x += step) {
      final y =
          yBase +
          amplitude * sin((x / size.width) * frequency * 2 * pi + phase);
      linePath.lineTo(x, y);
    }
    canvas.drawPath(
      linePath,
      Paint()
        ..color = color.withValues(alpha: color.a * 1.3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
  }

  @override
  bool shouldRepaint(_WavePainter old) => old.waveOffset != waveOffset;
}

//  ROTATING GLOW ICON
class _RotatingGlowIcon extends StatefulWidget {
  final double size;
  const _RotatingGlowIcon({this.size = 40});
  @override
  State<_RotatingGlowIcon> createState() => _RotatingGlowIconState();
}

class _RotatingGlowIconState extends State<_RotatingGlowIcon>
    with TickerProviderStateMixin {
  late AnimationController _rotateCtrl;
  late AnimationController _pulseCtrl;
  late Animation<double> _pulseAnim;

  @override
  void initState() {
    super.initState();
    _rotateCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1800),
    )..repeat(reverse: true);
    _pulseAnim = Tween<double>(
      begin: 0.5,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _pulseCtrl, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _rotateCtrl.dispose();
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final innerSize = widget.size * 0.85;
    final iconSize = widget.size * 0.68;
    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: AnimatedBuilder(
        animation: Listenable.merge([_rotateCtrl, _pulseAnim]),
        builder: (_, child) => Stack(
          alignment: Alignment.center,
          children: [
            Transform.rotate(
              angle: _rotateCtrl.value * 2 * pi,
              child: CustomPaint(
                size: Size(widget.size, widget.size),
                painter: _GlowArcPainter(glowOpacity: _pulseAnim.value),
              ),
            ),
            Container(
              width: innerSize,
              height: innerSize,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.20),
                borderRadius: BorderRadius.circular(10),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.wavePurple.withValues(
                      alpha: 0.25 * _pulseAnim.value,
                    ),
                    blurRadius: 8,
                    spreadRadius: 2,
                  ),
                ],
              ),
              padding: const EdgeInsets.all(2),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.asset(
                  'assets/images/rpl.jpg',
                  width: iconSize,
                  height: iconSize,
                  fit: BoxFit.contain,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GlowArcPainter extends CustomPainter {
  final double glowOpacity;
  _GlowArcPainter({required this.glowOpacity});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 2;
    final arcPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..strokeCap = StrokeCap.round
      ..shader = SweepGradient(
        startAngle: 0,
        endAngle: pi * 1.5,
        colors: [
          AppColors.waveCyan.withValues(alpha: 0.0),
          AppColors.waveCyan.withValues(alpha: 0.5 * glowOpacity),
          AppColors.wavePurple.withValues(alpha: 0.95 * glowOpacity),
          AppColors.wavePink.withValues(alpha: 0.5 * glowOpacity),
          AppColors.wavePink.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.2, 0.5, 0.8, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: radius));
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -pi / 2,
      pi * 1.5,
      false,
      arcPaint,
    );
    final headPaint = Paint()
      ..color = AppColors.wavePink.withValues(alpha: 0.95 * glowOpacity)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);
    final headX = center.dx + radius * cos(-pi / 2 + pi * 1.5);
    final headY = center.dy + radius * sin(-pi / 2 + pi * 1.5);
    canvas.drawCircle(Offset(headX, headY), 2.5, headPaint);
  }

  @override
  bool shouldRepaint(_GlowArcPainter old) => old.glowOpacity != glowOpacity;
}

//  DASHBOARD UTAMA
class DashboardSiswa extends StatefulWidget {
  const DashboardSiswa({super.key});
  @override
  State<DashboardSiswa> createState() => _DashboardSiswaState();
}

class _DashboardSiswaState extends State<DashboardSiswa>
    with SingleTickerProviderStateMixin {
  int _selectedIndex = 0;
  late AnimationController _pageCtrl;
  late Animation<double> _pageAnim;

  final ValueNotifier<int> _berandaReplayTick = ValueNotifier<int>(0);

  @override
  void initState() {
    super.initState();
    _pageCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    );
    _pageAnim = CurvedAnimation(parent: _pageCtrl, curve: Curves.easeOut);
    _pageCtrl.forward();
  }

  @override
  void dispose() {
    _pageCtrl.dispose();
    _berandaReplayTick.dispose();
    super.dispose();
  }

  void _goToTab(int index) {
    if (_selectedIndex == index) return;
    _pageCtrl.forward(from: 0);
    setState(() => _selectedIndex = index);
    if (index == 0) {
      _berandaReplayTick.value++;
    }
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      BerandaPage(onTabChange: _goToTab, replayTick: _berandaReplayTick),
      const MenuSimulasi(),
      const ChatbotPage(),
      const ProfilPage(),
    ];
    return Scaffold(
      backgroundColor: AppColors.pageBg,
      body: FadeTransition(
        opacity: _pageAnim,
        child: IndexedStack(index: _selectedIndex, children: pages),
      ),
      bottomNavigationBar: _PremiumNavBar(
        selectedIndex: _selectedIndex,
        onTap: _goToTab,
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
//  BOTTOM NAV BAR
// ═══════════════════════════════════════════════════════════════
class _PremiumNavBar extends StatefulWidget {
  final int selectedIndex;
  final void Function(int) onTap;
  const _PremiumNavBar({required this.selectedIndex, required this.onTap});
  @override
  State<_PremiumNavBar> createState() => _PremiumNavBarState();
}

class _PremiumNavBarState extends State<_PremiumNavBar>
    with TickerProviderStateMixin {
  late List<AnimationController> _bounceCtrs;

  static const _items = [
    (Icons.home_rounded, Icons.home_outlined, 'Beranda'),
    (Icons.play_arrow_rounded, Icons.play_arrow_outlined, 'Simulasi'),
    (Icons.smart_toy_rounded, Icons.smart_toy_outlined, 'Chatbot'),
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
  void didUpdateWidget(_PremiumNavBar old) {
    super.didUpdateWidget(old);
    if (old.selectedIndex != widget.selectedIndex) {
      _bounceCtrs[widget.selectedIndex].forward(from: 0);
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
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 22),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(36),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.14),
            blurRadius: 28,
            offset: const Offset(0, 8),
          ),
          BoxShadow(
            color: AppColors.electric.withValues(alpha: 0.06),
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
            (i) => _NavItem(
              iconFilled: _items[i].$1,
              iconOutlined: _items[i].$2,
              label: _items[i].$3,
              isSelected: widget.selectedIndex == i,
              bounceCtrl: _bounceCtrs[i],
              onTap: () => widget.onTap(i),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData iconFilled, iconOutlined;
  final String label;
  final bool isSelected;
  final AnimationController bounceCtrl;
  final VoidCallback onTap;

  const _NavItem({
    required this.iconFilled,
    required this.iconOutlined,
    required this.label,
    required this.isSelected,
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
          color: isSelected ? AppColors.primary : Colors.transparent,
          borderRadius: BorderRadius.circular(28),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.primary.withValues(alpha: 0.30),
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
                color: isSelected ? Colors.white : AppColors.textLight,
              ),
            ),
            AnimatedSize(
              duration: const Duration(milliseconds: 260),
              curve: Curves.easeOutCubic,
              child: isSelected
                  ? Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: Text(
                        label,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 13,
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

// ═══════════════════════════════════════════════════════════════
//  BERANDA PAGE
// ═══════════════════════════════════════════════════════════════
class BerandaPage extends StatefulWidget {
  final void Function(int) onTabChange;
  final ValueNotifier<int> replayTick;
  const BerandaPage({
    super.key,
    required this.onTabChange,
    required this.replayTick,
  });
  @override
  State<BerandaPage> createState() => _BerandaPageState();
}

class _BerandaPageState extends State<BerandaPage> {
  int _bannerIndex = 0;
  final PageController _pageCtrl = PageController(viewportFraction: 0.92);
  final ScrollController _scrollCtrl = ScrollController();
  Timer? _timer;

  // ── NAMA USER DARI FIRESTORE ──
  String _userName = 'Siswa'; // fallback sebelum data dimuat / jika gagal

  // ── PERUBAHAN: inisial avatar diambil dari huruf pertama _userName,
  //    bukan hardcode 'D' lagi. Otomatis ikut ter-update begitu
  //    _loadUserName() selesai memanggil setState(). ──
  String get _avatarInitial {
    final trimmed = _userName.trim();
    return trimmed.isNotEmpty ? trimmed[0].toUpperCase() : 'S';
  }

  // ── FOTO PROFIL LOKAL (mengikuti pola logo di Dashboard Guru) ──
  // _avatarPath  → dipakai di mobile/desktop (path file di storage aplikasi)
  // _avatarBytes → dipakai di web (gambar disimpan sebagai bytes/base64)
  String? _avatarPath;
  Uint8List? _avatarBytes;

  String? get _avatarPrefKey =>
      _avatarPrefKeyFor(FirebaseAuth.instance.currentUser?.uid);

  String _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return 'Selamat Pagi 🌅';
    if (hour < 15) return 'Selamat Siang ☀️';
    if (hour < 18) return 'Selamat Sore 🌤️';
    return 'Selamat Malam 🌙';
  }

  // ── AMBIL NAMA USER YANG SEDANG LOGIN DARI FIRESTORE ──
  Future<void> _loadUserName() async {
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid == null) return;

      final doc = await FirebaseFirestore.instance
          .collection('users') // ganti sesuai nama koleksi di Firestore-mu
          .doc(uid)
          .get();

      if (doc.exists && mounted) {
        final data = doc.data();
        final name = data?['nama'] ?? data?['name'];
        if (name != null && name.toString().trim().isNotEmpty) {
          setState(() => _userName = name.toString());
        }
      }
    } catch (e) {
      debugPrint('Gagal memuat nama user: $e');
    }
  }

  // ── Baca foto profil lokal yang tersimpan dari sesi sebelumnya ──
  // Web: baca base64 dari SharedPreferences → decode ke bytes.
  // Mobile/Desktop: baca path file dari SharedPreferences, pastikan
  // file-nya masih ada di storage.
  Future<void> _loadLocalAvatar() async {
    try {
      final key = _avatarPrefKey;
      if (key == null) return;
      final prefs = await SharedPreferences.getInstance();

      if (kIsWeb) {
        final b64 = prefs.getString(key);
        if (b64 != null && b64.isNotEmpty) {
          final bytes = base64Decode(b64);
          if (mounted) setState(() => _avatarBytes = bytes);
        }
      } else {
        final path = prefs.getString(key);
        if (path != null && await File(path).exists()) {
          if (mounted) setState(() => _avatarPath = path);
        }
      }
    } catch (e) {
      debugPrint('Gagal memuat foto profil lokal: $e');
    }
  }

  // ── Tampilkan pilihan sumber gambar (Kamera / Galeri) ──
  Future<void> _showPilihSumberAvatar() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: Colors.white,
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
              const Text(
                'Ganti foto profil?',
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 8),
              ListTile(
                leading: const Icon(
                  Icons.photo_library_rounded,
                  color: AppColors.primaryLight,
                ),
                title: const Text(
                  'Pilih dari Galeri',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDark,
                  ),
                ),
                onTap: () => Navigator.pop(ctx, ImageSource.gallery),
              ),
              ListTile(
                leading: const Icon(
                  Icons.camera_alt_rounded,
                  color: AppColors.teal,
                ),
                title: const Text(
                  'Ambil dari Kamera',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textDark,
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
    await _pilihDanSimpanAvatar(source);
  }

  // ── Pilih gambar & simpan secara lokal, dengan jalur berbeda per platform ──
  // Web      : baca sebagai bytes, simpan base64 di SharedPreferences,
  //            lalu tampilkan lewat Image.memory.
  // Mobile/  : salin file ke folder dokumen aplikasi, simpan PATH-nya
  // Desktop    di SharedPreferences, tampilkan lewat Image.file.
  Future<void> _pilihDanSimpanAvatar(ImageSource source) async {
    try {
      final key = _avatarPrefKey;
      if (key == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Silakan login ulang untuk mengganti foto profil'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
        return;
      }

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
        await prefs.setString(key, base64Encode(bytes));

        if (mounted) {
          setState(() {
            _avatarBytes = bytes;
            _avatarPath = null;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Foto profil berhasil diperbarui'),
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
        return;
      }

      final dir = await getApplicationDocumentsDirectory();
      final ext = picked.path.split('.').last;
      // Nama file tetap (bukan berdasar timestamp) supaya path lama
      // otomatis tertimpa & tidak menumpuk file foto lama di storage.
      final newPath = '${dir.path}/avatar_siswa.$ext';

      final savedFile = await File(picked.path).copy(newPath);

      await prefs.setString(key, savedFile.path);

      if (mounted) {
        setState(() {
          _avatarPath = savedFile.path;
          _avatarBytes = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Foto profil berhasil diperbarui'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      debugPrint('Gagal menyimpan foto profil: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Gagal memperbarui foto profil, coba lagi'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  // ── SUB BANNER: tambah onTap untuk navigasi halaman ──
  List<_SubBannerData> get _subBanners => [
    _SubBannerData(
      title: 'Belajar Coding',
      subtitle: 'Kuasai logika pemrograman dari nol',
      buttonText: 'Mulai Belajar',
      icon: Icons.code_rounded,
      gradientColors: const [Color(0xFF0F2460), Color(0xFF1D4ED8)],
      onTap: () => _push(const MateriSiswaPage()),
    ),
    _SubBannerData(
      title: 'Evaluasi',
      subtitle: 'Uji kemampuan dengan soal-soal terbaru',
      buttonText: 'Mulai Evaluasi',
      icon: Icons.assignment_rounded,
      gradientColors: const [Color(0xFF3B0764), Color(0xFF7C3AED)],
      onTap: () => _push(const MenuEvaluasiPage()),
    ),
    _SubBannerData(
      title: 'Tonton Video',
      subtitle: 'Belajar lebih mudah lewat video',
      buttonText: 'Tonton Sekarang',
      icon: Icons.play_circle_fill_rounded,
      gradientColors: const [Color(0xFF7F1D1D), Color(0xFFDC2626)],
      onTap: () => _push(const VideoPage()),
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadUserName();
    _loadLocalAvatar();
    _timer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted) return;
      final next = (_bannerIndex + 1) % _subBanners.length;
      _pageCtrl.animateToPage(
        next,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  List<_MenuData> get _menus => [
    _MenuData(
      title: 'Materi',
      icon: Icons.menu_book_rounded,
      bgIcon: Icons.layers_rounded,
      color: AppColors.purple,
      bg: AppColors.purpleBg,
      gradientColors: const [Color(0xFF4C1D95), Color(0xFF7C3AED)],
      onTap: () => _push(const MateriSiswaPage()),
    ),
    _MenuData(
      title: 'Video',
      icon: Icons.play_circle_fill_rounded,
      bgIcon: Icons.videocam_rounded,
      color: AppColors.red,
      bg: AppColors.redBg,
      gradientColors: const [Color(0xFF7F1D1D), Color(0xFFDC2626)],
      onTap: () => _push(const VideoPage()),
    ),
    _MenuData(
      title: 'Evaluasi',
      icon: Icons.assignment_rounded,
      bgIcon: Icons.quiz_rounded,
      color: AppColors.amber,
      bg: AppColors.amberBg,
      gradientColors: const [Color(0xFF78350F), Color(0xFFF59E0B)],
      onTap: () => _push(const MenuEvaluasiPage()),
    ),
    _MenuData(
      title: 'Petunjuk',
      icon: Icons.help_rounded,
      bgIcon: Icons.explore_rounded,
      color: AppColors.teal,
      bg: AppColors.tealBg,
      gradientColors: const [Color(0xFF134E4A), Color(0xFF0D9488)],
      onTap: () => _push(const PetunjukPage()),
    ),
  ];

  void _push(Widget page) {
    Navigator.push(
      context,
      PageRouteBuilder(
        pageBuilder: (_, _, _) => page,
        transitionsBuilder: (_, animation, _, child) =>
            FadeTransition(opacity: animation, child: child),
        transitionDuration: const Duration(milliseconds: 260),
      ),
    );
  }

  void _logout() {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: const BoxDecoration(
                  color: AppColors.redBg,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.logout_rounded,
                  color: AppColors.red,
                  size: 32,
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Keluar dari akun?',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Progres belajarmu tersimpan otomatis.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: AppColors.textLight),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(ctx),
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: AppColors.surfaceBlue),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      child: const Text(
                        'Batal',
                        style: TextStyle(color: AppColors.textMid),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.red,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        elevation: 0,
                      ),
                      onPressed: () {
                        Navigator.pop(ctx);
                        Navigator.pushAndRemoveUntil(
                          context,
                          MaterialPageRoute(
                            builder: (_) => const _LoginPlaceholder(),
                          ),
                          (route) => false,
                        );
                      },
                      child: const Text(
                        'Keluar',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final isTablet = screenWidth > 800;
    final aspectRatio = screenWidth > 400 ? 1.42 : 1.05;

    return Scaffold(
      backgroundColor: AppColors.pageBg,
      body: CustomScrollView(
        controller: _scrollCtrl,
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(child: _buildHeader()),
          SliverToBoxAdapter(child: _buildSubBannerSection()),
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 8),
              child: Row(
                children: [
                  _SectionBar(),
                  SizedBox(width: 10),
                  Text(
                    'Menu Pembelajaran',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: AppColors.textDark,
                      letterSpacing: 0.1,
                    ),
                  ),
                ],
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            sliver: SliverGrid(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: isTablet ? 3 : 2,
                crossAxisSpacing: 14,
                mainAxisSpacing: 14,
                childAspectRatio: aspectRatio,
              ),
              delegate: SliverChildBuilderDelegate(
                (_, i) => _MenuGridCard(
                  data: _menus[i],
                  index: i,
                  replayTick: widget.replayTick,
                ),
                childCount: _menus.length,
              ),
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 140)),
        ],
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color(0xFF060E2B),
            Color(0xFF0F2460),
            Color(0xFF1A3578),
            Color(0xFF1D4ED8),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          stops: [0.0, 0.3, 0.65, 1.0],
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(32),
          bottomRight: Radius.circular(32),
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(child: _AnimatedWaveBackground()),
          const Positioned(
            top: 4,
            right: 16,
            child: _FloatingBookDecoration(
              size: 60,
              opacity: 0.30,
              color: AppColors.waveCyan,
            ),
          ),
          const Positioned(
            top: 66,
            left: 20,
            child: _FloatingBookDecoration(
              size: 44,
              opacity: 0.24,
              phaseOffset: pi / 2,
              color: AppColors.wavePurple,
            ),
          ),
          const Positioned(
            top: 96,
            right: 100,
            child: _FloatingBookDecoration(
              size: 36,
              opacity: 0.22,
              phaseOffset: pi,
              color: AppColors.wavePink,
            ),
          ),
          const Positioned(
            top: 2,
            right: 66,
            child: _FloatingSparkle(color: AppColors.waveCyan, size: 9),
          ),
          const Positioned(
            top: 40,
            right: 6,
            child: _FloatingSparkle(color: AppColors.wavePink, size: 8),
          ),
          const Positioned(
            top: 110,
            left: 70,
            child: _FloatingSparkle(color: AppColors.wavePurple, size: 7),
          ),
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
              child: _AnimatedHeaderContent(
                userName: _userName,
                // ── dikirim ke header: inisial nama user (bukan 'D' hardcode) ──
                avatarInitial: _avatarInitial,
                greeting: _getGreeting(),
                onLogout: _logout,
                replayTick: widget.replayTick,
                // ── BARU: data foto profil lokal & handler ganti foto ──
                avatarPath: _avatarPath,
                avatarBytes: _avatarBytes,
                onEditAvatar: _showPilihSumberAvatar,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSubBannerSection() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
      child: Column(
        children: [
          SizedBox(
            height: _kSubBannerHeight,
            child: PageView.builder(
              controller: _pageCtrl,
              itemCount: _subBanners.length,
              onPageChanged: (i) => setState(() => _bannerIndex = i),
              itemBuilder: (_, i) => Padding(
                padding: const EdgeInsets.only(right: 8),
                child: GestureDetector(
                  onTap: _subBanners[i].onTap,
                  child: _SubBannerCard(data: _subBanners[i]),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(
              _subBanners.length,
              (i) => AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: _bannerIndex == i ? 14 : 5,
                height: 5,
                decoration: BoxDecoration(
                  color: _bannerIndex == i
                      ? AppColors.primary
                      : AppColors.primary.withValues(alpha: 0.20),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── FIX OVERFLOW: tinggi dinaikkan dari 108 -> 118 karena konten
//    (ikon 62px + 2 baris teks + padding vertikal) sedikit melebihi
//    108px, menyebabkan "BOTTOM OVERFLOWED BY 4.5 PIXELS" di runtime ──
const double _kSpotlightHeight = 118;
const double _kSubBannerHeight = 108;

// ═══════════════════════════════════════════════════════════════
//  ANIMATED WAVE BACKGROUND
// ═══════════════════════════════════════════════════════════════
class _AnimatedWaveBackground extends StatefulWidget {
  @override
  State<_AnimatedWaveBackground> createState() =>
      _AnimatedWaveBackgroundState();
}

class _AnimatedWaveBackgroundState extends State<_AnimatedWaveBackground>
    with SingleTickerProviderStateMixin {
  late AnimationController _waveCtrl;
  @override
  void initState() {
    super.initState();
    _waveCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    )..repeat();
  }

  @override
  void dispose() {
    _waveCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _waveCtrl,
    builder: (_, child) => CustomPaint(
      painter: _WavePainter(waveOffset: _waveCtrl.value),
      child: const SizedBox.expand(),
    ),
  );
}

// ═══════════════════════════════════════════════════════════════
//  FLOATING BOOK DECORATION
// ═══════════════════════════════════════════════════════════════
class _FloatingBookDecoration extends StatefulWidget {
  final double size;
  final double opacity;
  final double phaseOffset;
  final Color color;

  const _FloatingBookDecoration({
    this.size = 34,
    this.opacity = 0.22,
    this.phaseOffset = 0,
    this.color = Colors.white,
  });

  @override
  State<_FloatingBookDecoration> createState() =>
      _FloatingBookDecorationState();
}

class _FloatingBookDecorationState extends State<_FloatingBookDecoration>
    with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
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
      builder: (_, child) {
        final t = _ctrl.value * 2 * pi + widget.phaseOffset;
        final bobY = sin(t) * 10;
        final rotate = sin(t * 0.7) * 0.20;
        final scale = 1.0 + sin(t * 1.3) * 0.08;
        return Transform.translate(
          offset: Offset(0, bobY),
          child: Transform.rotate(
            angle: rotate,
            child: Transform.scale(scale: scale, child: child),
          ),
        );
      },
      child: Icon(
        Icons.menu_book_rounded,
        size: widget.size,
        color: widget.color.withValues(alpha: widget.opacity),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
//  FLOATING SPARKLE
// ═══════════════════════════════════════════════════════════════
class _FloatingSparkle extends StatefulWidget {
  final Color color;
  final double size;
  const _FloatingSparkle({this.color = Colors.white, this.size = 9});

  @override
  State<_FloatingSparkle> createState() => _FloatingSparkleState();
}

class _FloatingSparkleState extends State<_FloatingSparkle>
    with SingleTickerProviderStateMixin {
  static const Duration _period = Duration(milliseconds: 1600);

  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: _period)
      ..repeat(reverse: true);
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
      builder: (_, child) {
        final v = Curves.easeInOut.transform(_ctrl.value);
        return Opacity(
          opacity: 0.35 + v * 0.6,
          child: Transform.scale(scale: 0.6 + v * 0.6, child: child),
        );
      },
      child: Container(
        width: widget.size,
        height: widget.size,
        decoration: BoxDecoration(
          color: widget.color,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: widget.color.withValues(alpha: 0.6),
              blurRadius: 6,
              spreadRadius: 1,
            ),
          ],
        ),
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
//  SECTION BAR
// ═══════════════════════════════════════════════════════════════
class _SectionBar extends StatelessWidget {
  const _SectionBar();
  @override
  Widget build(BuildContext context) {
    return Container(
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
    );
  }
}

// ═══════════════════════════════════════════════════════════════
//  AVATAR WIDGET
//  ── PERUBAHAN: sekarang mendukung foto profil (bytes untuk web,
//     path file untuk mobile/desktop) mengikuti pola _StampBadge di
//     Dashboard Guru. Jika tidak ada foto tersimpan, fallback ke
//     inisial huruf seperti sebelumnya. Jika `onTap` diberikan,
//     muncul badge kecil ikon pensil di pojok sebagai penanda bahwa
//     avatar bisa diedit. ──
// ═══════════════════════════════════════════════════════════════
class _AvatarWidget extends StatelessWidget {
  final String letter;
  final double size;
  final String? avatarPath;
  final Uint8List? avatarBytes;
  final VoidCallback? onTap;

  const _AvatarWidget({
    required this.letter,
    this.size = 40,
    this.avatarPath,
    this.avatarBytes,
    this.onTap,
  });

  Widget _letterFallback() => Text(
    letter,
    style: TextStyle(
      color: Colors.white,
      fontWeight: FontWeight.w900,
      fontSize: size * 0.45,
    ),
  );

  @override
  Widget build(BuildContext context) {
    final hasBytes = avatarBytes != null && avatarBytes!.isNotEmpty;
    final hasPath = !hasBytes && avatarPath != null && avatarPath!.isNotEmpty;

    Widget content;
    if (hasBytes) {
      content = Image.memory(
        avatarBytes!,
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Center(child: _letterFallback()),
      );
    } else if (hasPath) {
      content = Image.file(
        File(avatarPath!),
        width: size,
        height: size,
        fit: BoxFit.cover,
        // Jika file rusak/terhapus dari luar aplikasi, tetap fallback
        // ke inisial huruf.
        errorBuilder: (_, _, _) => Center(child: _letterFallback()),
      );
    } else {
      content = Center(child: _letterFallback());
    }

    return GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            width: size,
            height: size,
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF60A5FA), Color(0xFF38BDF8)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF3B82F6).withValues(alpha: 0.35),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            alignment: Alignment.center,
            child: content,
          ),
          // ── indikator kecil "bisa diedit", muncul hanya jika fitur
          //    ganti foto diaktifkan (onTap != null) ──
          if (onTap != null)
            Positioned(
              bottom: -3,
              right: -3,
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: const BoxDecoration(
                  color: AppColors.electric,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.edit_rounded,
                  size: 9,
                  color: Colors.white,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
//  ROTATING MOTIVATION TEXT
//  ── BARU: menampilkan beberapa kalimat motivasi secara bergantian,
//     dengan transisi fade out -> ganti teks -> fade in, berulang
//     terus selama widget ini hidup di layar. ──
// ═══════════════════════════════════════════════════════════════
class _RotatingMotivationText extends StatefulWidget {
  final List<String> messages;

  const _RotatingMotivationText({required this.messages});

  @override
  State<_RotatingMotivationText> createState() =>
      _RotatingMotivationTextState();
}

class _RotatingMotivationTextState extends State<_RotatingMotivationText>
    with SingleTickerProviderStateMixin {
  // ── durasi tampil per kalimat & durasi fade, hardcode di sini
  //    karena tidak ada kebutuhan mengubahnya per pemanggilan ──
  static const Duration _displayDuration = Duration(seconds: 4);
  static const Duration _fadeDuration = Duration(milliseconds: 450);

  late AnimationController _fadeCtrl;
  late Animation<double> _fadeAnim;
  Timer? _timer;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _fadeCtrl = AnimationController(vsync: this, duration: _fadeDuration);
    _fadeAnim = CurvedAnimation(parent: _fadeCtrl, curve: Curves.easeInOut);
    _fadeCtrl.forward();
    _scheduleNext();
  }

  void _scheduleNext() {
    if (widget.messages.length <= 1) return; // tidak perlu rotasi
    _timer = Timer(_displayDuration, _goToNextMessage);
  }

  Future<void> _goToNextMessage() async {
    if (!mounted) return;
    await _fadeCtrl.reverse(); // fade out teks lama
    if (!mounted) return;
    setState(() {
      _index = (_index + 1) % widget.messages.length;
    });
    await _fadeCtrl.forward(); // fade in teks baru
    _scheduleNext();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _fadeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fadeAnim,
      child: Text(
        widget.messages[_index],
        style: const TextStyle(color: Colors.white70, fontSize: 14),
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
//  ANIMATED HEADER CONTENT
// ═══════════════════════════════════════════════════════════════
class _AnimatedHeaderContent extends StatefulWidget {
  final String userName;
  // ── PERUBAHAN: menerima inisial avatar dari BerandaPage
  //    (huruf pertama nama user login), bukan hardcode 'D' ──
  final String avatarInitial;
  final String greeting;
  final VoidCallback onLogout;
  final ValueNotifier<int> replayTick;
  // ── BARU: data foto profil lokal & handler untuk ganti foto ──
  final String? avatarPath;
  final Uint8List? avatarBytes;
  final VoidCallback onEditAvatar;

  const _AnimatedHeaderContent({
    required this.userName,
    required this.avatarInitial,
    required this.greeting,
    required this.onLogout,
    required this.replayTick,
    required this.avatarPath,
    required this.avatarBytes,
    required this.onEditAvatar,
  });

  @override
  State<_AnimatedHeaderContent> createState() => _AnimatedHeaderContentState();
}

class _AnimatedHeaderContentState extends State<_AnimatedHeaderContent>
    with TickerProviderStateMixin {
  late AnimationController _entranceCtrl;
  late Animation<double> _avatarFade;
  late Animation<double> _avatarScale;
  late Animation<double> _greetingFade;
  late Animation<Offset> _greetingSlide;
  late Animation<double> _spotlightFade;
  late Animation<Offset> _spotlightSlide;

  late AnimationController _breatheCtrl;
  late Animation<double> _breatheScale;

  late AnimationController _spotlightPulseCtrl;
  late Animation<double> _spotlightPulse;

  bool _logoutPressed = false;

  @override
  void initState() {
    super.initState();

    _entranceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 750),
    );

    _avatarFade = CurvedAnimation(
      parent: _entranceCtrl,
      curve: const Interval(0.0, 0.55, curve: Curves.easeOut),
    );
    _avatarScale = Tween<double>(begin: 0.4, end: 1.0).animate(
      CurvedAnimation(
        parent: _entranceCtrl,
        curve: const Interval(0.0, 0.55, curve: Curves.easeOutBack),
      ),
    );

    _greetingFade = CurvedAnimation(
      parent: _entranceCtrl,
      curve: const Interval(0.15, 0.70, curve: Curves.easeOut),
    );
    _greetingSlide =
        Tween<Offset>(begin: const Offset(-0.25, 0), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _entranceCtrl,
            curve: const Interval(0.15, 0.70, curve: Curves.easeOutCubic),
          ),
        );

    _spotlightFade = CurvedAnimation(
      parent: _entranceCtrl,
      curve: const Interval(0.35, 1.0, curve: Curves.easeOut),
    );
    _spotlightSlide =
        Tween<Offset>(begin: const Offset(0, 0.35), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _entranceCtrl,
            curve: const Interval(0.35, 1.0, curve: Curves.easeOutBack),
          ),
        );

    _breatheCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);
    _breatheScale = Tween<double>(
      begin: 1.0,
      end: 1.06,
    ).animate(CurvedAnimation(parent: _breatheCtrl, curve: Curves.easeInOut));

    _spotlightPulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2000),
    )..repeat(reverse: true);
    _spotlightPulse = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _spotlightPulseCtrl, curve: Curves.easeInOut),
    );

    _entranceCtrl.forward();
    widget.replayTick.addListener(_onReplayTriggered);
  }

  void _onReplayTriggered() {
    if (!mounted) return;
    _entranceCtrl.forward(from: 0);
  }

  @override
  void dispose() {
    widget.replayTick.removeListener(_onReplayTriggered);
    _entranceCtrl.dispose();
    _breatheCtrl.dispose();
    _spotlightPulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            // ── AVATAR: entrance scale+fade + breathing pulse.
            //    PERUBAHAN: sekarang bisa di-tap untuk mengganti foto
            //    profil (galeri/kamera), tersimpan lokal per akun,
            //    mengikuti logika yang sama seperti logo sekolah di
            //    Dashboard Guru. ──
            FadeTransition(
              opacity: _avatarFade,
              child: ScaleTransition(
                scale: _avatarScale,
                child: AnimatedBuilder(
                  animation: _breatheScale,
                  builder: (_, child) =>
                      Transform.scale(scale: _breatheScale.value, child: child),
                  child: _AvatarWidget(
                    letter: widget.avatarInitial,
                    size: 44,
                    avatarPath: widget.avatarPath,
                    avatarBytes: widget.avatarBytes,
                    onTap: widget.onEditAvatar,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: FadeTransition(
                opacity: _greetingFade,
                child: SlideTransition(
                  position: _greetingSlide,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.greeting,
                        style: const TextStyle(
                          color: Colors.white60,
                          fontSize: 10,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        'Halo, ${widget.userName}! 👋',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 20,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(width: 4),
            FadeTransition(
              opacity: _greetingFade,
              child: GestureDetector(
                onTapDown: (_) {
                  setState(() => _logoutPressed = true);
                  HapticFeedback.lightImpact();
                },
                onTapUp: (_) {
                  setState(() => _logoutPressed = false);
                  widget.onLogout();
                },
                onTapCancel: () => setState(() => _logoutPressed = false),
                child: AnimatedScale(
                  scale: _logoutPressed ? 0.88 : 1.0,
                  duration: const Duration(milliseconds: 120),
                  curve: Curves.easeOut,
                  child: Tooltip(
                    message: 'Keluar',
                    child: Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.20),
                        ),
                      ),
                      child: const Icon(
                        Icons.logout_rounded,
                        color: Colors.white,
                        size: 19,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        FadeTransition(
          opacity: _spotlightFade,
          child: SlideTransition(
            position: _spotlightSlide,
            child: AnimatedBuilder(
              animation: _spotlightPulse,
              builder: (_, child) {
                final t = _spotlightPulse.value;
                final borderAlpha = 0.30 + (t * 0.25);
                final glowAlpha = 0.12 + (t * 0.20);
                return Container(
                  width: double.infinity,
                  height: _kSpotlightHeight,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: borderAlpha),
                      width: 0.8,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.electric.withValues(alpha: glowAlpha),
                        blurRadius: 18,
                        spreadRadius: 1,
                      ),
                      BoxShadow(
                        color: AppColors.wavePurple.withValues(
                          alpha: glowAlpha * 0.6,
                        ),
                        blurRadius: 26,
                        spreadRadius: 0,
                      ),
                    ],
                  ),
                  child: child,
                );
              },
              child: Row(
                children: [
                  const _RotatingGlowIcon(size: 62),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          'Siap belajar Koding hari ini?',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 18,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 3),
                        // ── PERUBAHAN: subtitle sekarang bergantian antar
                        //    3 kalimat motivasi, muncul dengan fade in/out ──
                        const _RotatingMotivationText(
                          messages: [
                            'Konsistensi adalah kunci kesuksesan belajarmu! 💪',
                            'Sedikit demi sedikit, ilmu pun jadi bukit! 📚',
                            'Jangan takut salah, itu bagian dari belajar! 🚀',
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}

// ═══════════════════════════════════════════════════════════════
//  SUB BANNER DATA & CARD
// ═══════════════════════════════════════════════════════════════
class _SubBannerData {
  final String title, subtitle, buttonText;
  final IconData icon;
  final List<Color> gradientColors;
  final VoidCallback onTap;

  const _SubBannerData({
    required this.title,
    required this.subtitle,
    required this.buttonText,
    required this.icon,
    required this.gradientColors,
    required this.onTap,
  });
}

class _SubBannerCard extends StatelessWidget {
  final _SubBannerData data;
  const _SubBannerCard({required this.data});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: data.gradientColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: data.gradientColors.last.withValues(alpha: 0.20),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  data.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  data.subtitle,
                  style: const TextStyle(color: Colors.white70, fontSize: 12.5),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 11,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.20),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.30),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        data.buttonText,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(width: 3),
                      const Icon(
                        Icons.arrow_forward_rounded,
                        size: 12,
                        color: Colors.white,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.08),
                  shape: BoxShape.circle,
                ),
              ),
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.15),
                  shape: BoxShape.circle,
                ),
                child: Icon(data.icon, color: Colors.white, size: 16),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ═══════════════════════════════════════════════════════════════
//  MENU DATA
// ═══════════════════════════════════════════════════════════════
class _MenuData {
  final String title;
  final IconData icon, bgIcon;
  final Color color, bg;
  final List<Color> gradientColors;
  final VoidCallback onTap;
  const _MenuData({
    required this.title,
    required this.icon,
    required this.bgIcon,
    required this.color,
    required this.bg,
    required this.gradientColors,
    required this.onTap,
  });
}

// ═══════════════════════════════════════════════════════════════
//  GRID MENU CARD
// ═══════════════════════════════════════════════════════════════
class _MenuGridCard extends StatefulWidget {
  final _MenuData data;
  final int index;
  final ValueNotifier<int> replayTick;
  const _MenuGridCard({
    required this.data,
    required this.index,
    required this.replayTick,
  });
  @override
  State<_MenuGridCard> createState() => _MenuGridCardState();
}

class _MenuGridCardState extends State<_MenuGridCard>
    with TickerProviderStateMixin {
  late AnimationController _entranceCtrl;
  late Animation<double> _entranceFade;
  late Animation<double> _entranceScale;
  late AnimationController _particleCtrl;
  final List<_Particle> _particles = [];
  final Random _rng = Random();
  bool _pressed = false;

  @override
  void initState() {
    super.initState();
    _entranceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );
    _entranceFade = CurvedAnimation(
      parent: _entranceCtrl,
      curve: Curves.easeOut,
    );
    _entranceScale = Tween<double>(begin: 0.6, end: 1.0).animate(
      CurvedAnimation(parent: _entranceCtrl, curve: Curves.easeOutBack),
    );
    _particleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    for (int i = 0; i < 6; i++) {
      _particles.add(_Particle(rng: _rng));
    }
    _playEntrance();
    widget.replayTick.addListener(_onReplayTriggered);
  }

  void _onReplayTriggered() {
    if (!mounted) return;
    _entranceCtrl.value = 0;
    _playEntrance();
  }

  void _playEntrance() {
    Future.delayed(Duration(milliseconds: 60 + widget.index * 70), () {
      if (mounted) _entranceCtrl.forward(from: 0);
    });
  }

  @override
  void dispose() {
    widget.replayTick.removeListener(_onReplayTriggered);
    _entranceCtrl.dispose();
    _particleCtrl.dispose();
    super.dispose();
  }

  void _onTapDown(TapDownDetails details) {
    setState(() => _pressed = true);
    HapticFeedback.lightImpact();
  }

  void _onTapUp(TapUpDetails details) {
    setState(() => _pressed = false);
    _particleCtrl.forward(from: 0);
    Future.delayed(const Duration(milliseconds: 100), () {
      widget.data.onTap();
    });
  }

  void _onTapCancel() => setState(() => _pressed = false);

  @override
  Widget build(BuildContext context) {
    final d = widget.data;
    return Semantics(
      label: 'Menu ${d.title}',
      child: FadeTransition(
        opacity: _entranceFade,
        child: ScaleTransition(
          scale: _entranceScale,
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(18),
            child: InkWell(
              onTap: d.onTap,
              borderRadius: BorderRadius.circular(18),
              splashColor: d.color.withValues(alpha: 0.15),
              highlightColor: d.color.withValues(alpha: 0.08),
              onTapDown: _onTapDown,
              onTapUp: _onTapUp,
              onTapCancel: _onTapCancel,
              child: AnimatedScale(
                scale: _pressed ? 0.94 : 1.0,
                duration: const Duration(milliseconds: 150),
                curve: Curves.easeOut,
                child: Stack(
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 150),
                      curve: Curves.easeOut,
                      decoration: BoxDecoration(
                        color: d.bg,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: d.color.withValues(alpha: 0.2),
                          width: 0.8,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: d.color.withValues(
                              alpha: _pressed ? 0.20 : 0.06,
                            ),
                            blurRadius: _pressed ? 8 : 12,
                            offset: Offset(0, _pressed ? 1 : 4),
                          ),
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.04),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Stack(
                            alignment: Alignment.center,
                            children: [
                              Positioned(
                                right: -2,
                                bottom: -2,
                                child: Icon(
                                  d.bgIcon,
                                  color: d.gradientColors.last.withValues(
                                    alpha: 0.15,
                                  ),
                                  size: 44,
                                ),
                              ),
                              Container(
                                width: 64,
                                height: 64,
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: d.gradientColors,
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                  borderRadius: BorderRadius.circular(18),
                                  boxShadow: [
                                    BoxShadow(
                                      color: d.color.withValues(alpha: 0.28),
                                      blurRadius: 10,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: Icon(
                                  d.icon,
                                  color: Colors.white,
                                  size: 34,
                                ),
                              ),
                            ],
                          ),
                          const Spacer(),
                          Text(
                            d.title,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textDark,
                              letterSpacing: 0.1,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 6),
                          Align(
                            alignment: Alignment.bottomRight,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  colors: [
                                    d.color,
                                    d.color.withValues(alpha: 0.8),
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                borderRadius: BorderRadius.circular(9),
                                boxShadow: [
                                  BoxShadow(
                                    color: d.color.withValues(alpha: 0.3),
                                    blurRadius: 5,
                                    offset: const Offset(0, 2),
                                  ),
                                ],
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    'Buka',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 8,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  SizedBox(width: 2),
                                  Icon(
                                    Icons.arrow_forward_rounded,
                                    color: Colors.white,
                                    size: 9,
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Positioned.fill(
                      child: AnimatedBuilder(
                        animation: _particleCtrl,
                        builder: (_, child) => CustomPaint(
                          painter: _ParticleBurstPainter(
                            particles: _particles,
                            progress: _particleCtrl.value,
                            color: d.color,
                          ),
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

// ═══════════════════════════════════════════════════════════════
//  PARTICLE MODEL + BURST PAINTER
// ═══════════════════════════════════════════════════════════════
class _Particle {
  late double angle, speed, radius, opacity;
  _Particle({required Random rng}) {
    angle = rng.nextDouble() * 2 * pi;
    speed = rng.nextDouble() * 55 + 25;
    radius = rng.nextDouble() * 3 + 1.5;
    opacity = rng.nextDouble() * 0.6 + 0.4;
  }
}

class _ParticleBurstPainter extends CustomPainter {
  final List<_Particle> particles;
  final double progress;
  final Color color;
  _ParticleBurstPainter({
    required this.particles,
    required this.progress,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || progress >= 1) return;
    final center = Offset(size.width / 2, size.height / 2);
    final ease = Curves.easeOut.transform(progress);
    final fade = 1.0 - Curves.easeIn.transform(progress);
    for (final p in particles) {
      final dist = p.speed * ease;
      final dx = center.dx + cos(p.angle) * dist;
      final dy = center.dy + sin(p.angle) * dist;
      final alpha = p.opacity * fade;
      if (alpha < 0.02) continue;
      canvas.drawCircle(
        Offset(dx, dy),
        p.radius * 2.2,
        Paint()
          ..color = color.withValues(alpha: alpha * 0.25)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
      );
      canvas.drawCircle(
        Offset(dx, dy),
        p.radius,
        Paint()..color = color.withValues(alpha: alpha),
      );
    }
  }

  @override
  bool shouldRepaint(_ParticleBurstPainter old) => old.progress != progress;
}

// ═══════════════════════════════════════════════════════════════
//  LOGIN PLACEHOLDER
// ═══════════════════════════════════════════════════════════════
class _LoginPlaceholder extends StatelessWidget {
  const _LoginPlaceholder();

  @override
  Widget build(BuildContext context) {
    return const LoginPage();
  }
}
