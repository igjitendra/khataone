import 'dart:io';

import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

/// Cross-platform barcode/QR scanner: uses Camera on Android/iOS/macOS and USB HID / manual input on Windows/Linux.
class BarcodeScannerScreen extends StatefulWidget {
  const BarcodeScannerScreen({super.key});

  @override
  State<BarcodeScannerScreen> createState() => _BarcodeScannerScreenState();
}

class _BarcodeScannerScreenState extends State<BarcodeScannerScreen> {
  final _manualCtrl = TextEditingController();
  bool _returned = false;

  bool get _supportsCamera =>
      Platform.isAndroid || Platform.isIOS || Platform.isMacOS;

  @override
  void dispose() {
    _manualCtrl.dispose();
    super.dispose();
  }

  void _submitCode(String code) {
    final trimmed = code.trim();
    if (trimmed.isEmpty || _returned) return;
    _returned = true;
    Navigator.pop(context, trimmed);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Scan Barcode / QR')),
      body: Column(
        children: [
          if (_supportsCamera)
            Expanded(
              flex: 3,
              child: MobileScanner(
                onDetect: (capture) {
                  final first = capture.barcodes.isNotEmpty
                      ? capture.barcodes.first.rawValue
                      : null;
                  if (first != null) _submitCode(first);
                },
              ),
            )
          else
            const Expanded(
              flex: 2,
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.barcode_reader, size: 64),
                    SizedBox(height: 12),
                    Text('USB / Bluetooth HID Scanner Ready'),
                    SizedBox(height: 4),
                    Text(
                      'Scan with your hardware scanner or type the code below.',
                    ),
                  ],
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _manualCtrl,
                    autofocus: !_supportsCamera,
                    onSubmitted: _submitCode,
                    decoration: const InputDecoration(
                      labelText: 'Barcode / SKU',
                      hintText: 'Scan or enter code manually',
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                FilledButton(
                  onPressed: () => _submitCode(_manualCtrl.text),
                  child: const Text('Use'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
