import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:webview_flutter/webview_flutter.dart';

// ════════════════════════════════════════════════════════
// PALET WARNA
// ════════════════════════════════════════════════════════
class _VideoColors {
  static const paper = Color(0xFFFBF9F4);
  static const paperDark = Color(0xFF15191A);
  static const ink = Color(0xFF1F2A2B);
  static const inkSoft = Color(0xFF5C6B6C);
  static const chalkboard = Color(0xFF2D6A6E);
  static const honey = Color(0xFFD9A23B);
  static const terracotta = Color(0xFFC0533E);
  static const cardDark = Color(0xFF1E2526);
  static const cinemaRed = Color(0xFFB03A2E);

  // Warna header biru tua (dipakai khusus untuk gradient header
  // KelolaVideoPage, terpisah dari `chalkboard` hijau yang masih
  // dipakai di tempat lain seperti KelolaMateriPage).
  static const headerBlue = Color(0xFF15356B);
  static const headerBlueDeep = Color(0xFF0A0E27);
}

// ════════════════════════════════════════════════════════
// HELPER
// ════════════════════════════════════════════════════════
String? extractYoutubeId(String url) {
  final patterns = [
    RegExp(r'youtube\.com/watch\?v=([a-zA-Z0-9_-]{11})'),
    RegExp(r'youtu\.be/([a-zA-Z0-9_-]{11})'),
    RegExp(r'youtube\.com/embed/([a-zA-Z0-9_-]{11})'),
  ];
  for (final pattern in patterns) {
    final match = pattern.firstMatch(url);
    if (match != null) return match.group(1);
  }
  return null;
}

String youtubeThumbnail(String videoId) =>
    'https://img.youtube.com/vi/$videoId/hqdefault.jpg';

// ════════════════════════════════════════════════════════
// MODEL — disesuaikan dengan field Firestore
// ════════════════════════════════════════════════════════
class VideoModel {
  final String id; // document ID dari Firestore
  final String judulVideo;
  final String deskripsi;
  final String videoUrl;
  final String durasi; // String, meskipun di DB int – dikonversi
  final int urutan;
  final Timestamp? createdAt; // dari field 'createdat'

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
    return id != null ? youtubeThumbnail(id) : '';
  }

  factory VideoModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? <String, dynamic>{};
    return VideoModel(
      id: doc.id,
      // Semua field diubah ke String dengan .toString() agar aman
      judulVideo: (d['judul_video']?.toString() ?? '').trim(),
      deskripsi: (d['deskripsi']?.toString() ?? '').trim(),
      videoUrl: (d['video_url']?.toString() ?? '').trim(),
      durasi: (d['durasi']?.toString() ?? '').trim(), // konversi int->String
      urutan: (d['urutan'] as num?)?.toInt() ?? 0,
      createdAt:
          d['createdat'] as Timestamp?, // perhatikan nama field 'createdat'
    );
  }

  Map<String, dynamic> toCreateMap() => {
    'judul_video': judulVideo,
    'deskripsi': deskripsi,
    'video_url': videoUrl,
    'durasi': durasi, // disimpan sebagai String, tapi jika mau int bisa parse
    'urutan': urutan,
    'createdat': FieldValue.serverTimestamp(), // sesuai nama field di DB
  };

  Map<String, dynamic> toUpdateMap() => {
    'judul_video': judulVideo,
    'deskripsi': deskripsi,
    'video_url': videoUrl,
    'durasi': durasi,
    'urutan': urutan,
    'updated_at': FieldValue.serverTimestamp(), // tambahan opsional
  };
}

// ════════════════════════════════════════════════════════
// REPOSITORY
// ════════════════════════════════════════════════════════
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

  Future<void> tambah(VideoModel v) => _col.add(v.toCreateMap());

  Future<void> update(String id, VideoModel v) =>
      _col.doc(id).update(v.toUpdateMap());

  Future<void> hapus(String id) => _col.doc(id).delete();
}

// ════════════════════════════════════════════════════════
// FORM RESULT
// ════════════════════════════════════════════════════════
class VideoFormResult {
  final String judulVideo;
  final String deskripsi;
  final String videoUrl;
  final String durasi;
  final int urutan;

