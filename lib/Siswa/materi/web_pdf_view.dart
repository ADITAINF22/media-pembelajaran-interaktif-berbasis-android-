import 'package:flutter/material.dart';
import 'package:web/web.dart' as web;
import 'dart:js_interop';
import 'dart:ui_web' as ui;

class WebPdfViewPage extends StatefulWidget {
  final String url;
  final String judul;

  const WebPdfViewPage({super.key, required this.url, required this.judul});

  @override
  State<WebPdfViewPage> createState() => _WebPdfViewPageState();
}

class _WebPdfViewPageState extends State<WebPdfViewPage> {
  int _currentPage = 1;
  bool _isLoaded = false;
  late String _fileId;
  late String _viewId;

  @override
  void initState() {
    super.initState();
    _fileId = _extractFileId(widget.url);
    _loadPage(_currentPage);
  }

  /// Ekstrak file ID dari berbagai format URL Google Drive
  String _extractFileId(String url) {
    final regex = RegExp(r'/file/d/([a-zA-Z0-9_-]+)');
    final match = regex.firstMatch(url);
    if (match != null) return match.group(1)!;

    final regex2 = RegExp(r'[?&]id=([a-zA-Z0-9_-]+)');
    final match2 = regex2.firstMatch(url);
    if (match2 != null) return match2.group(1)!;

    return url; // fallback
  }

  /// Buat URL preview Google Drive dengan halaman tertentu
  String _buildPreviewUrl(int page) {
    // Google Drive preview mendukung parameter #page=N
    return 'https://drive.google.com/file/d/$_fileId/preview#page=$page';
  }

  void _loadPage(int page) {
    final newViewId = 'pdf-iframe-${DateTime.now().millisecondsSinceEpoch}';

    final iframe = web.HTMLIFrameElement()
      ..src = _buildPreviewUrl(page)
      ..style.border = 'none'
      ..style.width = '100%'
      ..style.height = '100%'
      ..setAttribute('allow', 'autoplay');

    iframe.addEventListener(
      'load',
      (web.Event e) {
        if (mounted) setState(() => _isLoaded = true);
      }.toJS,
    );

    ui.platformViewRegistry.registerViewFactory(newViewId, (int id) => iframe);

    setState(() {
      _viewId = newViewId;
      _isLoaded = false;
      _currentPage = page;
    });
  }

  void _prevPage() {
    if (_currentPage > 1) _loadPage(_currentPage - 1);
  }

  void _nextPage() {
    _loadPage(_currentPage + 1);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF1A1A2E),
      appBar: AppBar(
        title: Text(
          widget.judul,
          style: const TextStyle(fontSize: 15),
          overflow: TextOverflow.ellipsis,
        ),
        backgroundColor: const Color(0xFF1565C0),
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text(
                "Hal. $_currentPage",
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // ── PDF iframe ──
          Expanded(
            child: Stack(
              children: [
                HtmlElementView(viewType: _viewId),

                // Loading overlay
                if (!_isLoaded)
                  Container(
                    color: const Color(0xFF1A1A2E),
                    child: const Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CircularProgressIndicator(
                            color: Color(0xFF42A5F5),
                            strokeWidth: 6,
                          ),
                          SizedBox(height: 20),
                          Text(
                            "Memuat dokumen...",
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                // Area swipe kiri → prev
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 72,
                  width: 56,
                  child: GestureDetector(
                    onTap: _prevPage,
                    child: Container(
                      color: Colors.transparent,
                      child: _currentPage > 1
                          ? const Align(
                              alignment: Alignment.centerLeft,
                              child: Padding(
                                padding: EdgeInsets.only(left: 4),
                                child: Icon(
                                  Icons.chevron_left,
                                  color: Colors.white38,
                                  size: 36,
                                ),
                              ),
                            )
                          : null,
                    ),
                  ),
                ),

                // Area swipe kanan → next
                Positioned(
                  right: 0,
                  top: 0,
                  bottom: 72,
                  width: 56,
                  child: GestureDetector(
                    onTap: _nextPage,
                    child: Container(
                      color: Colors.transparent,
                      child: const Align(
                        alignment: Alignment.centerRight,
                        child: Padding(
                          padding: EdgeInsets.only(right: 4),
                          child: Icon(
                            Icons.chevron_right,
                            color: Colors.white38,
                            size: 36,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),

          // ── Navigasi bawah ──
          Container(
            color: const Color(0xFF0D1117),
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _NavButton(
                  icon: Icons.chevron_left,
                  label: "Sebelumnya",
                  enabled: _currentPage > 1,
                  onTap: _prevPage,
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      "$_currentPage",
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Text(
                      "halaman",
                      style: TextStyle(color: Colors.white38, fontSize: 11),
                    ),
                  ],
                ),
                _NavButton(
                  icon: Icons.chevron_right,
                  label: "Berikutnya",
                  enabled: true,
                  onTap: _nextPage,
                  isNext: true,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _NavButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool enabled;
  final bool isNext;
  final VoidCallback onTap;

  const _NavButton({
    required this.icon,
    required this.label,
    required this.enabled,
    required this.onTap,
    this.isNext = false,
  });

  @override
  Widget build(BuildContext context) {
    final color = enabled ? Colors.white : Colors.white24;
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: Row(
        children: isNext
            ? [
                Text(label, style: TextStyle(color: color, fontSize: 13)),
                const SizedBox(width: 4),
                Icon(icon, color: color, size: 22),
              ]
            : [
                Icon(icon, color: color, size: 22),
                const SizedBox(width: 4),
                Text(label, style: TextStyle(color: color, fontSize: 13)),
              ],
      ),
    );
  }
}
