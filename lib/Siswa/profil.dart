import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

class ProfilPage extends StatefulWidget {
  const ProfilPage({super.key});

  @override
  State<ProfilPage> createState() => _ProfilPageState();
}

class _ProfilPageState extends State<ProfilPage> with TickerProviderStateMixin {
  // ── Data Profil ──
  final String nama = "Adita";
  final String hp = "082268497596";
  final String email = "aditaajha0908@gmail.com";
  final String universitas = "Universitas PGRI Sumatera Barat";
  final String jurusan = "Pendidikan Informatika";

  // ── Palet Warna (disamakan dengan header Materi/Video/Evaluasi/Petunjuk) ──
  static const Color kPrimaryDark = Color(0xFF0F1E36);
  static const Color kPrimary = Color(0xFF15356B);
  static const Color kPrimaryLight = Color(0xFF2563EB);
  static const Color kPrimaryLighter = Color(0xFF42A5F5);
  static const Color kAccentBg = Color(0xFFE8F0FE);
  static const Color kTextPrimary = Color(0xFF0D1B2A);
  static const Color kTextSecondary = Color(0xFF546E7A);
  static const Color kDivider = Color(0xFFE0E8F0);
  static const Color kCardBg = Color(0xFFFFFFFF);
  static const Color kPageBg = Color(0xFFF0F4FF);
  static const Color kShadow = Color(0x1A1565C0);

  // Warna glow dekoratif untuk animasi bergerak di header
  static const Color kGlowA = Color(0xFF6D5BFF); // ungu-biru lembut
  static const Color kGlowB = Color(0xFF38BDF8); // cyan terang

  // ── Animasi ──
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _scaleAnimation;
  late Animation<Offset> _slideAnimation;

