import 'dart:math';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';

import 'login.dart'; // pakai AppColors yang sama dengan LoginPage

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage>
    with TickerProviderStateMixin {
  final namaController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  String role = 'siswa';
  bool isLoading = false;
  bool _obscurePass = true;

  // Animation Controllers
  late AnimationController _particleCtrl;
  late AnimationController _orbCtrl;
  late AnimationController _cardCtrl;
  late AnimationController _headerCtrl;
  late AnimationController _glowCtrl;

  late Animation<double> _cardFade;
  late Animation<Offset> _cardSlide;
  late Animation<double> _headerFade;
  late Animation<Offset> _headerSlide;
  late Animation<double> _glowPulse;

  final List<_Particle> _particles = [];
  final List<_Orb> _orbs = [];
  final Random _rng = Random();

  // ── Font helpers — dipusatkan di sini, mengikuti gaya LoginPage
  // supaya konsisten di seluruh alur autentikasi ──
  TextStyle _display(
    double size, {
    FontWeight? weight,
    Color? color,
    double? letterSpacing,
  }) => GoogleFonts.poppins(
    fontSize: size,
    fontWeight: weight ?? FontWeight.w700,
    color: color ?? AppColors.textDark,
    letterSpacing: letterSpacing,
  );

  TextStyle _body(
    double size, {
    FontWeight? weight,
    Color? color,
    double? letterSpacing,
  }) => GoogleFonts.plusJakartaSans(
    fontSize: size,
    fontWeight: weight ?? FontWeight.w500,
    color: color ?? AppColors.textMid,
    letterSpacing: letterSpacing,
  );

  TextStyle _mono(
    double size, {
    FontWeight? weight,
    Color? color,
    double? letterSpacing,
  }) => GoogleFonts.jetBrainsMono(
    fontSize: size,
    fontWeight: weight ?? FontWeight.w500,
    color: color ?? AppColors.textMid,
    letterSpacing: letterSpacing,
  );

  @override
  void initState() {
    super.initState();

    _particleCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 16),
    )..repeat();

    _orbCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 9),
    )..repeat();

    _glowCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    )..repeat(reverse: true);
    _glowPulse = Tween<double>(
      begin: 0.5,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _glowCtrl, curve: Curves.easeInOut));

    _headerCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _headerFade = CurvedAnimation(parent: _headerCtrl, curve: Curves.easeOut);
    _headerSlide = Tween<Offset>(
      begin: const Offset(0, -0.2),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _headerCtrl, curve: Curves.easeOutBack));

    _cardCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
    );
    _cardFade = CurvedAnimation(parent: _cardCtrl, curve: Curves.easeOut);
    _cardSlide = Tween<Offset>(
      begin: const Offset(0, 0.12),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _cardCtrl, curve: Curves.easeOutCubic));

    for (int i = 0; i < 14; i++) {
      _particles.add(_Particle(rng: _rng));
    }
    for (int i = 0; i < 3; i++) {
      _orbs.add(_Orb(rng: _rng, index: i));
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _headerCtrl.forward();
      Future.delayed(const Duration(milliseconds: 200), () {
        if (mounted) _cardCtrl.forward();
      });
    });
  }

  @override
  void dispose() {
    _particleCtrl.dispose();
    _orbCtrl.dispose();
    _cardCtrl.dispose();
    _headerCtrl.dispose();
    _glowCtrl.dispose();
    namaController.dispose();
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> register() async {
    if (namaController.text.trim().isEmpty ||
        emailController.text.trim().isEmpty ||
        passwordController.text.trim().isEmpty) {
      _snack('Semua field wajib diisi');
      return;
    }

    setState(() => isLoading = true);

    try {
      UserCredential userCredential = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
            email: emailController.text.trim(),
            password: passwordController.text.trim(),
          );

      await FirebaseFirestore.instance
          .collection('users')
          .doc(userCredential.user!.uid)
          .set({
            'uid': userCredential.user!.uid,
            'nama': namaController.text.trim(),
            'email': emailController.text.trim(),
            'role': role,
            'createdAt': Timestamp.now(),
          });

      if (!mounted) return;

      _snack('Registrasi berhasil', success: true);
      Navigator.pop(context);
    } on FirebaseAuthException catch (e) {
      String pesan = "Terjadi kesalahan";

      if (e.code == 'email-already-in-use') {
        pesan = "Email sudah digunakan";
      } else if (e.code == 'weak-password') {
        pesan = "Password terlalu lemah";
      } else if (e.code == 'invalid-email') {
        pesan = "Format email tidak valid";
      }

      _snack(pesan);
    } finally {
      if (mounted) setState(() => isLoading = false);
    }
  }

  void _snack(String msg, {bool success = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          msg,
          style: _body(13.5, color: Colors.white, weight: FontWeight.w600),
        ),
        backgroundColor: success ? AppColors.primaryLight : AppColors.primary,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final roleColor = role == 'guru'
        ? AppColors.primary
        : AppColors.primaryLight;

    return Scaffold(
      backgroundColor: AppColors.pageBg,
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FadeTransition(
                      opacity: _headerFade,
                      child: SlideTransition(
                        position: _headerSlide,
                        child: _buildHeader(),
                      ),
                    ),
                    Transform.translate(
                      offset: const Offset(0, -18),
                      child: FadeTransition(
                        opacity: _cardFade,
                        child: SlideTransition(
                          position: _cardSlide,
                          child: _buildCard(roleColor),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            // ── Footer kampus (fixed, tidak ikut scroll) ──
            _buildFooter(),
          ],
        ),
      ),
    );
  }

  // ── Header dengan gradien biru gelap (sama seperti LoginPage) ──
  Widget _buildHeader() {
    return ClipPath(
      clipper: _WaveClipper(),
      child: Container(
        height: 230,
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              AppColors.headerDeep,
              Color(0xFF0F2460),
              AppColors.headerMid,
              AppColors.headerAccent,
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            stops: [0.0, 0.3, 0.65, 1.0],
          ),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _orbCtrl,
                builder: (_, _) =>
                    CustomPaint(painter: _OrbPainter(_orbs, _orbCtrl.value)),
              ),
            ),
            Positioned.fill(
              child: AnimatedBuilder(
                animation: _particleCtrl,
                builder: (_, _) => CustomPaint(
                  painter: _ParticlePainter(_particles, _particleCtrl.value),
                ),
              ),
            ),

            // Tombol kembali
            Positioned(
              top: 6,
              left: 6,
              child: SafeArea(
                bottom: false,
                child: Material(
                  color: Colors.white.withValues(alpha: 0.15),
                  shape: const CircleBorder(),
                  child: IconButton(
                    icon: const Icon(
                      Icons.arrow_back_ios_new_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                    onPressed: () => Navigator.pop(context),
                  ),
                ),
              ),
            ),

            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 100,
                    height: 100,
                    child: AnimatedBuilder(
                      animation: _glowPulse,
                      builder: (_, _) => Stack(
                        alignment: Alignment.center,
                        children: [
                          CustomPaint(
                            size: const Size(100, 100),
                            painter: _DottedRingPainter(
                              radius: 48,
                              color: Colors.white.withValues(
                                alpha: 0.30 * _glowPulse.value,
                              ),
                            ),
                          ),
                          Container(
                            width: 76,
                            height: 76,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.white,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.white.withValues(
                                    alpha: 0.6 * _glowPulse.value,
                                  ),
                                  blurRadius: 26,
                                  spreadRadius: 4,
                                ),
                                BoxShadow(
                                  color: AppColors.headerDeep.withValues(
                                    alpha: 0.25,
                                  ),
                                  blurRadius: 14,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: ClipOval(
                              child: Image.asset(
                                'assets/images/logo_sekolah.jpg',
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    'SMK NEGERI 1 KOTO XI TARUSAN',
                    textAlign: TextAlign.center,
                    style: _body(
                      10.5,
                      color: Colors.white.withValues(alpha: 0.92),
                      weight: FontWeight.w700,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'MEDIA PEMBELAJARAN INTERAKTIF',
                    style: _display(
                      13.5,
                      color: Colors.white,
                      letterSpacing: 1.0,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'BUAT AKUN BARU',
                    style: _body(
                      10.5,
                      color: Colors.white.withValues(alpha: 0.75),
                      weight: FontWeight.w600,
                      letterSpacing: 1.6,
                    ),
                  ),
                  const SizedBox(height: 5),

                  // ── Baris ala komentar kode, konsisten dengan LoginPage ──
                  AnimatedBuilder(
                    animation: _particleCtrl,
                    builder: (_, _) {
                      final blink = ((_particleCtrl.value * 16) % 2) < 1
                          ? 1.0
                          : 0.15;
                      return Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            '// ',
                            style: _mono(
                              12.5,
                              color: AppColors.cursorGreen.withValues(
                                alpha: 0.9,
                              ),
                              weight: FontWeight.w600,
                            ),
                          ),
                          Text(
                            'Daftar Akun Baru',
                            style: _mono(
                              12.5,
                              color: Colors.white.withValues(alpha: 0.82),
                              weight: FontWeight.w500,
                            ),
                          ),
                          Opacity(
                            opacity: blink,
                            child: Text(
                              '▍',
                              style: _mono(
                                12.5,
                                color: AppColors.cursorGreen,
                                weight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Card putih bergaya "jendela editor kode" (sama seperti LoginPage) ─
  Widget _buildCard(Color roleColor) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(22, 10, 22, 14),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            right: -34,
            top: 6,
            child: _decorCircle(
              78,
              AppColors.primaryLight.withValues(alpha: 0.07),
            ),
          ),
          Positioned(
            left: -26,
            bottom: 60,
            child: _decorCircle(
              96,
              AppColors.headerAccent.withValues(alpha: 0.15),
            ),
          ),
          Positioned(
            right: 26,
            bottom: 4,
            child: _decorCircle(
              20,
              AppColors.primaryLight.withValues(alpha: 0.09),
            ),
          ),
          Container(
            decoration: BoxDecoration(
              color: AppColors.cardWhite,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: AppColors.surfaceBlue, width: 1),
              boxShadow: [
                BoxShadow(
                  color: AppColors.headerDeep.withValues(alpha: 0.10),
                  blurRadius: 28,
                  offset: const Offset(0, 14),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildEditorTitleBar(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Text('Daftar Akun', style: _display(19)),
                      const SizedBox(height: 2),
                      Text(
                        'Lengkapi data diri untuk mulai belajar',
                        textAlign: TextAlign.center,
                        style: _body(11.5),
                      ),
                      const SizedBox(height: 10),
                      _buildRoleBadge(),
                      const SizedBox(height: 10),
                      _inputField(
                        controller: namaController,
                        hint: 'Nama Lengkap',
                        icon: Icons.person_outline_rounded,
                        roleColor: roleColor,
                        keyboardType: TextInputType.name,
                      ),
                      const SizedBox(height: 8),
                      _inputField(
                        controller: emailController,
                        hint: 'Email',
                        icon: Icons.alternate_email_rounded,
                        roleColor: roleColor,
                        keyboardType: TextInputType.emailAddress,
                      ),
                      const SizedBox(height: 8),
                      _inputField(
                        controller: passwordController,
                        hint: 'Password',
                        icon: Icons.lock_outline_rounded,
                        roleColor: roleColor,
                        obscure: _obscurePass,
                        suffix: IconButton(
                          icon: Icon(
                            _obscurePass
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            color: AppColors.textLight,
                            size: 18,
                          ),
                          onPressed: () =>
                              setState(() => _obscurePass = !_obscurePass),
                        ),
                      ),
                      const SizedBox(height: 12),
                      _PressableButton(
                        height: 46,
                        onPressed: isLoading ? null : register,
                        gradientColors: const [
                          AppColors.headerMid,
                          AppColors.primary,
                        ],
                        child: isLoading
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: Colors.white,
                                ),
                              )
                            : Row(
                                mainAxisSize: MainAxisSize.min,
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    ' ',
                                    style: _mono(
                                      15,
                                      color: AppColors.cursorGreen,
                                      weight: FontWeight.w700,
                                    ),
                                  ),
                                  Text(
                                    'Daftar Sekarang ->',
                                    style: _display(
                                      15.5,
                                      color: Colors.white,
                                      letterSpacing: 0.3,
                                    ),
                                  ),
                                ],
                              ),
                      ),
                      const SizedBox(height: 6),
                      _PressableButton(
                        height: 46,
                        onPressed: isLoading
                            ? null
                            : () => Navigator.pop(context),
                        gradientColors: const [
                          AppColors.primaryLight,
                          AppColors.electric,
                        ],
                        child: Text(
                          'Sudah Punya Akun? Login',
                          textAlign: TextAlign.center,
                          style: _display(
                            13.5,
                            color: Colors.white,
                            letterSpacing: 0.2,
                          ),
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
    );
  }

  // ── Title bar ala jendela editor kode (macOS-style dots) ───
  // Sama persis seperti LoginPage, hanya nama file berbeda.
  Widget _buildEditorTitleBar() {
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: const BoxDecoration(color: AppColors.editorBar),
      child: Row(
        children: [
          _titleDot(AppColors.dotRed),
          const SizedBox(width: 6),
          _titleDot(AppColors.dotYellow),
          const SizedBox(width: 6),
          _titleDot(AppColors.dotGreen),
          const SizedBox(width: 14),
          Text(
            'register.py',
            style: _mono(12, color: Colors.white.withValues(alpha: 0.55)),
          ),
          const Spacer(),
          Icon(
            Icons.circle,
            size: 6,
            color: AppColors.cursorGreen.withValues(alpha: 0.85),
          ),
          const SizedBox(width: 5),
          Text(
            'siap',
            style: _mono(11, color: Colors.white.withValues(alpha: 0.45)),
          ),
        ],
      ),
    );
  }

  Widget _titleDot(Color color) => Container(
    width: 10,
    height: 10,
    decoration: BoxDecoration(shape: BoxShape.circle, color: color),
  );

  Widget _decorCircle(double size, Color color) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(shape: BoxShape.circle, color: color),
  );

  // ── Footer kampus (logo + teks, horizontal, fixed) ─────────
  Widget _buildFooter() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 16),
      decoration: BoxDecoration(
        color: AppColors.pageBg,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, -2),
          ),
        ],
        border: Border(top: BorderSide(color: AppColors.surfaceBlue, width: 1)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: Image.asset(
              'assets/images/logo_upgrisba.jpeg',
              height: 36,
              width: 36,
              fit: BoxFit.contain,
            ),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Text(
              'Pendidikan Informatika • UPGRISBA',
              style: _body(
                12,
                color: AppColors.textMid.withValues(alpha: 0.85),
                weight: FontWeight.w600,
                letterSpacing: 0.2,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Role Badge (Guru / Siswa) gaya "pemanggilan fungsi", konsisten
  // dengan LoginPage ──
  Widget _buildRoleBadge() {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surfaceBlue,
        borderRadius: BorderRadius.circular(14),
      ),
      padding: const EdgeInsets.all(4),
      child: Row(
        children: [
          _badgeItem(
            value: 'guru',
            label: 'guru()',
            emoji: '👨‍🏫',
            desc: 'Kelola kelas',
            activeColor: AppColors.primary,
          ),
          _badgeItem(
            value: 'siswa',
            label: 'siswa()',
            emoji: '👩‍🎓',
            desc: 'Akses materi',
            activeColor: AppColors.primaryLight,
          ),
        ],
      ),
    );
  }

  Widget _badgeItem({
    required String value,
    required String label,
    required String emoji,
    required String desc,
    required Color activeColor,
  }) {
    final bool active = role == value;
    return Expanded(
      child: GestureDetector(
        onTap: () => setState(() => role = value),
        child: AnimatedScale(
          scale: active ? 1.04 : 1.0,
          duration: const Duration(milliseconds: 280),
          curve: Curves.elasticOut,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            curve: Curves.easeOutCubic,
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(11),
              gradient: active
                  ? LinearGradient(
                      colors: [
                        activeColor,
                        activeColor.withValues(alpha: 0.78),
                      ],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    )
                  : null,
              color: active ? null : Colors.transparent,
              boxShadow: active
                  ? [
                      BoxShadow(
                        color: activeColor.withValues(alpha: 0.30),
                        blurRadius: 10,
                        offset: const Offset(0, 3),
                      ),
                    ]
                  : [],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(emoji, style: const TextStyle(fontSize: 14)),
                const SizedBox(width: 5),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _mono(
                          11.5,
                          weight: FontWeight.w700,
                          color: active
                              ? Colors.white
                              : AppColors.textDark.withValues(alpha: 0.45),
                        ),
                      ),
                      Text(
                        desc,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: _body(
                          8.5,
                          weight: FontWeight.w500,
                          color: active
                              ? Colors.white.withValues(alpha: 0.75)
                              : AppColors.textDark.withValues(alpha: 0.3),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // ── Input Field, konsisten dengan LoginPage ────────────────
  Widget _inputField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    required Color roleColor,
    TextInputType keyboardType = TextInputType.text,
    bool obscure = false,
    Widget? suffix,
  }) {
    return TextField(
      controller: controller,
      obscureText: obscure,
      keyboardType: keyboardType,
      style: _body(15, color: AppColors.textDark, weight: FontWeight.w600),
      cursorColor: roleColor,
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: _body(14, color: AppColors.textLight.withValues(alpha: 0.9)),
        prefixIcon: Icon(icon, color: roleColor, size: 18),
        suffixIcon: suffix,
        filled: true,
        fillColor: AppColors.pageBg.withValues(alpha: 0.6),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 10,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.surfaceBlue),
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppColors.surfaceBlue),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: roleColor, width: 1.5),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════
//  WAVE CLIPPER — sama seperti di LoginPage
// ══════════════════════════════════════════════════════════════
class _WaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final path = Path();
    path.lineTo(0, size.height - 46);
    path.quadraticBezierTo(
      size.width * 0.25,
      size.height,
      size.width * 0.52,
      size.height - 28,
    );
    path.quadraticBezierTo(
      size.width * 0.78,
      size.height - 58,
      size.width,
      size.height - 18,
    );
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}

// ══════════════════════════════════════════════════════════════
//  TOMBOL GRADIENT DENGAN EFEK TEKAN — radius disamakan dengan LoginPage (16)
// ══════════════════════════════════════════════════════════════
class _PressableButton extends StatefulWidget {
  final Widget child;
  final VoidCallback? onPressed;
  final List<Color> gradientColors;
  final double height;

  const _PressableButton({
    required this.child,
    required this.onPressed,
    required this.gradientColors,
    this.height = 52,
  });

  @override
  State<_PressableButton> createState() => _PressableButtonState();
}

class _PressableButtonState extends State<_PressableButton> {
  double _scale = 1.0;

  void _setScale(double v) {
    if (mounted) setState(() => _scale = v);
  }

  @override
  Widget build(BuildContext context) {
    final bool disabled = widget.onPressed == null;

    return GestureDetector(
      onTapDown: disabled ? null : (_) => _setScale(0.96),
      onTapUp: disabled ? null : (_) => _setScale(1.0),
      onTapCancel: disabled ? null : () => _setScale(1.0),
      onTap: widget.onPressed,
      child: AnimatedScale(
        scale: _scale,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOut,
        child: Opacity(
          opacity: disabled ? 0.6 : 1.0,
          child: Container(
            width: double.infinity,
            height: widget.height,
            alignment: Alignment.center,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: LinearGradient(
                colors: widget.gradientColors,
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
              boxShadow: disabled
                  ? []
                  : [
                      BoxShadow(
                        color: widget.gradientColors.last.withValues(
                          alpha: 0.35,
                        ),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
            ),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

// ══════════════════════════════════════════════════════════════
//  DOTTED RING PAINTER — sama seperti di LoginPage
// ══════════════════════════════════════════════════════════════
class _DottedRingPainter extends CustomPainter {
  final double radius;
  final Color color;
  _DottedRingPainter({required this.radius, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    const dotCount = 30;
    final paint = Paint()..color = color;
    for (int i = 0; i < dotCount; i++) {
      final angle = (2 * pi / dotCount) * i;
      final dotCenter = center + Offset(cos(angle), sin(angle)) * radius;
      canvas.drawCircle(dotCenter, 1.9, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _DottedRingPainter oldDelegate) =>
      oldDelegate.color != color;
}

// ══════════════════════════════════════════════════════════════
//  ORB MODEL & PAINTER — sama seperti di LoginPage
// ══════════════════════════════════════════════════════════════
class _Orb {
  late double x, y, radius, speedX, speedY, opacity;
  _Orb({required Random rng, required int index}) {
    x = rng.nextDouble();
    y = rng.nextDouble();
    radius = rng.nextDouble() * 22 + 10;
    speedX = (rng.nextDouble() - 0.5) * 0.18;
    speedY = (rng.nextDouble() - 0.5) * 0.18;
    opacity = rng.nextDouble() * 0.12 + 0.05;
  }
}

class _OrbPainter extends CustomPainter {
  final List<_Orb> orbs;
  final double t;
  _OrbPainter(this.orbs, this.t);

  @override
  void paint(Canvas canvas, Size size) {
    for (int i = 0; i < orbs.length; i++) {
      final o = orbs[i];
      final dx = (o.x + o.speedX * t) % 1.0 * size.width;
      final dy = (o.y + o.speedY * t * 0.5) % 1.0 * size.height;
      final pulse = 0.75 + 0.25 * sin(t * 2 * pi + i * 1.3);

      canvas.drawCircle(
        Offset(dx, dy),
        o.radius * pulse,
        Paint()
          ..color = Colors.white.withValues(alpha: o.opacity * pulse)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
      );
    }
  }

  @override
  bool shouldRepaint(_OrbPainter old) => true;
}

// ══════════════════════════════════════════════════════════════
//  PARTICLE MODEL & PAINTER — sama seperti di LoginPage
// ══════════════════════════════════════════════════════════════
class _Particle {
  late double x, y, radius, speed, opacity, twinkleOffset;
  _Particle({required Random rng}) {
    x = rng.nextDouble();
    y = rng.nextDouble();
    radius = rng.nextDouble() * 1.2 + 0.6;
    speed = rng.nextDouble() * 0.005 + 0.002;
    opacity = rng.nextDouble() * 0.5 + 0.2;
    twinkleOffset = rng.nextDouble() * 2 * pi;
  }
}

class _ParticlePainter extends CustomPainter {
  final List<_Particle> particles;
  final double t;
  _ParticlePainter(this.particles, this.t);

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in particles) {
      final dx = p.x * size.width;
      final dy = (p.y + p.speed * t * 4) % 1.0 * size.height;
      final twinkle = 0.4 + 0.6 * sin(t * 2 * pi * 2 + p.twinkleOffset);
      final alpha = (p.opacity * twinkle).clamp(0.0, 1.0);

      if (alpha < 0.05) continue;

      canvas.drawCircle(
        Offset(dx, dy),
        p.radius,
        Paint()..color = Colors.white.withValues(alpha: alpha),
      );
    }
  }

  @override
  bool shouldRepaint(_ParticlePainter old) => true;
}
