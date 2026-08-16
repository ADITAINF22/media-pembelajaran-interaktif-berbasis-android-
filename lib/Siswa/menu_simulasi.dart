import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

// Import 4 halaman dari file terpisah (letakkan di folder lib/pages/)
import 'package:media_pembelajaran/Siswa/simulasi/aritmatika_logika_page.dart';
import 'package:media_pembelajaran/Siswa/simulasi/tipe_data_page.dart';
import 'package:media_pembelajaran/Siswa/simulasi/kontrol_program_page.dart';
import 'package:media_pembelajaran/Siswa/simulasi/program_sederhana_page.dart';
import 'package:media_pembelajaran/Siswa/simulasi/simulasi_sendiri.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Simulasi Belajar Python',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.indigo,
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF3F5FB),
      ),
      home: const MenuSimulasi(),
    );
  }
}

// ==========================================================
// WARNA UTAMA
// - kHeaderGradient sekarang punya 4 titik warna: masih dalam
//   keluarga navy/dark-blue, tapi ditambah sentuhan indigo-ungu
//   di tengah supaya tidak terasa flat / monoton.
// - kHeaderAccentGlow: warna-warna untuk blob cahaya dekoratif
//   di background header (efek depth, bukan sekadar gradient rata).
// - kCardGradient TIDAK diubah (tetap seperti semula, dipakai
//   sebagai warna default untuk kartu menu).
// - kMaroonGradient & kDarkGreenGradient: warna khusus untuk
//   kartu "Aritmatika & Logika" dan "Perulangan & Percabangan".
// ==========================================================
const List<Color> kHeaderGradient = [
  Color(0xFF060B2E), // navy sangat gelap (pojok kiri atas)
  Color(0xFF17227A), // biru tua
  Color(0xFF3A2E9C), // indigo-ungu (variasi, titik tengah)
  Color(0xFF2148E0), // biru terang (pojok kanan bawah)
];

const Color kHeaderGlowA = Color(0xFF6D5BFF); // ungu-biru lembut
const Color kHeaderGlowB = Color(0xFF38BDF8); // cyan terang

const List<Color> kCardGradient = [Color(0xFF122478), Color(0xFF1D3FD6)];

// Warna khusus untuk kartu tertentu
const List<Color> kMaroonGradient = [Color(0xFF4A0E0E), Color(0xFF8C1A1A)];
const List<Color> kDarkGreenGradient = [Color(0xFF0B3D1E), Color(0xFF14602E)];

// ==========================================================
// DATA MENU (judul, ikon, tujuan halaman, warna kartu)
// ==========================================================
class _MenuItem {
  final IconData icon;
  final String title;
  final String subtitle;
  final Widget destination;
  final List<Color> colorGradient;

  const _MenuItem({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.destination,
    this.colorGradient = kCardGradient, // default biru
  });
}

// ==========================================================
// HALAMAN UTAMA - MENU SIMULASI
// ==========================================================
class MenuSimulasi extends StatelessWidget {
  const MenuSimulasi({super.key});

