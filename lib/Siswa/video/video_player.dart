import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

/// Halaman pemutar video YouTube DI DALAM APLIKASI (100% in-app, tanpa
/// pernah keluar ke app/browser YouTube).
///
/// KENAPA GANTI DARI youtube_player_iframe:
/// Package youtube_player_iframe (dan youtube_player_flutter) memutar video
/// lewat WebView dengan origin "www.youtube.com". Sejak YouTube memperketat
/// validasi referrer, origin tsb sering ditolak dan memunculkan
/// "Error code: 152" walau videonya sendiri baik-baik saja & tidak
/// di-disable embed oleh pemiliknya. Fix yang terbukti bekerja: pakai
/// origin "www.youtube-nocookie.com". Di sini kita load WebView secara
/// manual supaya origin-nya bisa kita kontrol penuh.
class VideoPlayerScreen extends StatefulWidget {
  final String videoId;
  final String judulVideo;

  const VideoPlayerScreen({
    super.key,
    required this.videoId,
    required this.judulVideo,
  });

  @override
  State<VideoPlayerScreen> createState() => _VideoPlayerScreenState();
}

class _VideoPlayerScreenState extends State<VideoPlayerScreen> {
  late final WebViewController _webController;
  bool _isLoading = true;
  bool _hasError = false;

  @override
  void initState() {
    super.initState();
    _initPlayer();
  }

  void _initPlayer() {
    final html = _buildPlayerHtml(widget.videoId);

    _webController = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF000000))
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
    setState(() {
      _isLoading = true;
      _hasError = false;
    });
    _initPlayer();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0E27),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F1E36),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: Colors.white,
            size: 18,
          ),
          onPressed: () => Navigator.maybePop(context),
        ),
        title: Text(
          widget.judulVideo,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 16 / 9,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (!_hasError) WebViewWidget(controller: _webController),
                  if (_isLoading && !_hasError)
                    const CircularProgressIndicator(color: Colors.white70),
                  if (_hasError) _buildErrorState(),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              child: Text(
                widget.judulVideo,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          Icons.error_outline_rounded,
          color: Colors.white70,
          size: 40,
        ),
        const SizedBox(height: 12),
        const Text(
          'Video gagal dimuat.\nPeriksa koneksi internet lalu coba lagi.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.white70, fontSize: 13, height: 1.4),
        ),
        const SizedBox(height: 16),
        ElevatedButton.icon(
          onPressed: _reload,
          icon: const Icon(Icons.refresh_rounded, size: 18),
          label: const Text('Coba Lagi'),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF2563EB),
            foregroundColor: Colors.white,
          ),
        ),
      ],
    );
  }
}
