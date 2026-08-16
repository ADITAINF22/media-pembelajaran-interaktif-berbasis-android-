import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:syncfusion_flutter_pdfviewer/pdfviewer.dart';
import 'package:media_pembelajaran/Siswa/materi/stub_web_pdf.dart'
    if (dart.library.html) 'package:media_pembelajaran/Siswa/materi/web_pdf_view.dart';

// ════════════════════════════════════════════════════════
// PALET WARNA — terinspirasi papan tulis & kertas kelas
// ════════════════════════════════════════════════════════
class _MateriColors {
  static const paper = Color(0xFFFBF9F4); // latar utama, kertas hangat
  static const paperDark = Color(0xFF15191A); // latar dark mode
  static const ink = Color(0xFF1F2A2B); // teks utama
  static const inkSoft = Color(0xFF5C6B6C); // teks sekunder
  static const chalkboard = Color(0xFF2D6A6E); // hijau papan tulis (primer)
  static const chalkboardDeep = Color(0xFF1F4D50); // gradient deep
  static const honey = Color(0xFFD9A23B); // aksen urutan/highlight
  static const terracotta = Color(0xFFC0533E); // aksi hapus/destruktif
  static const cardDark = Color(0xFF1E2526);
}

String _normalizeFileUrl(String url) => url.trim();

// ════════════════════════════════════════════════════════
// HELPER — mengubah link Google Drive jadi direct-download & cache
String getDirectDownloadUrl(String url) {
  final regExp = RegExp(r'/file/d/([a-zA-Z0-9_-]+)');
  final match = regExp.firstMatch(url);
  if (match != null) {
    final fileId = match.group(1);
    return "https://drive.google.com/uc?export=download&id=$fileId";
  }
  return url;
}

String _generateCacheFileName(String url) {
  final bytes = utf8.encode(url);
  final hash = sha256.convert(bytes);
  return "materi_admin_$hash.pdf";
}

class PdfFetchException implements Exception {
  final String message;
  PdfFetchException(this.message);

  @override
  String toString() => message;
}

Future<bool> _cachedFileIsValid(String filePath) async {
  try {
    final file = File(filePath);
    if (!await file.exists()) return false;
    final size = await file.length();
    return size > 0;
  } catch (_) {
    return false;
  }
}

/// Mengembalikan path file lokal siap dibaca `SfPdfViewer.file`.
/// Kalau sudah ada di cache dan valid, langsung dipakai tanpa unduh
/// ulang. Kalau belum ada, diunduh dulu lewat Dio (persis seperti
/// halaman siswa) baru disimpan ke cache.
Future<String> fetchPdfFile(
  String url, {
  void Function(double progress)? onProgress,
  CancelToken? cancelToken,
}) async {
  try {
    final dir = await getApplicationDocumentsDirectory();
    final fileName = _generateCacheFileName(url);
    final filePath = "${dir.path}/$fileName";

    if (await _cachedFileIsValid(filePath)) {
      return filePath;
    }

    final downloadUrl = getDirectDownloadUrl(url);

    await Dio().download(
      downloadUrl,
      filePath,
      cancelToken: cancelToken,
      onReceiveProgress: (received, total) {
        if (total != -1 && onProgress != null) {
          onProgress(received / total);
        }
      },
    );

    final ok = await _cachedFileIsValid(filePath);
    if (!ok) {
      final partial = File(filePath);
      if (await partial.exists()) await partial.delete();
      throw PdfFetchException('Gagal memuat dokumen materi.');
    }

    return filePath;
  } on PdfFetchException {
    rethrow;
  } catch (e) {
    if (e is DioException && CancelToken.isCancel(e)) rethrow;
    throw PdfFetchException('Gagal memuat dokumen materi.');
  }
}

// ════════════════════════════════════════════════════════
// MODEL — representasi satu dokumen Materi
// ════════════════════════════════════════════════════════
class MateriModel {
  final String id; // document ID dari Firestore (bukan field manual)
  final String judul;
  final String deskripsi;
  final String fileUrl;
  final int urutan;
  final Timestamp? createdAt;

  const MateriModel({
    required this.id,
    required this.judul,
    required this.deskripsi,
    required this.fileUrl,
    required this.urutan,
    this.createdAt,
  });

