import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/models/models.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';

/// Dedicated Offline Hardware Setup Screen:
/// Thermal Receipt Printers (LAN/Wi-Fi ESC/POS 58mm/80mm + Cash Drawer Kick),
/// Barcode Scanners (Camera + USB HID), & Weighing Scales.
class HardwareScreen extends ConsumerStatefulWidget {
  const HardwareScreen({super.key});

  @override
  ConsumerState<HardwareScreen> createState() => _HardwareScreenState();
}

class _HardwareScreenState extends ConsumerState<HardwareScreen> {
  final _ipCtrl = TextEditingController();
  final _portCtrl = TextEditingController(text: '9100');
  final _btNameCtrl = TextEditingController();
  final _scalePrefixCtrl = TextEditingController(text: '20');
  int _cols = 48;
  bool _kickDrawer = false;
  bool _loadedPrinter = false;
  bool _sending = false;

  @override
  void dispose() {
    _ipCtrl.dispose();
    _portCtrl.dispose();
    _btNameCtrl.dispose();
    _scalePrefixCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadPrinterCfg() async {
    if (_loadedPrinter) return;
    _loadedPrinter = true;
    final cfg = await ref.read(khataDbProvider).getPrinterConfig();
    if (!mounted) return;
    setState(() {
      _ipCtrl.text = cfg.ip;
      _portCtrl.text = '${cfg.port}';
      _cols = cfg.cols;
      _kickDrawer = cfg.kickDrawer;
    });
  }

  Future<void> _sendEscPosCommand(List<int> bytes, String okMsg) async {
    final ip = _ipCtrl.text.trim();
    if (ip.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Enter thermal printer IP first.')),
      );
      return;
    }
    setState(() => _sending = true);
    try {
      final socket = await Socket.connect(
        ip,
        int.tryParse(_portCtrl.text.trim()) ?? 9100,
        timeout: const Duration(seconds: 3),
      );
      socket.add(bytes);
      await socket.flush();
      await socket.close();
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(okMsg)));
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Printer connection failed: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    _loadPrinterCfg();
    final s = ref.watch(stringsProvider);
    final db = ref.watch(khataDbProvider);
    final hwAsync = ref.watch(hardwarePrefsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          s.isHi ? 'हार्डवेयर (Hardware)' : 'Hardware & Devices',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          TextButton.icon(
            onPressed: () => context.push('/printkit'),
            icon: const Icon(Icons.style_outlined, size: 18),
            label: const Text('PrintKit'),
          ),
        ],
      ),
      body: hwAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (hw) {
          if (_btNameCtrl.text.isEmpty && hw.btPrinterName.isNotEmpty) {
            _btNameCtrl.text = hw.btPrinterName;
          }
          if (_scalePrefixCtrl.text == '20' && hw.scalePrefix != '20') {
            _scalePrefixCtrl.text = hw.scalePrefix;
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 40),
            children: [
              // 1. Thermal Receipt Printer
              Text(
                s.isHi
                    ? 'थर्मल प्रिंटर (ESC/POS 58mm / 80mm)'
                    : 'Thermal Receipt Printer (ESC/POS)',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            flex: 3,
                            child: TextField(
                              controller: _ipCtrl,
                              decoration: const InputDecoration(
                                labelText: 'Wi-Fi / LAN Printer IP',
                                hintText: '192.168.1.100',
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: TextField(
                              controller: _portCtrl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Port',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _btNameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Paired Bluetooth / USB Printer Label',
                          hintText: 'e.g. RPP02N / Epson TM-T82',
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        s.isHi ? 'पेपर चौड़ाई' : 'Paper Width',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          ChoiceChip(
                            label: const Text('58mm (32 cols)'),
                            selected: _cols == 32,
                            onSelected: (_) => setState(() => _cols = 32),
                          ),
                          const SizedBox(width: 8),
                          ChoiceChip(
                            label: const Text('80mm (48 cols)'),
                            selected: _cols == 48,
                            onSelected: (_) => setState(() => _cols = 48),
                          ),
                        ],
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          s.isHi
                              ? 'बिल प्रिंट पर कैश ड्रॉअर खोलें'
                              : 'Kick Cash Drawer on Bill Print',
                        ),
                        value: _kickDrawer,
                        onChanged: (v) => setState(() => _kickDrawer = v),
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: FilledButton.icon(
                              style: FilledButton.styleFrom(
                                backgroundColor: KhataColors.brandIndigo,
                              ),
                              onPressed: () async {
                                await db.savePrinterConfig(
                                  ip: _ipCtrl.text,
                                  port: int.tryParse(_portCtrl.text) ?? 9100,
                                  cols: _cols,
                                  kickDrawer: _kickDrawer,
                                );
                                await ref
                                    .read(hardwarePrefsProvider.notifier)
                                    .save(
                                      hw.copyWith(
                                        btPrinterName: _btNameCtrl.text.trim(),
                                      ),
                                    );
                                if (context.mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Printer settings saved!'),
                                    ),
                                  );
                                }
                              },
                              icon: const Icon(Icons.save_outlined),
                              label: Text(s.isHi ? 'सेव करें' : 'Save Printer'),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: _sending
                                  ? null
                                  : () {
                                      final bizName =
                                          ref
                                              .read(businessProvider)
                                              .valueOrNull
                                              ?.name ??
                                          'KhataOne';
                                      final bytes = <int>[
                                        0x1B,
                                        0x40,
                                        0x1B,
                                        0x61,
                                        0x01,
                                        ...('$bizName\nKhataOne Printer Test OK ($_cols cols)\n\n\n')
                                            .codeUnits,
                                        0x1D,
                                        0x56,
                                        0x41,
                                        0x03,
                                      ];
                                      _sendEscPosCommand(
                                        bytes,
                                        'Test print sent!',
                                      );
                                    },
                              icon: const Icon(Icons.print_outlined),
                              label: Text(
                                _sending ? 'Sending...' : 'Test Print',
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          onPressed: _sending
                              ? null
                              : () => _sendEscPosCommand(const [
                                  0x1B,
                                  0x70,
                                  0x00,
                                  0x19,
                                  0xFA,
                                ], 'Cash drawer kick command sent!'),
                          icon: const Icon(Icons.point_of_sale_outlined),
                          label: const Text('Test Cash Drawer Kick'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // 2. Barcode Scanner
              Text(
                s.isHi ? 'बारकोड स्कैनर' : 'Barcode Scanner',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Card(
                child: Column(
                  children: [
                    SwitchListTile(
                      secondary: const Icon(Icons.volume_up_outlined),
                      title: Text(
                        s.isHi ? 'स्कैन बीप आवाज़' : 'Scan Beep Sound',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: const Text(
                        'Audio confirmation on barcode scan',
                      ),
                      value: hw.scannerBeep,
                      onChanged: (v) => ref
                          .read(hardwarePrefsProvider.notifier)
                          .save(hw.copyWith(scannerBeep: v)),
                    ),
                    const Divider(height: 1),
                    SwitchListTile(
                      secondary: const Icon(Icons.usb_outlined),
                      title: Text(
                        s.isHi
                            ? 'USB / Bluetooth HID स्कैनर मोड'
                            : 'External USB / Bluetooth HID Scanner',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: const Text(
                        'Accept keyboard-emulated barcode input in POS',
                      ),
                      value: hw.usbHidMode,
                      onChanged: (v) => ref
                          .read(hardwarePrefsProvider.notifier)
                          .save(hw.copyWith(usbHidMode: v)),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      onTap: () => context.push('/scanner'),
                      leading: const Icon(
                        Icons.qr_code_scanner_rounded,
                        color: KhataColors.brandIndigo,
                      ),
                      title: Text(
                        s.isHi
                            ? 'कैमरा स्कैनर टेस्ट करें'
                            : 'Open & Test Camera Scanner',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      trailing: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // 3. Weighing Scale
              Text(
                s.isHi
                    ? 'डिजिटल तौल मशीन (Weighing Scale)'
                    : 'Weighing Scale Integration',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Card(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
                  child: Column(
                    children: [
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text(
                          'Enable Weight-Embedded Barcodes',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        subtitle: const Text(
                          'Decode EAN-13 scale labels (prefix + SKU + weight)',
                        ),
                        value: hw.scaleEnabled,
                        onChanged: (v) => ref
                            .read(hardwarePrefsProvider.notifier)
                            .save(hw.copyWith(scaleEnabled: v)),
                      ),
                      if (hw.scaleEnabled) ...[
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Expanded(
                              child: TextField(
                                controller: _scalePrefixCtrl,
                                keyboardType: TextInputType.number,
                                decoration: const InputDecoration(
                                  labelText: 'Barcode Prefix (e.g. 20)',
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: DropdownButtonFormField<int>(
                                value: hw.scaleBaud,
                                decoration: const InputDecoration(
                                  labelText: 'Serial Baud',
                                ),
                                items: const [
                                  DropdownMenuItem(
                                    value: 4800,
                                    child: Text('4800'),
                                  ),
                                  DropdownMenuItem(
                                    value: 9600,
                                    child: Text('9600'),
                                  ),
                                  DropdownMenuItem(
                                    value: 19200,
                                    child: Text('19200'),
                                  ),
                                  DropdownMenuItem(
                                    value: 115200,
                                    child: Text('115200'),
                                  ),
                                ],
                                onChanged: (v) {
                                  if (v != null) {
                                    ref
                                        .read(hardwarePrefsProvider.notifier)
                                        .save(hw.copyWith(scaleBaud: v));
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity,
                          child: FilledButton.tonal(
                            onPressed: () async {
                              await ref
                                  .read(hardwarePrefsProvider.notifier)
                                  .save(
                                    hw.copyWith(
                                      scalePrefix:
                                          _scalePrefixCtrl.text.trim().isEmpty
                                          ? '20'
                                          : _scalePrefixCtrl.text.trim(),
                                    ),
                                  );
                              if (context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text('Weighing scale saved!'),
                                  ),
                                );
                              }
                            },
                            child: const Text('Save Scale Settings'),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