  @override
  Widget build(BuildContext context) {
    final List<_MenuItem> menuItems = [
      _MenuItem(
        icon: Icons.data_object_rounded,
        title: 'Tipe Data, Variabel,\nKonstanta & Operator',
        subtitle: 'Simulasi Koding 1',
        destination: const TipeDataPage(),
      ),
      _MenuItem(
        icon: Icons.calculate_rounded,
        title: 'Operasi Aritmatika\n& Logika',
        subtitle: 'Simulasi Koding 2',
        destination: const AritmatikaLogikaPage(),
        colorGradient: kMaroonGradient, // <-- merah maroon
      ),
      _MenuItem(
        icon: Icons.repeat_rounded,
        title: 'Struktur Kontrol\nPerulangan & Percabangan',
        subtitle: 'Simulasi Koding 3',
        destination: const KontrolProgramPage(),
        colorGradient: kDarkGreenGradient, // <-- hijau tua
      ),
      _MenuItem(
        icon: Icons.terminal_rounded,
        title: 'Program Sederhana Python',
        subtitle: 'Simulasi Koding 4',
        destination: const ProgramSederhanaPage(),
      ),
      _MenuItem(
        icon: Icons.terminal_rounded,
        title: 'Simulasi Tanpa Soal (Koding Sendiri)',
        subtitle: 'Simulasi Koding 5',
        destination: const PythonPlaygroundPage(),
      ),
    ];

    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            const _HeaderSection(namaUser: 'Asep'),
            const SizedBox(height: 20),
            _HeroCard(totalMateri: menuItems.length),
            const SizedBox(height: 24),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                'Daftar Simulasi',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey.shade800,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: [
                  for (int i = 0; i < menuItems.length; i++) ...[
                    _MenuTile(item: menuItems[i], index: i),
                    const SizedBox(height: 14),
                  ],
                ],
              ),
            ),
            // Extra bottom padding supaya tidak tertutup navigation bar
            // sistem / gesture bar pada HP tanpa tombol fisik.
            SizedBox(height: 20 + MediaQuery.of(context).padding.bottom),
          ],
        ),
      ),
    );
  }
}

// ==========================================================
// BAGIAN HEADER (Beranda / Materi + judul + badge)
// -> Perubahan pada bagian ini:
//    - Gradient sekarang 4 warna (lebih variatif, ada sentuhan
//      indigo-ungu di tengah, bukan cuma gradasi navy->biru).
//    - Ditambahkan blob cahaya (radial glow) di background untuk
//      efek depth, sehingga tidak terasa flat.
//    - Sapaan personal memakai `namaUser` yang sebelumnya tidak
//      terpakai sama sekali.
//    - Dot dekoratif mengambang + berkedip tetap dipertahankan.
// ==========================================================
class _HeaderSection extends StatefulWidget {
  final String namaUser;
  const _HeaderSection({required this.namaUser});

  @override
  State<_HeaderSection> createState() => _HeaderSectionState();
}

class _HeaderSectionState extends State<_HeaderSection>
    with SingleTickerProviderStateMixin {
  late final AnimationController _dotController;

  @override
  void initState() {
    super.initState();
    _dotController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _dotController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: const BorderRadius.only(
        bottomLeft: Radius.circular(32),
        bottomRight: Radius.circular(32),
      ),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 34),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: kHeaderGradient,
            stops: [0.0, 0.4, 0.7, 1.0],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF1B2E8C).withValues(alpha: 0.4),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // Blob cahaya dekoratif (radial glow) supaya gradient
            // tidak terasa flat/rata. Diletakkan di belakang konten.
            Positioned(
              top: -40,
              left: -30,
              child: Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      kHeaderGlowA.withValues(alpha: 0.35),
                      kHeaderGlowA.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
            Positioned(
              bottom: -50,
              right: -20,
              child: Container(
                width: 170,
                height: 170,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      kHeaderGlowB.withValues(alpha: 0.25),
                      kHeaderGlowB.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
            // Dekorasi lingkaran kecil di pojok kanan atas — mengambang
            // naik-turun & berkedip mengikuti animasi.
            AnimatedBuilder(
              animation: _dotController,
              builder: (context, child) {
                final double floatOffset =
                    math.sin(_dotController.value * math.pi) * 6;
                return Positioned(
                  top: -6 - floatOffset,
                  right: 46,
                  child: Opacity(
                    opacity: 0.6 + (_dotController.value * 0.4),
                    child: child,
                  ),
                );
              },
              child: Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: const Color(0xFF60A5FA).withValues(alpha: 0.9),
                  shape: BoxShape.circle,
                ),
              ),
            ),
            AnimatedBuilder(
              animation: _dotController,
              builder: (context, child) {
                final double floatOffset =
                    math.sin((_dotController.value * math.pi) + math.pi / 2) *
                    5;
                return Positioned(
                  top: 30 - floatOffset,
                  right: -6,
                  child: Opacity(
                    opacity: 0.5 + (_dotController.value * 0.5),
                    child: child,
                  ),
                );
              },
              child: Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: const Color(0xFFEC4899).withValues(alpha: 0.8),
                  shape: BoxShape.circle,
                ),
              ),
            ),
            // Konten utama: sapaan personal memakai namaUser
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'SIMULASI KODING </>',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.6),
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.4,
                        ),
                      ),
                      const SizedBox(height: 4),
                    ],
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