  /// Aman terhadap field yang null/missing (dokumen lama, dsb).
  factory MateriModel.fromDoc(DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data() ?? <String, dynamic>{};
    return MateriModel(
      id: doc.id,
      judul: (data['judul_materi'] as String?)?.trim() ?? '',
      deskripsi: (data['deskripsi'] as String?)?.trim() ?? '',
      fileUrl: (data['file_materi'] as String?)?.trim() ?? '',
      urutan: (data['urutan'] as num?)?.toInt() ?? 0,
      createdAt: data['created_at'] as Timestamp?,
    );
  }

  /// Materi dianggap "lengkap" kalau sudah punya deskripsi & lampiran PDF.
  bool get isLengkap => deskripsi.isNotEmpty && fileUrl.isNotEmpty;

  Map<String, dynamic> toCreateMap() {
    return {
      'judul_materi': judul,
      'deskripsi': deskripsi,
      'file_materi': _normalizeFileUrl(fileUrl),
      'urutan': urutan,
      'created_at': FieldValue.serverTimestamp(),
    };
  }

  Map<String, dynamic> toUpdateMap() {
    return {
      'judul_materi': judul,
      'deskripsi': deskripsi,
      'file_materi': _normalizeFileUrl(fileUrl),
      'urutan': urutan,
      'updated_at': FieldValue.serverTimestamp(),
    };
  }
}

// ════════════════════════════════════════════════════════
// REPOSITORY — semua akses Firestore terkait Materi
// ════════════════════════════════════════════════════════
class MateriRepository {
  MateriRepository({FirebaseFirestore? firestore})
    : _firestore = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _firestore;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection('materi');

  Stream<List<MateriModel>> watchMateri() {
    return _collection
        .orderBy('urutan')
        .snapshots()
        .map((snap) => snap.docs.map(MateriModel.fromDoc).toList());
  }

  Future<void> tambah(MateriModel materi) {
    return _collection.add(materi.toCreateMap());
  }

  Future<void> update(String docId, MateriModel materi) {
    return _collection.doc(docId).update(materi.toUpdateMap());
  }

  Future<void> hapus(String docId) {
    return _collection.doc(docId).delete();
  }
}

// ════════════════════════════════════════════════════════
// FORM DIALOG — reusable untuk tambah & edit
// ════════════════════════════════════════════════════════
class MateriFormResult {
  final String judul;
  final String deskripsi;
  final String fileUrl;
  final int urutan;

  const MateriFormResult({
    required this.judul,
    required this.deskripsi,
    required this.fileUrl,
    required this.urutan,
  });
}

class _MateriFormDialog extends StatefulWidget {
  const _MateriFormDialog({this.initial});

  /// Jika null -> mode "Tambah". Jika tidak null -> mode "Edit".
  final MateriModel? initial;

  static Future<MateriFormResult?> show(
    BuildContext context, {
    MateriModel? initial,
  }) {
    return showDialog<MateriFormResult>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _MateriFormDialog(initial: initial),
    );
  }

  @override
  State<_MateriFormDialog> createState() => _MateriFormDialogState();
}

