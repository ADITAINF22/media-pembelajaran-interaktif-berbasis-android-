import 'package:flutter/material.dart';

class PDFView extends StatelessWidget {
  final String? filePath;
  final bool enableSwipe;
  final bool swipeHorizontal;
  final bool autoSpacing;
  final bool pageFling;
  final Function(dynamic)? onError;

  const PDFView({
    super.key,
    this.filePath,
    this.enableSwipe = true,
    this.swipeHorizontal = false,
    this.autoSpacing = true,
    this.pageFling = true,
    this.onError,
  });

  @override
  Widget build(BuildContext context) {
    return const Center(child: Text("PDF tidak tersedia di web"));
  }
}
