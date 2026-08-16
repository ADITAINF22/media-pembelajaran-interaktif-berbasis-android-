import 'package:flutter/material.dart';

class WebPdfViewPage extends StatelessWidget {
  final String url;
  final String judul;

  const WebPdfViewPage({super.key, required this.url, required this.judul});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: Text("Tidak tersedia di mobile")),
    );
  }
}