  // Controller khusus untuk animasi bergerak (blob + partikel) di header
  late AnimationController _floatController;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 700),
      vsync: this,
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );

    _scaleAnimation = Tween<double>(begin: 0.9, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOutCubic),
    );

    _slideAnimation =
        Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero).animate(
          CurvedAnimation(
            parent: _animationController,
            curve: Curves.easeOutCubic,
          ),
        );

    _animationController.forward();

    // Animasi bergerak terus-menerus (loop bolak-balik) untuk blob
    // cahaya & partikel dekoratif di header, supaya header terasa hidup.
    _floatController = AnimationController(
      duration: const Duration(seconds: 6),
      vsync: this,
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _animationController.dispose();
    _floatController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final screenWidth = MediaQuery.of(context).size.width;
    final isSmall = screenWidth < 600;
    final isTablet = screenWidth >= 600 && screenWidth < 1200;

    return Scaffold(
      backgroundColor: isDark ? Colors.grey[900] : kPageBg,
      body: SafeArea(
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(isDark, isSmall, isTablet),
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: isSmall ? 16 : (isTablet ? 32 : 40),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // ── Info Card ──
                    FadeTransition(
                      opacity: _fadeAnimation,
                      child: SlideTransition(
                        position: _slideAnimation,
                        child: _buildInfoCard(isDark, isSmall),
                      ),
                    ),
                    const SizedBox(height: 28),

                    // ── Section Title ──
                    FadeTransition(
                      opacity: _fadeAnimation,
                      child: SlideTransition(
                        position: _slideAnimation,
                        child: _buildSectionTitle(isDark, isSmall),
                      ),
                    ),

                    const SizedBox(height: 14),

                    // ── Lecturer Cards ──
                    _buildAnimatedLecturerCard(
                      "assets/images/P1.jpg",
                      "Heri Mulyono, S.Kom., M.PD.",
                      "Fakultas Sains dan Teknologi, UPGRISBA",
                      isDark,
                      isSmall,
                    ),
                    const SizedBox(height: 12),

                    _buildAnimatedLecturerCard(
                      "assets/images/P2.jpg",
                      "Herisvan Hendra, M.Pd.T.",
                      "Fakultas Sains dan Teknologi, UPGRISBA",
                      isDark,
                      isSmall,
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════
  // HEADER
  // -> Ditambahkan blob cahaya & partikel titik yang melayang
  //    (bergerak naik-turun/mengambang) memakai _floatController,
  //    supaya header tidak terasa statis/flat.
  // ═══════════════════════════════════════════════════════
  Widget _buildHeader(bool isDark, bool isSmall, bool isTablet) {
    final avatarRadius = isSmall ? 50 : (isTablet ? 60 : 65);

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(32)),
      child: Container(
        width: double.infinity,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isDark
                ? [Colors.grey[850]!, Colors.grey[800]!, Colors.grey[750]!]
                : [kPrimaryDark, kPrimary],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: isDark ? Colors.black26 : kShadow,
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        padding: EdgeInsets.fromLTRB(
          isSmall ? 20 : (isTablet ? 32 : 40),
          20,
          isSmall ? 20 : (isTablet ? 32 : 40),
          isSmall ? 28 : 32,
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // ── Blob cahaya dekoratif yang melayang pelan-pelan ──
            AnimatedBuilder(
              animation: _floatController,
              builder: (context, child) {
                final double dy =
                    math.sin(_floatController.value * math.pi) * 14;
                final double dx =
                    math.cos(_floatController.value * math.pi) * 8;
                return Positioned(top: -40 + dy, left: -30 + dx, child: child!);
              },
              child: Container(
                width: 150,
                height: 150,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      kGlowA.withValues(alpha: 0.30),
                      kGlowA.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
            AnimatedBuilder(
              animation: _floatController,
              builder: (context, child) {
                final double dy =
                    math.cos(_floatController.value * math.pi) * 16;
                final double dx =
                    math.sin(_floatController.value * math.pi) * 10;
                return Positioned(
                  bottom: -50 - dy,
                  right: -20 - dx,
                  child: child!,
                );
              },
              child: Container(
                width: 170,
                height: 170,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      kGlowB.withValues(alpha: 0.22),
                      kGlowB.withValues(alpha: 0.0),
                    ],
                  ),
                ),
              ),
            ),
            // ── Partikel titik kecil yang mengambang & berkedip ──
            AnimatedBuilder(
              animation: _floatController,
              builder: (context, child) {
                final double floatOffset =
                    math.sin(_floatController.value * math.pi) * 6;
                return Positioned(
                  top: 10 - floatOffset,
                  right: 40,
                  child: Opacity(
                    opacity: 0.5 + (_floatController.value * 0.5),
                    child: child,
                  ),
                );
              },
              child: Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.9),
                  shape: BoxShape.circle,
                ),
              ),
            ),
            AnimatedBuilder(
              animation: _floatController,
              builder: (context, child) {
                final double floatOffset =
                    math.sin((_floatController.value * math.pi) + math.pi / 2) *
                    5;
                return Positioned(
                  top: 60 + floatOffset,
                  left: 24,
                  child: Opacity(
                    opacity: 0.4 + (_floatController.value * 0.5),
                    child: child,
                  ),
                );
              },
              child: Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  color: kPrimaryLighter.withValues(alpha: 0.9),
                  shape: BoxShape.circle,
                ),
              ),
            ),

            // ── Konten utama header (tidak ikut animasi) ──
            Column(
              children: [
                // ── Header Row ──
                Row(
                  children: [
                    Icon(
                      Icons.person_rounded,
                      color: Colors.white.withValues(alpha: 0.3),
                      size: isSmall ? 28 : 32,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      "Profil Pengembang",
                      style: GoogleFonts.poppins(
                        fontSize: isSmall ? 20 : 24,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        letterSpacing: 0.5,
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.2),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.circle_rounded,
                            color: Colors.green[300],
                            size: 8,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            "Online",
                            style: GoogleFonts.poppins(
                              color: Colors.white70,
                              fontSize: isSmall ? 10 : 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 24),

                // ── Avatar ──
                ScaleTransition(
                  scale: _scaleAnimation,
                  child: Column(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            colors: [
                              Colors.white.withValues(alpha: 0.5),
                              Colors.white.withValues(alpha: 0.1),
                            ],
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.3),
                              blurRadius: 24,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        // ── DIUBAH: dari CircleAvatar+backgroundImage
                        //    (fallback errornya kosong / tidak berbuat apa-apa)
                        //    menjadi CircleAvatar berisi ClipOval+Image.asset
                        //    dengan errorBuilder yang benar-benar menampilkan
                        //    ikon fallback kalau gambar gagal dimuat.
                        //    cacheWidth dipasang supaya decode tidak boros
                        //    memori di HP dengan RAM kecil (penyebab umum
                        //    gambar "hilang" hanya di sebagian device).
                        //    Badge ikon kamera di pojok kanan bawah avatar
                        //    (Stack + Positioned) sudah dihapus sesuai permintaan. ──
                        child: CircleAvatar(
                          radius: avatarRadius.toDouble(),
                          backgroundColor: isDark
                              ? Colors.grey[700]
                              : Colors.grey[300],
                          child: ClipOval(
                            child: Image.asset(
                              "assets/images/user.jpg",
                              width: avatarRadius.toDouble() * 2,
                              height: avatarRadius.toDouble() * 2,
                              fit: BoxFit.cover,
                              cacheWidth: (avatarRadius * 2 * 2),
                              errorBuilder: (context, error, stackTrace) =>
                                  Icon(
                                    Icons.person_rounded,
                                    size: avatarRadius.toDouble(),
                                    color: isDark
                                        ? Colors.grey[400]
                                        : Colors.grey[600],
                                  ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      Text(
                        nama,
                        style: GoogleFonts.poppins(
                          fontSize: isSmall ? 22 : 26,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                          letterSpacing: 0.5,
                        ),
                      ),

                      const SizedBox(height: 8),

                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.white.withValues(alpha: 0.2),
                              Colors.white.withValues(alpha: 0.1),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.2),
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.school_rounded,
                              color: Colors.white.withValues(alpha: 0.8),
                              size: isSmall ? 14 : 16,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              "Mahasiswa",
                              style: GoogleFonts.poppins(
                                color: Colors.white,
                                fontSize: isSmall ? 12 : 14,
                                fontWeight: FontWeight.w600,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ],
                        ),
                      ),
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

  // ═══════════════════════════════════════════════════════
  // SECTION TITLE
  // ═══════════════════════════════════════════════════════
  Widget _buildSectionTitle(bool isDark, bool isSmall) {
    return Row(
      children: [
        Container(
          width: 4,
          height: 22,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [kPrimary, kPrimaryLight],
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
            ),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          "Dosen Pembimbing",
          style: GoogleFonts.poppins(
            fontSize: isSmall ? 17 : 20,
            fontWeight: FontWeight.w700,
            color: isDark ? Colors.white : kTextPrimary,
            letterSpacing: 0.3,
          ),
        ),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: (isDark ? Colors.grey[800] : kAccentBg),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            "2 Dosen",
            style: GoogleFonts.poppins(
              fontSize: isSmall ? 10 : 12,
              color: isDark ? kPrimaryLighter : kPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════
  // INFO CARD
  // ═══════════════════════════════════════════════════════
  Widget _buildInfoCard(bool isDark, bool isSmall) {
    return Transform.translate(
      offset: const Offset(0, -20),
      child: Container(
        decoration: BoxDecoration(
          color: isDark ? Colors.grey[850] : kCardBg,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: isDark ? Colors.black26 : kShadow,
              blurRadius: 20,
              offset: const Offset(0, 6),
            ),
          ],
          border: Border.all(
            color: isDark ? Colors.grey[800]! : Colors.transparent,
            width: 1,
          ),
        ),
        padding: EdgeInsets.symmetric(
          horizontal: isSmall ? 16 : 20,
          vertical: 8,
        ),
        child: Column(
          children: [
            _buildInfoRow(
              Icons.phone_iphone_rounded,
              "No HP",
              hp,
              isFirst: true,
              isDark: isDark,
              isSmall: isSmall,
              onTap: () => _launchWhatsApp(hp),
            ),
            _buildDivider(isDark),
            _buildInfoRow(
              Icons.email_rounded,
              "Email",
              email,
              isDark: isDark,
              isSmall: isSmall,
              onTap: () => _launchEmail(email),
            ),
            _buildDivider(isDark),
            _buildInfoRow(
              Icons.menu_book_rounded,
              "Jurusan",
              jurusan,
              isDark: isDark,
              isSmall: isSmall,
            ),
            _buildDivider(isDark),
            _buildInfoRow(
              Icons.account_balance_rounded,
              "Universitas",
              universitas,
              // Kalau gambar belum ada / gagal dimuat, otomatis fallback
              // ke ikon account_balance_rounded di atas.
              imagePath: 'assets/images/logo_upgrisba.jpeg',
              isLast: true,
              isDark: isDark,
              isSmall: isSmall,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDivider(bool isDark) {
    return Padding(
      padding: const EdgeInsets.only(left: 56),
      child: Divider(
        height: 1,
        color: isDark ? Colors.grey[700] : kDivider,
        thickness: 1,
      ),
    );
  }

  // ═══════════════════════════════════════════════════════
  // INFO ROW
  // -> Icon salin (copy) sudah dihapus sesuai permintaan.
  // -> Ditambahkan parameter `onTap` opsional: kalau diisi, baris
  //    akan dibungkus InkWell (bisa diklik) dan menampilkan panah kecil
  //    di kanan sebagai penanda visual bahwa baris ini bisa ditekan.
  //    Dipakai untuk baris "No HP" (buka WhatsApp) dan "Email" (buka
  //    aplikasi email).
  // ═══════════════════════════════════════════════════════
  Widget _buildInfoRow(
    IconData icon,
    String label,
    String value, {
    String? imagePath,
    bool isFirst = false,
    bool isLast = false,
    required bool isDark,
    required bool isSmall,
    VoidCallback? onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        splashColor: (isDark ? kPrimaryLighter : kPrimary).withValues(
          alpha: 0.08,
        ),
        highlightColor: Colors.transparent,
        child: Padding(
          padding: EdgeInsets.only(
            top: isFirst ? 14 : 12,
            bottom: isLast ? 14 : 12,
          ),
          child: Row(
            children: [
              // ── Icon / Image Container ──
              Container(
                width: isSmall ? 36 : 40,
                height: isSmall ? 36 : 40,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isDark
                        ? [Colors.grey[800]!, Colors.grey[700]!]
                        : [kAccentBg, kAccentBg.withValues(alpha: 0.6)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: imagePath != null
                    ? Image.asset(
                        imagePath,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stack) => Icon(
                          icon,
                          size: isSmall ? 17 : 19,
                          color: isDark ? kPrimaryLighter : kPrimary,
                        ),
                      )
                    : Icon(
                        icon,
                        size: isSmall ? 17 : 19,
                        color: isDark ? kPrimaryLighter : kPrimary,
                      ),
              ),
              const SizedBox(width: 16),

              // ── Info ──
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: GoogleFonts.poppins(
                        color: isDark ? Colors.grey[400] : kTextSecondary,
                        fontSize: isSmall ? 10 : 11,
                        fontWeight: FontWeight.w500,
                        letterSpacing: 0.3,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      value,
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w600,
                        fontSize: isSmall ? 13 : 14,
                        color: isDark ? Colors.white : kTextPrimary,
                        letterSpacing: 0.2,
                      ),
                    ),
                  ],
                ),
              ),

              // ── Indikator baris bisa diklik ──
              if (onTap != null)
                Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: isDark
                      ? Colors.grey[600]
                      : kTextSecondary.withValues(alpha: 0.4),
                ),
            ],
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════
  // LECTURER CARD (dengan Animasi)
  // ═══════════════════════════════════════════════════════
  Widget _buildAnimatedLecturerCard(
    String image,
    String name,
    String univ,
    bool isDark,
    bool isSmall,
  ) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: SlideTransition(
        position: _slideAnimation,
        child: _buildLecturerCard(image, name, univ, isDark, isSmall),
      ),
    );
  }

  Widget _buildLecturerCard(
    String image,
    String name,
    String univ,
    bool isDark,
    bool isSmall,
  ) {
    // Ambil warna arrow dengan safe handling
    final arrowColor = isDark
        ? (Colors.grey[600] ?? Colors.grey).withValues(alpha: 0.4)
        : kTextSecondary.withValues(alpha: 0.4);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => _showLecturerDetail(context, name, univ),
        borderRadius: BorderRadius.circular(18),
        splashColor: (isDark ? kPrimaryLighter : kPrimary).withValues(
          alpha: 0.1,
        ),
        highlightColor: Colors.transparent,
        child: Container(
          decoration: BoxDecoration(
            color: isDark ? Colors.grey[850] : kCardBg,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: isDark ? Colors.black26 : kShadow,
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
            border: Border.all(
              color: isDark ? Colors.grey[800]! : Colors.transparent,
              width: 1,
            ),
          ),
          padding: EdgeInsets.symmetric(
            horizontal: isSmall ? 14 : 18,
            vertical: isSmall ? 12 : 14,
          ),
          child: Row(
            children: [
              // ── Avatar ──
              Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: LinearGradient(
                    colors: isDark
                        ? [kPrimaryLighter, kPrimaryLight]
                        : [kPrimaryLight, kPrimary],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: CircleAvatar(
                  radius: isSmall ? 24 : 28,
                  backgroundColor: isDark ? Colors.grey[800] : kAccentBg,
                  child: ClipOval(
                    child: Image.asset(
                      image,
                      width: isSmall ? 48 : 56,
                      height: isSmall ? 48 : 56,
                      fit: BoxFit.cover,
                      errorBuilder: (context, error, stackTrace) => Icon(
                        Icons.person_rounded,
                        color: isDark ? kPrimaryLighter : kPrimary,
                        size: isSmall ? 24 : 28,
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 14),

              // ── Info ──
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: GoogleFonts.poppins(
                        fontWeight: FontWeight.w600,
                        fontSize: isSmall ? 12.5 : 14,
                        color: isDark ? Colors.white : kTextPrimary,
                        letterSpacing: 0.2,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Icon(
                          Icons.location_on_rounded,
                          size: isSmall ? 11 : 13,
                          color: isDark ? kPrimaryLighter : kPrimaryLight,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            univ,
                            style: GoogleFonts.poppins(
                              fontSize: isSmall ? 10 : 11.5,
                              color: isDark ? kPrimaryLighter : kPrimaryLight,
                              fontWeight: FontWeight.w500,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // ── Badge ──
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: isDark
                        ? [Colors.grey[700]!, Colors.grey[600]!]
                        : [kAccentBg, kAccentBg.withValues(alpha: 0.5)],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.star_rounded,
                      size: isSmall ? 10 : 12,
                      color: isDark ? Colors.amber[400] : kPrimary,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      "Dosen",
                      style: GoogleFonts.poppins(
                        fontSize: isSmall ? 8 : 10,
                        color: isDark ? Colors.white : kPrimary,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.3,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 8),

              // ── Arrow ──
              Icon(Icons.chevron_right_rounded, color: arrowColor),
            ],
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════
  // INTERAKSI FUNCTIONS
  // ═══════════════════════════════════════════════════════

  void _showLecturerDetail(BuildContext context, String name, String univ) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.person_rounded, color: Colors.white, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                '$name • $univ',
                style: const TextStyle(fontSize: 13),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        backgroundColor: kPrimary,
        elevation: 4,
      ),
    );
  }

  // ═══════════════════════════════════════════════════════
  // LAUNCH WHATSAPP & EMAIL
  // -> Dipanggil dari onTap baris "No HP" dan "Email" di Info Card.
  // ═══════════════════════════════════════════════════════

  Future<void> _launchWhatsApp(String phone) async {
    // Ubah format nomor lokal ("0822...") menjadi format internasional
    // tanpa tanda "+" ("62822...") sesuai kebutuhan wa.me
    String formatted = phone.trim().replaceAll(RegExp(r'[\s-]'), '');
    if (formatted.startsWith("0")) {
      formatted = "62${formatted.substring(1)}";
    } else if (formatted.startsWith("+")) {
      formatted = formatted.substring(1);
    }

    final Uri waUri = Uri.parse("https://wa.me/$formatted");

    try {
      final bool launched = await launchUrl(
        waUri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched) {
        _showActionError("Tidak dapat membuka WhatsApp");
      }
    } catch (_) {
      _showActionError("Tidak dapat membuka WhatsApp");
    }
  }

  Future<void> _launchEmail(String emailAddress) async {
    final Uri emailUri = Uri(scheme: 'mailto', path: emailAddress);

    try {
      final bool launched = await launchUrl(emailUri);
      if (!launched) {
        _showActionError("Tidak dapat membuka aplikasi email");
      }
    } catch (_) {
      _showActionError("Tidak dapat membuka aplikasi email");
    }
  }

  void _showActionError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(fontSize: 13)),
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        backgroundColor: kPrimary,
        elevation: 4,
      ),
    );
  }
}
