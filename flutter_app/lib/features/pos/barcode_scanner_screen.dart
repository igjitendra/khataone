import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../../core/models/models.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';
import 'cart_checkout_sheet.dart';

/// Khazana-style dark `< Scan` camera screen:
/// Supports Scanner viewfinder, Type code dialog, Torch toggle, and 1x/2x Zoom.
/// When [returnCodeOnly] is true, pops returning the scanned string.
/// Otherwise (from Center Scan button or Home Quick Action), adds matched item to bill cart.
class BarcodeScannerScreen extends ConsumerStatefulWidget {
  final bool returnCodeOnly;

  const BarcodeScannerScreen({super.key, this.returnCodeOnly = false});

  @override
  ConsumerState<BarcodeScannerScreen> createState() =>
      _BarcodeScannerScreenState();
}

class _BarcodeScannerScreenState extends ConsumerState<BarcodeScannerScreen> {
  final MobileScannerController _controller = MobileScannerController();
  final _manualCtrl = TextEditingController();
  bool _busyHandling = false;
  bool _zoom2x = false;

  bool get _supportsCamera =>
      Platform.isAndroid || Platform.isIOS || Platform.isMacOS;

  @override
  void dispose() {
    _controller.dispose();
    _manualCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitCode(String rawCode) async {
    final code = rawCode.trim();
    if (code.isEmpty || _busyHandling) return;
    _busyHandling = true;

    try {
      if (widget.returnCodeOnly) {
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
        await showModalBottomSheet<void>(
          context: context,
          isScrollControlled: true,
          useSafeArea: true,
          builder: (_) => const SizedBox(
            height: 640,
            child: CartCheckoutPanel(isEmbedded: false),
          ),
        );
      } else {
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
      }
    } finally {
      if (mounted) {
        await Future<void>.delayed(const Duration(milliseconds: 500));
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
    if (_supportsCamera) {
      if (next2x) {
        await _controller.setZoomScale(0.5);
      } else {
        await _controller.resetZoomScale();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final cartQty = ref.watch(cartProvider).totalQty;

    return Scaffold(
      backgroundColor: const Color(0xFF0A0B0F),
      body: SafeArea(
        child: Column(
          children: [
            // Top bar matching `< Scan`
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 6, 14, 6),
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
                  if (!widget.returnCodeOnly && cartQty > 0)
                    FilledButton.tonalIcon(
                      style: FilledButton.styleFrom(
                        backgroundColor: KhataColors.brandIndigo,
                        foregroundColor: Colors.white,
                      ),
                      onPressed: () => showModalBottomSheet<void>(
                        context: context,
                        isScrollControlled: true,
                        useSafeArea: true,
                        builder: (_) => const SizedBox(
                          height: 640,
                          child: CartCheckoutPanel(isEmbedded: false),
                        ),
                      ),
                      icon: const Icon(Icons.shopping_cart_outlined, size: 17),
                      label: Text('${cartQty.toStringAsFixed(0)} Bill'),
                    ),
                ],
              ),
            ),

            // Viewfinder
            Expanded(
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (_supportsCamera)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: MobileScanner(
                        controller: _controller,
                        onDetect: (capture) {
                          final first = capture.barcodes.isNotEmpty
                              ? capture.barcodes.first.rawValue
                              : null;
                          if (first != null) _submitCode(first);
                        },
                      ),
                    )
                  else
                    Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.barcode_reader,
                            size: 72,
                            color: Colors.white.withOpacity(0.5),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'USB / Bluetooth Scanner Ready',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Tap "Type code" below or scan with hardware scanner',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.6),
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  IgnorePointer(
                    child: Container(
                      width: 240,
                      height: 160,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.45),
                          width: 2,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Dark Rounded Bottom Controls (Scanner, Type code, Torch, Zoom)
            Container(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 22),
              decoration: const BoxDecoration(
                color: Color(0xFF12141B),
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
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
                        onTap: () {
                          if (_supportsCamera) _controller.start();
                        },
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
                        onTap: () {
                          if (_supportsCamera) _controller.toggleTorch();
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
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: active
                    ? Colors.white.withOpacity(0.24)
                    : const Color(0xFF282B36),
                border: active
                    ? Border.all(color: Colors.white.withOpacity(0.5))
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
                    : Icon(icon, color: Colors.white, size: 24),
              ),
            ),
            const SizedBox(height: 8),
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