// ==========================================================
// HERO CARD "Belajar Jadi Mudah" DENGAN ANIMASI ORBIT
// (RESPONSIF — tidak overflow di layar sempit)
// ==========================================================
class _HeroCard extends StatelessWidget {
  final int totalMateri;
  const _HeroCard({required this.totalMateri});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(22),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: kCardGradient,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(28),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF122478).withValues(alpha: 0.35),
              blurRadius: 22,
              offset: const Offset(0, 12),
            ),
          ],
        ),
        // LayoutBuilder membaca lebar ruang yang benar-benar tersedia
        // di dalam card (sudah dikurangi padding), lalu menentukan
        // ukuran widget orbit secara proporsional. Ini mencegah
        // RenderFlex overflow di HP dengan layar sempit (<360dp).
        child: LayoutBuilder(
          builder: (context, constraints) {
            final double availableWidth = constraints.maxWidth;

            // Ukuran orbit maksimal 120, tapi mengecil otomatis kalau
            // ruang tidak cukup (misal HP layar kecil / dilipat).
            double orbitSize = availableWidth * 0.34;
            orbitSize = orbitSize.clamp(72.0, 120.0);

            // Jika layar sangat sempit, kecilkan juga ukuran font judul
            final bool isNarrow = availableWidth < 260;

            return Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.school_rounded,
                              color: Colors.white,
                              size: 14,
                            ),
                            const SizedBox(width: 6),
                            Flexible(
                              child: Text(
                                '$totalMateri Simulasi  •  TERSEDIA',
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.3,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Simulasi\nJadi Mudah',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: isNarrow ? 19 : 24,
                          fontWeight: FontWeight.w800,
                          height: 1.15,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Pilih Simulasi & Ayo Kita Ngoding Sekarang.',
                        style: TextStyle(
                          color: Colors.white.withValues(alpha: 0.75),
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                // FittedBox = pengaman terakhir: apapun yang terjadi,
                // widget orbit akan diskalakan agar selalu muat,
                // tidak akan pernah overflow lagi di HP manapun.
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: _OrbitingIcons(size: orbitSize),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

// ------------------------------------------------------------
// Widget animasi: ikon-ikon kecil mengorbit ikon toga di tengah
// Sekarang menerima parameter `size` agar responsif.
// ------------------------------------------------------------
class _OrbitingIcons extends StatefulWidget {
  final double size;
  const _OrbitingIcons({this.size = 120});

  @override
  State<_OrbitingIcons> createState() => _OrbitingIconsState();
}

class _OrbitingIconsState extends State<_OrbitingIcons>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  final List<FaIconData> _satelliteIcons = const [
    FontAwesomeIcons.code,
    FontAwesomeIcons.terminal,
    FontAwesomeIcons.laptopCode,
    FontAwesomeIcons.database,
  ];

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final double size = widget.size;
    // Radius & ukuran satelit ikut diskalakan proporsional
    // terhadap ukuran total, supaya proporsinya tetap konsisten
    // walau ukurannya mengecil.
    final double radius = size * (46 / 120);
    final double satelliteSize = size * (30 / 120);
    final double satelliteIconSize = size * (15 / 120);
    final double centerSize = size * (46 / 120);
    final double centerIconSize = size * (24 / 120);
    final double dotSize = size * (6 / 120);

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Lingkaran garis orbit (statis)
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.18),
                width: 1,
              ),
            ),
          ),
          // Bagian yang ikut berputar (titik & ikon satelit) dibungkus
          // AnimatedBuilder-nya sendiri, supaya ikon tengah (Python) di
          // bawah ini benar-benar statis dan tidak ikut rebuild/animasi.
          AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              final double baseAngle = _controller.value * 2 * math.pi;
              return Stack(
                alignment: Alignment.center,
                children: [
                  // Titik kecil dekoratif yang ikut berputar
                  for (int i = 0; i < 2; i++)
                    _buildOrbitDot(baseAngle + i * math.pi, radius, dotSize),
                  // Ikon-ikon satelit mengorbit
                  for (int i = 0; i < _satelliteIcons.length; i++)
                    _buildSatelliteIcon(
                      icon: _satelliteIcons[i],
                      angle:
                          baseAngle +
                          (i * (2 * math.pi / _satelliteIcons.length)),
                      radius: radius,
                      satelliteSize: satelliteSize,
                      satelliteIconSize: satelliteIconSize,
                    ),
                ],
              );
            },
          ),
          // Ikon tengah (logo Python) — statis, tanpa animasi denyut.
          _CenterIcon(centerSize: centerSize, centerIconSize: centerIconSize),
        ],
      ),
    );
  }

  Widget _buildSatelliteIcon({
    required FaIconData icon,
    required double angle,
    required double radius,
    required double satelliteSize,
    required double satelliteIconSize,
  }) {
    final double x = radius * math.cos(angle);
    final double y = radius * math.sin(angle);
    return Transform.translate(
      offset: Offset(x, y),
      child: Container(
        width: satelliteSize,
        height: satelliteSize,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.16),
          shape: BoxShape.circle,
        ),
        child: FaIcon(icon, color: Colors.white, size: satelliteIconSize),
      ),
    );
  }

  Widget _buildOrbitDot(double angle, double radius, double dotSize) {
    final double x = radius * math.cos(angle);
    final double y = radius * math.sin(angle);
    return Transform.translate(
      offset: Offset(x, y),
      child: Container(
        width: dotSize,
        height: dotSize,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.6),
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}

// Ikon tengah — logo Python, statis (tanpa animasi denyut).
class _CenterIcon extends StatelessWidget {
  final double centerSize;
  final double centerIconSize;
  const _CenterIcon({this.centerSize = 46, this.centerIconSize = 24});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: centerSize,
      height: centerSize,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: Colors.white.withValues(alpha: 0.4),
            blurRadius: 12,
            spreadRadius: 1,
          ),
        ],
      ),
      child: FaIcon(
        FontAwesomeIcons.python,
        color: const Color(0xFF1D3FD6),
        size: centerIconSize,
      ),
    );
  }
}