  const VideoFormResult({
    required this.judulVideo,
    required this.deskripsi,
    required this.videoUrl,
    required this.durasi,
    required this.urutan,
  });
}

// ════════════════════════════════════════════════════════
// FORM DIALOG
// ════════════════════════════════════════════════════════
class _VideoFormDialog extends StatefulWidget {
  const _VideoFormDialog({this.initial});

  final VideoModel? initial;

  static Future<VideoFormResult?> show(
    BuildContext context, {
    VideoModel? initial,
  }) {
    return showDialog<VideoFormResult>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _VideoFormDialog(initial: initial),
    );
  }

  @override
  State<_VideoFormDialog> createState() => _VideoFormDialogState();
}

class _VideoFormDialogState extends State<_VideoFormDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _judulCtrl;
  late final TextEditingController _deskripsiCtrl;
  late final TextEditingController _youtubeCtrl;
  late final TextEditingController _durasiCtrl;
  late final TextEditingController _urutanCtrl;

  bool _saving = false;
  String? _previewId;

  bool get _isEdit => widget.initial != null;

  @override
  void initState() {
    super.initState();
    final v = widget.initial;
    _judulCtrl = TextEditingController(text: v?.judulVideo ?? '');
    _deskripsiCtrl = TextEditingController(text: v?.deskripsi ?? '');
    _youtubeCtrl = TextEditingController(text: v?.videoUrl ?? '');
    _durasiCtrl = TextEditingController(text: v?.durasi ?? '');
    _urutanCtrl = TextEditingController(text: (v?.urutan ?? 0).toString());

    _previewId = extractYoutubeId(v?.videoUrl ?? '');
    _youtubeCtrl.addListener(_onYoutubeUrlChanged);
  }

  void _onYoutubeUrlChanged() {
    final id = extractYoutubeId(_youtubeCtrl.text);
    if (id != _previewId) {
      setState(() => _previewId = id);
    }
  }

  @override
  void dispose() {
    _youtubeCtrl.removeListener(_onYoutubeUrlChanged);
    _judulCtrl.dispose();
    _deskripsiCtrl.dispose();
    _youtubeCtrl.dispose();
    _durasiCtrl.dispose();
    _urutanCtrl.dispose();
    super.dispose();
  }

  String? _validateRequired(String? v, String fieldName) {
    if (v == null || v.trim().isEmpty) return '$fieldName harus diisi';
    return null;
  }

  String? _validateYoutubeUrl(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) return 'URL YouTube harus diisi';
    final id = extractYoutubeId(trimmed);
    if (id == null) {
      return 'URL tidak dikenali. Contoh:\nhttps://youtu.be/XXXX atau ?v=XXXX';
    }
    return null;
  }

  Future<void> _onSave() async {
    if (_saving) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _saving = true);

    final result = VideoFormResult(
      judulVideo: _judulCtrl.text.trim(),
      deskripsi: _deskripsiCtrl.text.trim(),
      videoUrl: _youtubeCtrl.text.trim(),
      durasi: _durasiCtrl.text.trim(),
      urutan: int.tryParse(_urutanCtrl.text) ?? 0,
    );

    if (mounted) Navigator.of(context).pop(result);
  }

  InputDecoration _dec({required String label, String? hint, IconData? icon}) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: icon != null
          ? Icon(icon, color: _VideoColors.chalkboard, size: 20)
          : null,
      filled: true,
      fillColor: _VideoColors.paper,
      labelStyle: GoogleFonts.poppins(
        fontSize: 13,
        color: _VideoColors.inkSoft,
      ),
      hintStyle: GoogleFonts.poppins(
        fontSize: 13,
        color: _VideoColors.inkSoft.withValues(alpha: 0.6),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.grey.withValues(alpha: 0.25)),
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: Colors.grey.withValues(alpha: 0.25)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: _VideoColors.chalkboard,
          width: 1.6,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: _VideoColors.terracotta),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: _VideoColors.terracotta,
          width: 1.6,
        ),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Container(
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 14),
        constraints: const BoxConstraints(maxWidth: 480),
        decoration: BoxDecoration(
          color: isDark ? _VideoColors.cardDark : Colors.white,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // Header
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [_VideoColors.cinemaRed, Color(0xFF7B1F17)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        _isEdit
                            ? Icons.video_settings_rounded
                            : Icons.video_library_rounded,
                        color: Colors.white,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _isEdit ? 'Edit Video' : 'Tambah Video Baru',
                            style: GoogleFonts.poppins(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: isDark ? Colors.white : _VideoColors.ink,
                            ),
                          ),
                          Text(
                            _isEdit
                                ? 'Perbarui informasi video pembelajaran'
                                : 'Lengkapi detail video untuk siswa',
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              color: _VideoColors.inkSoft,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Preview thumbnail
                if (_previewId != null) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Image.network(
                          youtubeThumbnail(_previewId!),
                          height: 160,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (context, error, stackTrace) =>
                              Container(
                                height: 160,
                                color: Colors.grey.shade200,
                                child: const Icon(
                                  Icons.broken_image_rounded,
                                  color: Colors.grey,
                                  size: 40,
                                ),
                              ),
                        ),
                        Container(
                          width: 52,
                          height: 52,
                          decoration: BoxDecoration(
                            color: _VideoColors.cinemaRed.withValues(
                              alpha: 0.9,
                            ),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.play_arrow_rounded,
                            color: Colors.white,
                            size: 30,
                          ),
                        ),
                        Positioned(
                          top: 8,
                          right: 8,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.6),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              'Preview',
                              style: GoogleFonts.poppins(
                                fontSize: 10,
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                ],

                // Field-form
                TextFormField(
                  controller: _judulCtrl,
                  style: GoogleFonts.poppins(fontSize: 14),
                  decoration: _dec(
                    label: 'Judul Video',
                    icon: Icons.title_rounded,
                  ).copyWith(counterText: ''),
                  maxLength: 150,
                  textInputAction: TextInputAction.next,
                  validator: (v) => _validateRequired(v, 'Judul video'),
                  enabled: !_saving,
                ),
                const SizedBox(height: 14),

                TextFormField(
                  controller: _deskripsiCtrl,
                  style: GoogleFonts.poppins(fontSize: 14),
                  decoration: _dec(
                    label: 'Deskripsi',
                    icon: Icons.short_text_rounded,
                  ),
                  maxLines: 3,
                  textInputAction: TextInputAction.next,
                  enabled: !_saving,
                ),
                const SizedBox(height: 14),

                TextFormField(
                  controller: _youtubeCtrl,
                  style: GoogleFonts.poppins(fontSize: 14),
                  decoration: _dec(
                    label: 'URL YouTube',
                    hint: 'https://youtu.be/xxxxx atau ?v=xxxxx',
                    icon: Icons.smart_display_rounded,
                  ),
                  keyboardType: TextInputType.url,
                  textInputAction: TextInputAction.next,
                  validator: _validateYoutubeUrl,
                  enabled: !_saving,
                ),
                const SizedBox(height: 14),

                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _durasiCtrl,
                        style: GoogleFonts.poppins(fontSize: 14),
                        decoration: _dec(
                          label: 'Durasi',
                          hint: '12:34',
                          icon: Icons.timer_rounded,
                        ),
                        textInputAction: TextInputAction.next,
                        validator: (v) => _validateRequired(v, 'Durasi'),
                        enabled: !_saving,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _urutanCtrl,
                        style: GoogleFonts.poppins(fontSize: 14),
                        decoration: _dec(
                          label: 'Urutan',
                          hint: '1',
                          icon: Icons.sort_rounded,
                        ),
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        enabled: !_saving,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),

                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: _saving
                            ? null
                            : () => Navigator.pop(context),
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: BorderSide(
                              color: Colors.grey.withValues(alpha: 0.3),
                            ),
                          ),
                        ),
                        child: Text(
                          'Batal',
                          style: GoogleFonts.poppins(
                            fontWeight: FontWeight.w600,
                            color: _VideoColors.inkSoft,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _saving ? null : _onSave,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _VideoColors.chalkboard,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: _saving
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(
                                _isEdit ? 'Update' : 'Simpan',
                                style: GoogleFonts.poppins(
                                  fontWeight: FontWeight.w600,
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
      ),
    );
  }
}

