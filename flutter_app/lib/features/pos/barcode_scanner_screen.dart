import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../core/models/models.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';
import 'cart_checkout_sheet.dart';

/// Khazana-style `< Scan` screen:
/// 1) When camera permission is not yet granted -> shows clean "Scan barcodes with the camera -> Enable camera" card.
/// 2) Once granted -> shows rounded dark top camera card (`Scanner`, `Type code`, `Torch`, `1x Zoom`)
///    above a clean white bottom tray showing live scanned bill items (or quick manual bar).
class BarcodeScannerScreen extends ConsumerStatefulWidget {
  final bool returnCodeOnly;

  const BarcodeScannerScreen({super.key, this.returnCodeOnly = false});

  @override
  ConsumerState<BarcodeScannerScreen> createState() =>
      _BarcodeScannerScreenState();
}

class _BarcodeScannerScreenState extends ConsumerState<BarcodeScannerScreen>
    with WidgetsBindingObserver {
  late final MobileScannerController _controller;
  final _manualCtrl = TextEditingController();
  bool _busyHandling = false;
  bool _zoom2x = false;
  bool _checkingPerm = true;
  bool _cameraGranted = false;
  bool _permanentlyDenied = false;

  bool get _supportsCamera =>
      Platform.isAndroid || Platform.isIOS || Platform.isMacOS;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = MobileScannerController(autoStart: false);
    _checkCameraPermission();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    _manualCtrl.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_supportsCamera || !_cameraGranted) return;
    if (state == AppLifecycleState.resumed) {
      _startScannerSafely();
    } else if (state == AppLifecycleState.inactive ||
        state == AppLifecycleState.paused) {
      _controller.stop();
    }
  }

  Future<void> _checkCameraPermission() async {
    if (!_supportsCamera) {
      if (mounted) {
        setState(() {
          _checkingPerm = false;
          _cameraGranted = true;
        });
      }
      return;
    }
    try {
      final status = await Permission.camera.status;
      if (!mounted) return;
      final granted = status.isGranted;
      setState(() {
        _checkingPerm = false;
        _cameraGranted = granted;
        _permanentlyDenied = status.isPermanentlyDenied;
      });
      if (granted) {
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => _startScannerSafely(),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _checkingPerm = false;
          _cameraGranted = true;
        });
        WidgetsBinding.instance.addPostFrameCallback(
          (_) => _startScannerSafely(),
        );
      }
    }
  }

  Future<void> _requestCameraPermission() async {
    if (!_supportsCamera) return;
    final res = await Permission.camera.request();
    if (!mounted) return;
    setState(() {
      _cameraGranted = res.isGranted;
      _permanentlyDenied = res.isPermanentlyDenied;
    });
    if (res.isGranted) {
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => _startScannerSafely(),
      );
    } else if (res.isPermanentlyDenied) {
      await openAppSettings();
    }
  }

  Future<void> _startScannerSafely() async {
    if (!_supportsCamera || !_cameraGranted || !mounted) return;
    try {
      await _controller.start();
    } catch (_) {
      // Handled gracefully by MobileScanner errorBuilder + Retry button
    }
  }

  Future<void> _submitCode(String rawCode) async {
    final code = rawCode.trim();
    if (code.isEmpty || _busyHandling) return;
    _busyHandling = true;

    try {
      if (widget.returnCodeOnly) {
        await _controller.stop();
        if (mounted) Navigator.pop(context, code);
        return;
      }

      final products = await ref.read(productsProvider.future);
      final match = products
          .where(
            (p) =>
                p.barcode.trim().toLowerCase() == code.toLowerCase() ||
                p.sku.trim().toLowerCase() == code.toLowerCase(),
          )
          .toList();

      if (!mounted) return;

      if (match.isNotEmpty) {
        final item = match.first;
        ref.read(cartProvider.notifier).addProduct(item);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Added: ${item.name}'),
            duration: const Duration(milliseconds: 900),
          ),
        );
      } else {
        await _controller.stop();
        if (!mounted) return;
        await showDialog<void>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Barcode Not Found'),
            content: Text(
              'No product matched code "$code". Would you like to add it as a new product?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Scan Again'),
              ),
              FilledButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  final bizId =
                      ref.read(businessProvider).valueOrNull?.id ?? '';
                  context.push(
                    '/product-form',
                    extra: ProductItem(
                      id: '',
                      businessId: bizId,
                      name: '',
                      barcode: code,
                      sellPrice: 0,
                    ),
                  );
                },
                child: const Text('Add Product'),
              ),
            ],
          ),
        );
        if (mounted && _cameraGranted) {
          _startScannerSafely();
        }
      }
    } finally {
      if (mounted) {
        await Future<void>.delayed(const Duration(milliseconds: 700));
        _busyHandling = false;
      }
    }
  }

  Future<void> _openTypeCodeSheet() async {
    _manualCtrl.clear();
    final typed = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF161820),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          20,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Type Barcode / SKU',
              style: TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _manualCtrl,
              autofocus: true,
              style: const TextStyle(color: Colors.white),
              onSubmitted: (v) => Navigator.pop(ctx, v),
              decoration: InputDecoration(
                filled: true,
                fillColor: const Color(0xFF222633),
                hintText: 'Enter barcode or SKU number...',
                hintStyle: TextStyle(color: Colors.white.withOpacity(0.5)),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: KhataColors.brandIndigo,
                ),
                onPressed: () => Navigator.pop(ctx, _manualCtrl.text),
                child: const Text(
                  'Use Code',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    if (typed != null && typed.trim().isNotEmpty) {
      await _submitCode(typed);
    }
  }

  Future<void> _toggleZoom() async {
    final next2x = !_zoom2x;
    setState(() => _zoom2x = next2x);
    if (_supportsCamera && _cameraGranted) {
      try {
        if (next2x) {
          await _controller.setZoomScale(0.5);
        } else {
          await _controller.resetZoomScale();
        }
      } catch (_) {}
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final biz = ref.watch(businessProvider).valueOrNull;
    final symbol = biz?.currencySymbol ?? '₹';
    final cart = ref.watch(cartProvider);
    final totals = ref.watch(cartTotalsProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (!_checkingPerm && _supportsCamera && !_cameraGranted) {
      return _buildPermissionPromptScreen(context, s, isDark);
    }

    return Scaffold(
      backgroundColor: isDark ? KhataColors.darkBg : const Color(0xFFF6F7FB),
      body: Column(
        children: [
          // Top ~64% Rounded Dark Scanner Card (matching Screenshot 1 pixel-for-pixel)
          Expanded(
            flex: 64,
            child: Container(
              decoration: const BoxDecoration(
                color: Color(0xFF0A0B0F),
                borderRadius: BorderRadius.vertical(
                  bottom: Radius.circular(26),
                ),
              ),
              clipBehavior: Clip.antiAlias,
              child: SafeArea(
                bottom: false,
                child: Column(
                  children: [
                    // `< Scan` Header
                    Padding(
                      padding: const EdgeInsets.fromLTRB(6, 4, 14, 4),
                      child: Row(
                        children: [
                          IconButton(
                            onPressed: () => Navigator.of(context).pop(),
                            icon: const Icon(
                              Icons.chevron_left,
                              color: Colors.white,
                              size: 30,
                            ),
                          ),
                          const Text(
                            'Scan',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const Spacer(),
                          if (!widget.returnCodeOnly && cart.totalQty > 0)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: KhataColors.brandIndigo,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                '${cart.totalQty.toStringAsFixed(0)} items • $symbol${totals.grandTotal.toStringAsFixed(0)}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),

                    // Camera Preview / Fallback
                    Expanded(
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          if (_checkingPerm)
                            const Center(
                              child: CircularProgressIndicator(
                                color: Colors.white,
                              ),
                            )
                          else if (_supportsCamera)
                            MobileScanner(
                              controller: _controller,
                              errorBuilder: (ctx, error, child) {
                                final msg =
                                    error.errorDetails?.message ??
                                    error.errorCode.message;
                                return Center(
                                  child: Container(
                                    margin: const EdgeInsets.symmetric(
                                      horizontal: 28,
                                    ),
                                    padding: const EdgeInsets.all(18),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFF14161F),
                                      borderRadius: BorderRadius.circular(18),
                                      border: Border.all(
                                        color: Colors.white.withOpacity(0.22),
                                      ),
                                    ),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        const Icon(
                                          Icons.videocam_off_outlined,
                                          color: Colors.white70,
                                          size: 34,
                                        ),
                                        const SizedBox(height: 10),
                                        Text(
                                          msg,
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        const SizedBox(height: 12),
                                        Wrap(
                                          spacing: 8,
                                          children: [
                                            FilledButton(
                                              onPressed: _startScannerSafely,
                                              child: const Text('Retry'),
                                            ),
                                            OutlinedButton(
                                              style: OutlinedButton.styleFrom(
                                                foregroundColor: Colors.white,
                                              ),
                                              onPressed: _openTypeCodeSheet,
                                              child: const Text('Type code'),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                              onDetect: (capture) {
                                final first = capture.barcodes.isNotEmpty
                                    ? capture.barcodes.first.rawValue
                                    : null;
                                if (first != null) _submitCode(first);
                              },
                            )
                          else
                            Center(
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.barcode_reader,
                                    size: 68,
                                    color: Colors.white.withOpacity(0.55),
                                  ),
                                  const SizedBox(height: 10),
                                  const Text(
                                    'USB / Bluetooth Scanner Ready',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 15,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          IgnorePointer(
                            child: Container(
                              width: 230,
                              height: 140,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: Colors.white.withOpacity(0.4),
                                  width: 2,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Bottom 4 Dark Controls inside the dark card (`Scanner`, `Type code`, `Torch`, `Zoom`)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 18),
                      child: ValueListenableBuilder<MobileScannerState>(
                        valueListenable: _controller,
                        builder: (_, state, __) {
                          final torchOn = state.torchState == TorchState.on;
                          return Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              _ScanToolButton(
                                icon: Icons.qr_code_scanner_rounded,
                                label: 'Scanner',
                                active: true,
                                onTap: _startScannerSafely,
                              ),
                              _ScanToolButton(
                                icon: Icons.keyboard_alt_outlined,
                                label: 'Type code',
                                onTap: _openTypeCodeSheet,
                              ),
                              _ScanToolButton(
                                icon: torchOn
                                    ? Icons.flashlight_on_rounded
                                    : Icons.flashlight_off_rounded,
                                label: 'Torch',
                                active: torchOn,
                                onTap: () async {
                                  if (_supportsCamera) {
                                    try {
                                      await _controller.toggleTorch();
                                    } catch (_) {}
                                  }
                                },
                              ),
                              _ScanToolButton(
                                textIcon: _zoom2x ? '2×' : '1×',
                                label: 'Zoom',
                                active: _zoom2x,
                                onTap: _toggleZoom,
                              ),
                            ],
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Bottom ~36% White / Clean Quick-Scan Cart Area (matching Screenshot 1)
          Expanded(
            flex: 36,
            child: SafeArea(
              top: false,
              child: widget.returnCodeOnly
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              s.isHi
                                  ? 'बारकोड कैमरा के सामने रखें या Type code दबाएँ'
                                  : 'Point camera at a barcode or tap Type code',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 12),
                            FilledButton.tonalIcon(
                              onPressed: _openTypeCodeSheet,
                              icon: const Icon(Icons.keyboard_alt_outlined),
                              label: const Text('Type code manually'),
                            ),
                          ],
                        ),
                      ),
                    )
                  : Column(
                      children: [
                        Expanded(
                          child: cart.lines.isEmpty
                              ? Center(
                                  child: Text(
                                    s.isHi
                                        ? 'बिल में जोड़ने के लिए बारकोड स्कैन करें'
                                        : 'Scan any barcode or tap Type code to start a bill',
                                    style: TextStyle(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                )
                              : ListView.separated(
                                  padding: const EdgeInsets.fromLTRB(
                                    16,
                                    12,
                                    16,
                                    8,
                                  ),
                                  itemCount: cart.lines.length,
                                  separatorBuilder: (_, __) =>
                                      const Divider(height: 1),
                                  itemBuilder: (_, idx) {
                                    final l = cart.lines[idx];
                                    return ListTile(
                                      dense: true,
                                      contentPadding: EdgeInsets.zero,
                                      title: Text(
                                        l.product.name,
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      subtitle: Text(
                                        '$symbol${l.unitPrice.toStringAsFixed(2)} × ${l.qty.toStringAsFixed(0)}',
                                      ),
                                      trailing: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          IconButton(
                                            icon: const Icon(
                                              Icons.remove_circle_outline,
                                              size: 20,
                                            ),
                                            onPressed: () => ref
                                                .read(cartProvider.notifier)
                                                .updateQty(
                                                  l.product.id,
                                                  l.qty - 1,
                                                ),
                                          ),
                                          Text(
                                            l.qty.toStringAsFixed(0),
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                          IconButton(
                                            icon: const Icon(
                                              Icons.add_circle_outline,
                                              size: 20,
                                            ),
                                            onPressed: () => ref
                                                .read(cartProvider.notifier)
                                                .updateQty(
                                                  l.product.id,
                                                  l.qty + 1,
                                                ),
                                          ),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                        ),
                        if (cart.lines.isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
                            child: SizedBox(
                              width: double.infinity,
                              height: 50,
                              child: FilledButton(
                                style: FilledButton.styleFrom(
                                  backgroundColor: KhataColors.brandIndigo,
                                  shape: const StadiumBorder(),
                                ),
                                onPressed: () => showModalBottomSheet<void>(
                                  context: context,
                                  isScrollControlled: true,
                                  useSafeArea: true,
                                  builder: (_) => const SizedBox(
                                    height: 660,
                                    child: CartCheckoutPanel(isEmbedded: false),
                                  ),
                                ),
                                child: Text(
                                  '${s.checkout}  •  $symbol${totals.grandTotal.toStringAsFixed(2)}',
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }

  /// Exact Screenshot 2 UI when Camera permission hasn't been granted yet.
  Widget _buildPermissionPromptScreen(
    BuildContext context,
    dynamic s,
    bool isDark,
  ) {
    final cardColor = isDark ? KhataColors.darkCard : const Color(0xFFECEEF6);
    return Scaffold(
      backgroundColor: isDark ? KhataColors.darkBg : const Color(0xFFF6F7FB),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(Icons.chevron_left, size: 30),
                  ),
                  const Text(
                    'Scan',
                    style: TextStyle(fontSize: 23, fontWeight: FontWeight.w800),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.fromLTRB(22, 34, 22, 30),
                decoration: BoxDecoration(
                  color: cardColor,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Column(
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: KhataColors.brandIndigo.withOpacity(0.14),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: const Icon(
                        Icons.qr_code_scanner_rounded,
                        size: 32,
                        color: KhataColors.brandIndigo,
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'Scan barcodes with the camera',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Enable the camera to scan product barcodes, or enter a code manually.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 22),
                    FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: KhataColors.brandIndigo,
                        shape: const StadiumBorder(),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 13,
                        ),
                      ),
                      onPressed: _requestCameraPermission,
                      icon: const Icon(Icons.camera_alt_outlined, size: 19),
                      label: Text(
                        _permanentlyDenied
                            ? 'Open Camera Settings'
                            : 'Enable camera',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.tonalIcon(
                      style: FilledButton.styleFrom(
                        shape: const StadiumBorder(),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: _requestCameraPermission,
                      icon: const Icon(Icons.qr_code_scanner_rounded, size: 18),
                      label: const Text(
                        'Scanner',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.tonalIcon(
                      style: FilledButton.styleFrom(
                        shape: const StadiumBorder(),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: _openTypeCodeSheet,
                      icon: const Icon(Icons.keyboard_alt_outlined, size: 18),
                      label: const Text(
                        'Enter code manually',
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontWeight: FontWeight.w700),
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
}

class _ScanToolButton extends StatelessWidget {
  final IconData? icon;
  final String? textIcon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _ScanToolButton({
    this.icon,
    this.textIcon,
    required this.label,
    this.active = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: active
                    ? Colors.white.withOpacity(0.22)
                    : const Color(0xFF282B36),
                border: active
                    ? Border.all(color: Colors.white.withOpacity(0.45))
                    : null,
              ),
              child: Center(
                child: textIcon != null
                    ? Text(
                        textIcon!,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      )
                    : Icon(icon, color: Colors.white, size: 22),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              style: TextStyle(
                color: Colors.white.withOpacity(active ? 1.0 : 0.78),
                fontSize: 12,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