// ==========================================================
// KARTU DAFTAR MENU (menuju 4 file simulasi berbeda)
// Muncul dengan animasi fade + slide saat halaman dibuka
// -> Sekarang warna kotak ikon, teks subtitle, dan panah kanan
//    mengikuti `item.colorGradient` masing-masing, supaya kartu
//    dengan warna khusus (maroon / hijau tua) terlihat konsisten
//    di semua elemennya, bukan cuma di kotak ikon saja.
// ==========================================================
class _MenuTile extends StatefulWidget {
  final _MenuItem item;
  final int index;
  const _MenuTile({required this.item, required this.index});

  @override
  State<_MenuTile> createState() => _MenuTileState();
}

class _MenuTileState extends State<_MenuTile>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fade;
  late final Animation<Offset> _slide;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _fade = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    _slide = Tween<Offset>(
      begin: const Offset(0, 0.15),
      end: Offset.zero,
    ).animate(_fade);

    Future.delayed(Duration(milliseconds: 120 * widget.index), () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Warna aksen kartu ini (dipakai untuk teks subtitle & panah kanan)
    final Color accentColor = widget.item.colorGradient.last;

    return FadeTransition(
      opacity: _fade,
      child: SlideTransition(
        position: _slide,
        child: Material(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          elevation: 2,
          shadowColor: Colors.black.withValues(alpha: 0.06),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => widget.item.destination,
                ),
              );
            },
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: widget.item.colorGradient,
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(
                      widget.item.icon,
                      color: Colors.white,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.item.subtitle,
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: accentColor.withValues(alpha: 0.85),
                            letterSpacing: 0.4,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.item.title,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF1A1A2C),
                            height: 1.25,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: accentColor.withValues(alpha: 0.08),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 13,
                      color: accentColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