// ════════════════════════════════════════════════════════
// HALAMAN UTAMA
// ════════════════════════════════════════════════════════
class KelolaVideoPage extends StatefulWidget {
  const KelolaVideoPage({super.key});

  @override
  State<KelolaVideoPage> createState() => _KelolaVideoPageState();
}

class _KelolaVideoPageState extends State<KelolaVideoPage> {
  final VideoRepository _repo = VideoRepository();

  Future<void> _tambah() async {
    final result = await _VideoFormDialog.show(context);
    if (result == null) return;
    try {
      await _repo.tambah(
        VideoModel(
          id: '',
          judulVideo: result.judulVideo,
          deskripsi: result.deskripsi,
          videoUrl: result.videoUrl,
          durasi: result.durasi,
          urutan: result.urutan,
        ),
      );
      _snack('Video berhasil ditambahkan', icon: Icons.check_circle_rounded);
    } catch (e) {
      _snack('Gagal menyimpan video: $e', isError: true);
    }
  }

  Future<void> _edit(VideoModel v) async {
    final result = await _VideoFormDialog.show(context, initial: v);
    if (result == null) return;
    try {
      await _repo.update(
        v.id,
        VideoModel(
          id: v.id,
          judulVideo: result.judulVideo,
          deskripsi: result.deskripsi,
          videoUrl: result.videoUrl,
          durasi: result.durasi,
          urutan: result.urutan,
        ),
      );
      _snack('Video berhasil diupdate', icon: Icons.check_circle_rounded);
    } catch (e) {
      _snack('Gagal mengupdate video: $e', isError: true);
    }
  }

