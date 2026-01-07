// lib/scan_page.dart
import 'package:flutter/material.dart';

class ScanPage extends StatelessWidget {
  const ScanPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Escanear Productos'),
      ),
      body: const Center(
        child: Text('Aquí va el lector de códigos de barras'),
      ),
    );
  }
}