class _MateriFormDialogState extends State<_MateriFormDialog> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _judulController;
  late final TextEditingController _deskripsiController;
  late final TextEditingController _pdfUrlController;
  late final TextEditingController _urutanController;

  bool _saving = false;

  bool get _isEdit => widget.initial != null;

  @override
  void initState() {
    super.initState();
    final initial = widget.initial;
    _judulController = TextEditingController(text: initial?.judul ?? '');
    _deskripsiController = TextEditingController(
      text: initial?.deskripsi ?? '',
    );
    _pdfUrlController = TextEditingController(text: initial?.fileUrl ?? '');
    _urutanController = TextEditingController(
      text: (initial?.urutan ?? 0).toString(),
    );
  }

  @override
  void dispose() {
    // WAJIB: cegah memory leak. Controller yang tidak di-dispose akan
    // tetap hidup di memory selama state lain mereferensikannya.
    _judulController.dispose();
    _deskripsiController.dispose();
    _pdfUrlController.dispose();
    _urutanController.dispose();
    super.dispose();
  }

  String? _validateJudul(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Judul harus diisi';
    }
    if (value.trim().length > 150) {
      return 'Judul maksimal 150 karakter';
    }
    return null;
  }

  String? _validatePdfUrl(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Link URL PDF harus diisi';
    }
    final uri = Uri.tryParse(trimmed);
    final isValid =
        uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;
    if (!isValid) {
      return 'Masukkan URL yang valid (harus diawali https://)';
    }
    return null;
  }

  Future<void> _onSavePressed() async {
    if (_saving) return; // cegah double-submit
    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) return;

    setState(() => _saving = true);

    final result = MateriFormResult(
      judul: _judulController.text.trim(),
      deskripsi: _deskripsiController.text.trim(),
      fileUrl: _pdfUrlController.text.trim(),
      urutan: int.tryParse(_urutanController.text) ?? 0,
    );

    // Tutup dialog dengan hasil; proses simpan ke Firestore dilakukan
    // oleh pemanggil (KelolaMateriPage) supaya error handling & snackbar
    // terjadi di context halaman, bukan di context dialog yang akan ditutup.
    if (mounted) {
      Navigator.of(context).pop(result);
    }
  }

  InputDecoration _fieldDecoration({
    required String label,
    String? hint,
    IconData? icon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: icon != null
          ? Icon(icon, color: _MateriColors.chalkboard, size: 20)
          : null,
      filled: true,
      fillColor: _MateriColors.paper,
      labelStyle: GoogleFonts.poppins(
        fontSize: 13,
        color: _MateriColors.inkSoft,
      ),
      hintStyle: GoogleFonts.poppins(
        fontSize: 13,
        color: _MateriColors.inkSoft.withValues(alpha: 0.6),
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
          color: _MateriColors.chalkboard,
          width: 1.6,
        ),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Container(
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 14),
        decoration: BoxDecoration(
          color: Theme.of(context).brightness == Brightness.dark
              ? _MateriColors.cardDark
              : Colors.white,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                // ── Header dengan ikon bertema buku ──
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [
                            _MateriColors.chalkboard,
                            _MateriColors.chalkboardDeep,
                          ],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(
                        _isEdit
                            ? Icons.edit_note_rounded
                            : Icons.menu_book_rounded,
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
                            _isEdit ? 'Edit Materi' : 'Tambah Materi Baru',
                            style: GoogleFonts.poppins(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: _MateriColors.ink,
                            ),
                          ),
                          Text(
                            _isEdit
                                ? 'Perbarui isi materi pembelajaran'
                                : 'Lengkapi detail materi untuk siswa',
                            style: GoogleFonts.poppins(
                              fontSize: 12,
                              color: _MateriColors.inkSoft,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                TextFormField(
                  controller: _judulController,
                  style: GoogleFonts.poppins(fontSize: 14),
                  decoration: _fieldDecoration(
                    label: 'Judul Materi',
                    icon: Icons.title_rounded,
                  ).copyWith(counterText: ''),
                  maxLength: 150,
                  textInputAction: TextInputAction.next,
                  validator: _validateJudul,
                  enabled: !_saving,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _deskripsiController,
                  style: GoogleFonts.poppins(fontSize: 14),
                  decoration: _fieldDecoration(
                    label: 'Deskripsi',
                    icon: Icons.short_text_rounded,
                  ),
                  maxLines: 3,
                  textInputAction: TextInputAction.next,
                  enabled: !_saving,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _pdfUrlController,
                  style: GoogleFonts.poppins(fontSize: 14),
                  decoration: _fieldDecoration(
                    label: 'Link URL PDF',
                    hint: 'https://example.com/file.pdf',
                    icon: Icons.link_rounded,
                  ),
                  keyboardType: TextInputType.url,
                  textInputAction: TextInputAction.next,
                  validator: _validatePdfUrl,
                  enabled: !_saving,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _urutanController,
                  style: GoogleFonts.poppins(fontSize: 14),
                  decoration: _fieldDecoration(
                    label: 'Urutan',
                    hint: 'Contoh: 1',
                    icon: Icons.sort_rounded,
                  ),
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  enabled: !_saving,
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
                            color: _MateriColors.inkSoft,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _saving ? null : _onSavePressed,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _MateriColors.chalkboard,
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
// HALAMAN VIEWER PDF — menampilkan materi langsung di app
// ════════════════════════════════════════════════════════
// Disamakan dengan pola halaman siswa (`PdfViewerPage` di
// materi_siswa_page.dart): file diunduh dengan Dio ke Application
// Documents Directory, di-cache lewat nama file hasil hash URL, lalu
// dibuka dari file lokal (di sini pakai `SfPdfViewer.file` karena
// halaman admin sudah memakai package Syncfusion, bukan
// `flutter_pdfview`). Materi yang sudah pernah dibuka tidak diunduh
// ulang.
class _PdfViewerPage extends StatefulWidget {
  const _PdfViewerPage({required this.judul, required this.fileUrl});

  final String judul;
  final String fileUrl;

  @override
  State<_PdfViewerPage> createState() => _PdfViewerPageState();
}

class _PdfViewerPageState extends State<_PdfViewerPage> {
  String? _localPath;
  bool _isLoading = true;
  String? _errorMessage;
  double _downloadProgress = 0;
  final CancelToken _cancelToken = CancelToken();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _cancelToken.cancel('Page closed');
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _downloadProgress = 0;
    });

    try {
      final path = await fetchPdfFile(
        widget.fileUrl,
        cancelToken: _cancelToken,
        onProgress: (p) {
          if (mounted) setState(() => _downloadProgress = p);
        },
      );
      if (mounted) {
        setState(() {
          _localPath = path;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (e is DioException && CancelToken.isCancel(e)) return;
      final message = e is PdfFetchException
          ? e.message
          : 'File tidak bisa diakses. Pastikan link dibagikan dengan '
                'akses "Siapa saja yang memiliki link".';
      if (mounted) {
        setState(() {
          _errorMessage = message;
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: _MateriColors.chalkboardDeep,
        foregroundColor: Colors.white,
        title: Text(
          widget.judul.isNotEmpty ? widget.judul : 'Materi',
          style: GoogleFonts.poppins(fontSize: 15, fontWeight: FontWeight.w600),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
      body: Builder(
        builder: (context) {
          if (_isLoading) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 72,
                        height: 72,
                        child: CircularProgressIndicator(
                          value: _downloadProgress > 0
                              ? _downloadProgress
                              : null,
                          color: Colors.white,
                          strokeWidth: 4,
                        ),
                      ),
                      if (_downloadProgress > 0)
                        Text(
                          '${(_downloadProgress * 100).toInt()}%',
                          style: GoogleFonts.poppins(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Mengunduh materi...',
                    style: GoogleFonts.poppins(
                      color: Colors.white70,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            );
          }

          if (_errorMessage != null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.picture_as_pdf_outlined,
                      color: Colors.white54,
                      size: 40,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      _errorMessage!,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        color: Colors.white70,
                      ),
                    ),
                    const SizedBox(height: 18),
                    ElevatedButton.icon(
                      onPressed: _load,
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: Text(
                        'Coba Lagi',
                        style: GoogleFonts.poppins(fontWeight: FontWeight.w600),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _MateriColors.chalkboard,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          return SfPdfViewer.file(
            File(_localPath!),
            onDocumentLoadFailed: (details) {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  behavior: SnackBarBehavior.floating,
                  backgroundColor: _MateriColors.terracotta,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  content: Text(
                    'Gagal memuat PDF: ${details.description}',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      color: Colors.white,
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}

// ════════════════════════════════════════════════════════
// HALAMAN UTAMA — Kelola Materi
// ════════════════════════════════════════════════════════
class KelolaMateriPage extends StatefulWidget {
  const KelolaMateriPage({super.key});

  @override
  State<KelolaMateriPage> createState() => _KelolaMateriPageState();
}

class _KelolaMateriPageState extends State<KelolaMateriPage> {
  final MateriRepository _repository = MateriRepository();

  Future<void> _tambahMateri() async {
    final result = await _MateriFormDialog.show(context);
    if (result == null) return; // user membatalkan

    try {
      await _repository.tambah(
        MateriModel(
          id: '', // diabaikan saat create, Firestore generate otomatis
          judul: result.judul,
          deskripsi: result.deskripsi,
          fileUrl: result.fileUrl,
          urutan: result.urutan,
        ),
      );
      _showSnackBar(
        'Materi berhasil ditambahkan',
        icon: Icons.check_circle_rounded,
      );
    } catch (e) {
      _showSnackBar('Gagal menyimpan materi: $e', isError: true);
    }
  }

  Future<void> _editMateri(MateriModel materi) async {
    final result = await _MateriFormDialog.show(context, initial: materi);
    if (result == null) return;

    try {
      await _repository.update(
        materi.id,
        MateriModel(
          id: materi.id,
          judul: result.judul,
          deskripsi: result.deskripsi,
          fileUrl: result.fileUrl,
          urutan: result.urutan,
        ),
      );
      _showSnackBar(
        'Materi berhasil diupdate',
        icon: Icons.check_circle_rounded,
      );
    } catch (e) {
      _showSnackBar('Gagal mengupdate materi: $e', isError: true);
    }
  }

  Future<void> _hapusMateri(MateriModel materi) async {
    final confirmed = await _confirmHapus(materi.judul);
    if (confirmed != true) return;

    try {
      await _repository.hapus(materi.id);
      _showSnackBar(
        'Materi berhasil dihapus',
        icon: Icons.check_circle_rounded,
      );
    } catch (e) {
      _showSnackBar('Gagal menghapus materi: $e', isError: true);
    }
  }

  /// Membuka materi (PDF) langsung di dalam aplikasi.
  /// Bercabang per platform, PERSIS seperti `_bukaMateri` di halaman
  /// siswa: di web pakai `WebPdfViewPage` (iframe Google Drive preview,
  /// karena `dart:io`/`path_provider` tidak tersedia di web), di
  /// mobile/desktop pakai `_PdfViewerPage` (download+cache via Dio lalu
  /// dirender dengan SfPdfViewer).
  void _lihatMateri(MateriModel materi) {
    if (materi.fileUrl.isEmpty) {
      _showSnackBar('Materi ini belum punya lampiran PDF', isError: true);
      return;
    }

    final uri = Uri.tryParse(materi.fileUrl);
    if (uri == null || uri.host.isEmpty) {
      _showSnackBar('Link PDF tidak valid', isError: true);
      return;
    }

    if (kIsWeb) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) =>
              WebPdfViewPage(url: materi.fileUrl, judul: materi.judul),
        ),
      );
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            _PdfViewerPage(judul: materi.judul, fileUrl: materi.fileUrl),
      ),
    );
  }

  /// Dialog konfirmasi sebelum hapus — mencegah penghapusan tidak sengaja.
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
                  color: _MateriColors.terracotta.withValues(alpha: 0.12),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.delete_outline_rounded,
                  color: _MateriColors.terracotta,
                  size: 28,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Hapus Materi Ini?',
                style: GoogleFonts.poppins(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: _MateriColors.ink,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                '"$judul" akan dihapus permanen dan tidak bisa dikembalikan.',
                textAlign: TextAlign.center,
                style: GoogleFonts.poppins(
                  fontSize: 13,
                  color: _MateriColors.inkSoft,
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
                          color: _MateriColors.inkSoft,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _MateriColors.terracotta,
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

  /// Helper terpusat untuk SnackBar, selalu cek `mounted` agar tidak
  /// memanggil ScaffoldMessenger pada widget yang sudah dibuang dari tree.
  void _showSnackBar(String message, {bool isError = false, IconData? icon}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError
            ? _MateriColors.terracotta
            : _MateriColors.chalkboardDeep,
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
                message,
                style: GoogleFonts.poppins(fontSize: 13, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Header gradient bergaya "Kelola Latihan": back button, badge ikon,
  // judul + subtitle, dan kartu statistik. ──
  Widget _buildHeader(BuildContext context, List<MateriModel> list) {
    final total = list.length;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [_MateriColors.chalkboard, _MateriColors.chalkboardDeep],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.only(
          bottomLeft: Radius.circular(28),
          bottomRight: Radius.circular(28),
        ),
        boxShadow: [
          BoxShadow(
            color: Color(0x332D6A6E),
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
                  Icons.menu_book_rounded,
                  color: Colors.white,
                  size: 18,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Kelola Materi',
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
            'Kelola materi pembelajaran untuk siswa Anda di sini.',
            style: GoogleFonts.poppins(
              color: Colors.white.withValues(alpha: 0.75),
              fontSize: 12.5,
              fontWeight: FontWeight.w400,
            ),
          ),
          const SizedBox(height: 14),
          _buildStatCard(
            icon: Icons.library_books_rounded,
            label: 'Total Materi',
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
      backgroundColor: isDark ? _MateriColors.paperDark : _MateriColors.paper,
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _tambahMateri,
        backgroundColor: _MateriColors.honey,
        foregroundColor: _MateriColors.ink,
        elevation: 2,
        icon: const Icon(Icons.add_rounded),
        label: Text(
          'Materi Baru',
          style: GoogleFonts.poppins(fontWeight: FontWeight.w700),
        ),
      ),
      body: SafeArea(
        child: StreamBuilder<List<MateriModel>>(
          stream: _repository.watchMateri(),
          builder: (context, snapshot) {
            final list = snapshot.data ?? const <MateriModel>[];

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
                            color: _MateriColors.chalkboard,
                          ),
                        );
                      }

                      if (list.isEmpty) {
                        return const _EmptyState();
                      }

                      return ListView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 100),
                        itemCount: list.length,
                        itemBuilder: (_, index) {
                          return _MateriCard(
                            materi: list[index],
                            isDark: isDark,
                            onView: () => _lihatMateri(list[index]),
                            onEdit: () => _editMateri(list[index]),
                            onDelete: () => _hapusMateri(list[index]),
                          );
                        },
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
// KARTU MATERI — bergaya "label indeks buku"
// ════════════════════════════════════════════════════════
// Signature element halaman ini: nomor urutan ditampilkan sebagai
// label bernomor menonjol di sisi kiri, seperti tab indeks pada
// buku catatan fisik. Seluruh area konten bisa diketuk untuk
// membuka materi (PDF) langsung di dalam aplikasi.
class _MateriCard extends StatelessWidget {
  final MateriModel materi;
  final bool isDark;
  final VoidCallback onView;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const _MateriCard({
    required this.materi,
    required this.isDark,
    required this.onView,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: isDark ? _MateriColors.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: _MateriColors.chalkboard.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Label urutan, seperti tab indeks buku ──
            Container(
              width: 56,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [_MateriColors.honey, Color(0xFFC8862A)],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                borderRadius: const BorderRadius.horizontal(
                  left: Radius.circular(20),
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '${materi.urutan}',
                    style: GoogleFonts.poppins(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'BAB',
                    style: GoogleFonts.poppins(
                      fontSize: 9,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1,
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                ],
              ),
            ),
            // ── Konten, bisa diketuk untuk membuka PDF ──
            Expanded(
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onView,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 14, 8, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          materi.judul.isNotEmpty
                              ? materi.judul
                              : '(Tanpa judul)',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: isDark ? Colors.white : _MateriColors.ink,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          materi.deskripsi.isNotEmpty
                              ? materi.deskripsi
                              : 'Belum ada deskripsi',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: GoogleFonts.poppins(
                            fontSize: 12.5,
                            color: isDark
                                ? Colors.grey[400]
                                : _MateriColors.inkSoft,
                            height: 1.4,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Icon(
                              Icons.picture_as_pdf_rounded,
                              size: 14,
                              color: _MateriColors.chalkboard.withValues(
                                alpha: 0.7,
                              ),
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                materi.fileUrl.isNotEmpty
                                    ? 'Ketuk untuk membuka PDF'
                                    : 'Tidak ada lampiran PDF',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: GoogleFonts.poppins(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  color: _MateriColors.chalkboard.withValues(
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
              ),
            ),
            // ── Aksi ──
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  icon: const Icon(
                    Icons.visibility_outlined,
                    size: 19,
                    color: _MateriColors.chalkboard,
                  ),
                  tooltip: 'Lihat materi',
                  onPressed: onView,
                ),
                IconButton(
                  icon: const Icon(
                    Icons.edit_rounded,
                    size: 19,
                    color: _MateriColors.chalkboard,
                  ),
                  tooltip: 'Edit materi',
                  onPressed: onEdit,
                ),
                IconButton(
                  icon: const Icon(
                    Icons.delete_outline_rounded,
                    size: 19,
                    color: _MateriColors.terracotta,
                  ),
                  tooltip: 'Hapus materi',
                  onPressed: onDelete,
                ),
              ],
            ),
            const SizedBox(width: 4),
          ],
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════
// STATE KOSONG — undangan untuk mulai menambah materi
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
                color: _MateriColors.chalkboard.withValues(alpha: 0.08),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.menu_book_outlined,
                size: 40,
                color: _MateriColors.chalkboard,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'Belum Ada Materi',
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: _MateriColors.ink,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Mulai isi rak buku digital ini. Ketuk "Materi Baru" untuk menambahkan bab pertama.',
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 13,
                color: _MateriColors.inkSoft,
                height: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ════════════════════════════════════════════════════════
// STATE ERROR
// ════════════════════════════════════════════════════════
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
              color: _MateriColors.terracotta,
            ),
            const SizedBox(height: 14),
            Text(
              'Gagal Memuat Materi',
              style: GoogleFonts.poppins(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: _MateriColors.ink,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 12,
                color: _MateriColors.inkSoft,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