  Future<void> _hapus(VideoModel v) async {
    final confirmed = await _confirmHapus(v.judulVideo);
    if (confirmed != true) return;
    try {
      await _repo.hapus(v.id);
      _snack('Video berhasil dihapus', icon: Icons.check_circle_rounded);
    } catch (e) {
      _snack('Gagal menghapus video: $e', isError: true);
    }
  }

  Future<bool?> _confirmHapus(String judul) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: _VideoColors.terracotta.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.delete_outline_rounded,
                  color: _VideoColors.terracotta,
                  size: 28,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Hapus Video Ini?',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: _VideoColors.ink,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '"$judul" akan dihapus permanen dan tidak bisa dikembalikan.',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  color: _VideoColors.inkSoft,
                  height: 1.4,
                ),
              ),
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                          side: BorderSide(
                            color: Colors.grey.withValues(alpha: 0.3),
                          ),
                        ),
                      ),
                      child: Text(
                        'Batal',
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.w600,
                          color: _VideoColors.inkSoft,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _VideoColors.terracotta,
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      onPressed: () => Navigator.pop(ctx, true),
                      child: Text(
                        'Hapus',
                        style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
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

  void _snack(String msg, {bool isError = false, IconData? icon}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError
            ? _VideoColors.terracotta
            : _VideoColors.headerBlueDeep,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        content: Row(
          children: [
            Icon(
              icon ?? Icons.error_outline_rounded,
              color: Colors.white,
              size: 18,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                msg,
                style: GoogleFonts.poppins(fontSize: 13, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Header gradient BIRU TUA, disamakan gayanya dengan
  // KelolaMateriPage (back button bulat, badge ikon kanan atas, judul +
  // subtitle, kartu statistik "Total Video"), tapi memakai palet
  // `headerBlue` -> `headerBlueDeep` alih-alih hijau papan tulis. ──
  Widget _buildHeader(BuildContext context, List<VideoModel> list) {
    final total = list.length;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [_VideoColors.headerBlue, _VideoColors.headerBlueDeep],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0x330A1E42),
            blurRadius: 16,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: IconButton(
                  icon: const Icon(
                    Icons.arrow_back_ios_new_rounded,
                    color: Colors.white,
                    size: 16,
                  ),
                  onPressed: () => Navigator.maybePop(context),
                  padding: const EdgeInsets.all(8),
                  constraints: const BoxConstraints(),
                ),
              ),
              const Spacer(),
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.video_library_rounded,
                  color: Colors.white,
                  size: 18,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Kelola Video',
            style: GoogleFonts.poppins(
              color: Colors.white,
              fontSize: 21,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
              height: 1.15,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Kelola video pembelajaran untuk siswa Anda di sini.',
            style: GoogleFonts.poppins(
              color: Colors.white.withValues(alpha: 0.75),
              fontSize: 12.5,
              fontWeight: FontWeight.w400,
            ),
          ),
          const SizedBox(height: 14),
          _buildStatCard(
            icon: Icons.video_library_rounded,
            label: 'Total Video',
            value: '$total',
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(icon, color: Colors.white.withValues(alpha: 0.85), size: 13),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.poppins(
                    color: Colors.white.withValues(alpha: 0.85),
                    fontSize: 11,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: GoogleFonts.poppins(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.3,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? _VideoColors.paperDark : _VideoColors.paper,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _tambah,
        backgroundColor: _VideoColors.honey,
        foregroundColor: _VideoColors.ink,
        elevation: 2,
        icon: const Icon(Icons.add_rounded),
        label: Text(
          'Video Baru',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: StreamBuilder<List<VideoModel>>(
          stream: _repo.watchVideo(),
          builder: (context, snapshot) {
            final list = snapshot.data ?? const <VideoModel>[];

            return Column(
              children: [
                _buildHeader(context, list),
                Expanded(
                  child: Builder(
                    builder: (context) {
                      if (snapshot.hasError) {
                        return _ErrorState(message: '${snapshot.error}');
                      }
                      if (!snapshot.hasData) {
                        return const Center(
                          child: CircularProgressIndicator(
                            color: _VideoColors.headerBlue,
                          ),
                        );
                      }
                      if (list.isEmpty) return const _EmptyState();

                      return ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                        itemCount: list.length,
                        itemBuilder: (_, i) => _VideoCard(
                          video: list[i],
                          isDark: isDark,
                          onEdit: () => _edit(list[i]),
                          onDelete: () => _hapus(list[i]),
                        ),
                      );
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
}

// ════════════════════════════════════════════════════════
// KARTU VIDEO
// ════════════════════════════════════════════════════════
class _VideoCard extends StatelessWidget {
  final VideoModel video;
  final bool isDark;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _VideoCard({
    required this.video,
    required this.isDark,
    required this.onEdit,
    required this.onDelete,
  });

  /// Buka halaman player YouTube inline di dalam aplikasi.
  /// Guru bisa menonton video yang sudah di-CRUD tanpa keluar dari aplikasi.
  void _bukaVideo(BuildContext context) {
    final id = extractYoutubeId(video.videoUrl);
    if (id == null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('URL video tidak valid')));
      return;
    }

    Navigator.of(
      context,
    ).push(MaterialPageRoute(builder: (_) => _VideoPlayerPage(video: video)));
  }

  @override
  Widget build(BuildContext context) {
    final thumbnail = video.resolvedThumbnail;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: isDark ? _VideoColors.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: _VideoColors.chalkboard.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () => _bukaVideo(context),
        child: IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Thumbnail
              ClipRRect(
                borderRadius: const BorderRadius.horizontal(
                  left: Radius.circular(20),
                ),
                child: SizedBox(
                  width: 90,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      thumbnail.isNotEmpty
                          ? Image.network(
                              thumbnail,
                              fit: BoxFit.cover,
                              errorBuilder: (context, error, stackTrace) =>
                                  Container(
                                    color: _VideoColors.chalkboard.withValues(
                                      alpha: 0.15,
                                    ),
                                    child: const Icon(
                                      Icons.smart_display_rounded,
                                      color: _VideoColors.chalkboard,
                                      size: 30,
                                    ),
                                  ),
                            )
                          : Container(
                              color: _VideoColors.chalkboard.withValues(
                                alpha: 0.15,
                              ),
                              child: const Icon(
                                Icons.smart_display_rounded,
                                color: _VideoColors.chalkboard,
                                size: 30,
                              ),
                            ),
                      Container(color: Colors.black.withValues(alpha: 0.35)),
                      Center(
                        child: Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: _VideoColors.cinemaRed.withValues(
                              alpha: 0.9,
                            ),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.play_arrow_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                      Positioned(
                        top: 6,
                        right: 6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: _VideoColors.honey,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            '${video.urutan}',
                            style: GoogleFonts.poppins(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                      if (video.durasi.isNotEmpty)
                        Positioned(
                          bottom: 6,
                          right: 4,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 5,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.7),
                              borderRadius: BorderRadius.circular(5),
                            ),
                            child: Text(
                              video.durasi,
                              style: GoogleFonts.poppins(
                                fontSize: 9,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              // Konten teks
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 12, 4, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        video.judulVideo.isNotEmpty
                            ? video.judulVideo
                            : '(Tanpa judul)',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: isDark ? Colors.white : _VideoColors.ink,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        video.deskripsi.isNotEmpty
                            ? video.deskripsi
                            : 'Belum ada deskripsi',
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: 12,
                          color: isDark
                              ? Colors.grey[400]
                              : _VideoColors.inkSoft,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Icon(
                            Icons.smart_display_rounded,
                            size: 13,
                            color: _VideoColors.cinemaRed.withValues(
                              alpha: 0.8,
                            ),
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              video.videoUrl.isNotEmpty
                                  ? video.videoUrl
                                  : 'Tidak ada URL',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.poppins(
                                fontSize: 10,
                                color: _VideoColors.cinemaRed.withValues(
                                  alpha: 0.85,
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
              // Aksi
              Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  IconButton(
                    icon: const Icon(
                      Icons.edit_rounded,
                      size: 19,
                      color: _VideoColors.chalkboard,
                    ),
                    tooltip: 'Edit video',
                    onPressed: onEdit,
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      size: 19,
                      color: _VideoColors.terracotta,
                    ),
                    tooltip: 'Hapus video',
                    onPressed: onDelete,
                  ),
                ],
              ),
              const SizedBox(width: 4),
            ],
          ),
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════
// HALAMAN PLAYER — memutar video YouTube inline di dalam app
// ════════════════════════════════════════════════════════
// Menggunakan webview_flutter secara manual (bukan youtube_player_iframe)
// dengan origin "https://www.youtube-nocookie.com". Ini fix untuk
// "Error code: 152" yang muncul di Android karena YouTube menolak
// origin "www.youtube.com" yang dipakai secara default oleh package
// youtube_player_iframe / youtube_player_flutter, walaupun video-nya
// sendiri tidak dibatasi embed oleh pemiliknya.
class _VideoPlayerPage extends StatefulWidget {
  const _VideoPlayerPage({required this.video});

  final VideoModel video;

  @override
  State<_VideoPlayerPage> createState() => _VideoPlayerPageState();
}

class _VideoPlayerPageState extends State<_VideoPlayerPage> {
  late final WebViewController _webController;
  String? _videoId;
  bool _isLoading = true;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _videoId = extractYoutubeId(widget.video.videoUrl);
    if (_videoId != null) {
      _initPlayer(_videoId!);
    }
  }

  void _initPlayer(String videoId) {
    final html = _buildPlayerHtml(videoId);

    _webController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.black)
      ..setNavigationDelegate(
        NavigationDelegate(
          // Cegah WebView berpindah ke halaman lain (mis. saat video
          // menampilkan video rekomendasi lain / link keluar) supaya
          // pengalaman tetap terkendali di dalam aplikasi.
          onNavigationRequest: (request) {
            final url = request.url;
            final isInitialFrame =
                url.startsWith('about:blank') || url.startsWith('data:');
            final isYoutubeEmbedResource =
                url.contains('youtube-nocookie.com') ||
                url.contains('youtube.com') ||
                url.contains('ytimg.com') ||
                url.contains('googlevideo.com') ||
                url.contains('doubleclick.net');
            if (isInitialFrame || isYoutubeEmbedResource) {
              return NavigationDecision.navigate;
            }
            return NavigationDecision.prevent;
          },
          onPageFinished: (_) {
            if (mounted) setState(() => _isLoading = false);
          },
          onWebResourceError: (error) {
            // Error pada resource utama (bukan sekadar resource iklan/
            // pihak ketiga yang gagal load) baru kita anggap fatal.
            if (mounted && error.isForMainFrame == true) {
              setState(() {
                _isLoading = false;
                _hasError = true;
              });
            }
          },
        ),
      )
      ..loadHtmlString(html, baseUrl: 'https://www.youtube-nocookie.com');
  }

  String _buildPlayerHtml(String videoId) {
    return '''
<!DOCTYPE html>
<html>
<head>
  <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no">
  <style>
    html, body { margin: 0; padding: 0; background: #000; height: 100%; overflow: hidden; }
    iframe { width: 100%; height: 100%; border: 0; display: block; }
  </style>
</head>
<body>
  <iframe
    src="https://www.youtube-nocookie.com/embed/$videoId?autoplay=1&playsinline=1&rel=0&modestbranding=1&fs=1"
    allow="autoplay; encrypted-media; picture-in-picture; fullscreen"
    allowfullscreen>
  </iframe>
</body>
</html>
''';
  }

  void _reload() {
    if (_videoId == null) return;
    setState(() {
      _isLoading = true;
      _hasError = false;
    });
    _initPlayer(_videoId!);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: _VideoColors.headerBlueDeep,
        foregroundColor: Colors.white,
        elevation: 0,
        title: Text(
          widget.video.judulVideo.isNotEmpty
              ? widget.video.judulVideo
              : 'Video',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      body: _videoId == null
          ? Center(
              child: Text(
                'URL video tidak dikenali',
                style: GoogleFonts.poppins(color: Colors.white70),
              ),
            )
          : SafeArea(
              child: Column(
                children: [
                  AspectRatio(
                    aspectRatio: 16 / 9,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        if (!_hasError)
                          WebViewWidget(controller: _webController),
                        if (_isLoading && !_hasError)
                          const CircularProgressIndicator(
                            color: Colors.white70,
                          ),
                        if (_hasError)
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.error_outline_rounded,
                                color: Colors.white70,
                                size: 40,
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'Video gagal dimuat.\nPeriksa koneksi internet lalu coba lagi.',
                                textAlign: TextAlign.center,
                                style: GoogleFonts.poppins(
                                  color: Colors.white70,
                                  fontSize: 13,
                                  height: 1.4,
                                ),
                              ),
                              const SizedBox(height: 16),
                              ElevatedButton.icon(
                                onPressed: _reload,
                                icon: const Icon(
                                  Icons.refresh_rounded,
                                  size: 18,
                                ),
                                label: const Text('Coba Lagi'),
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: _VideoColors.headerBlue,
                                  foregroundColor: Colors.white,
                                ),
                              ),
                            ],
                          ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.video.judulVideo.isNotEmpty
                                ? widget.video.judulVideo
                                : '(Tanpa judul)',
                            style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 8),
                          if (widget.video.durasi.isNotEmpty)
                            Row(
                              children: [
                                const Icon(
                                  Icons.timer_rounded,
                                  size: 14,
                                  color: Colors.white54,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  widget.video.durasi,
                                  style: GoogleFonts.poppins(
                                    color: Colors.white54,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          const SizedBox(height: 14),
                          Text(
                            widget.video.deskripsi.isNotEmpty
                                ? widget.video.deskripsi
                                : 'Belum ada deskripsi',
                            style: GoogleFonts.poppins(
                              color: Colors.white70,
                              fontSize: 13,
                              height: 1.6,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}

// ════════════════════════════════════════════════════════
// EMPTY & ERROR STATE
// ════════════════════════════════════════════════════════
class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                color: _VideoColors.cinemaRed.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.video_library_outlined,
                size: 40,
                color: _VideoColors.cinemaRed,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Belum Ada Video',
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: _VideoColors.ink,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Studio masih kosong. Ketuk "Video Baru" untuk menambahkan video pembelajaran pertama.',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 13,
                color: _VideoColors.inkSoft,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  const _ErrorState({required this.message});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              size: 40,
              color: _VideoColors.terracotta,
            ),
            const SizedBox(height: 14),
            Text(
              'Gagal Memuat Video',
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: _VideoColors.ink,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 12,
                color: _VideoColors.inkSoft,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
