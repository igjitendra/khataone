import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';

/// Dedicated Offline Backup & Restore Screen with Local Snapshots & File Picker.
class BackupRestoreScreen extends ConsumerStatefulWidget {
  const BackupRestoreScreen({super.key});

  @override
  ConsumerState<BackupRestoreScreen> createState() =>
      _BackupRestoreScreenState();
}

class _BackupRestoreScreenState extends ConsumerState<BackupRestoreScreen> {
  List<File> _snapshots = [];
  int _dbBytes = 0;
  int _lastBackupMs = 0;
  String _autoFreq = 'weekly';
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _refreshMeta());
  }

  Future<void> _refreshMeta() async {
    final db = ref.read(khataDbProvider);
    final files = await db.listLocalBackupFiles();
    final size = await db.getDatabaseFileSizeBytes();
    final lastStr = await db.getKv('last_backup_at');
    final freq = await db.getKv('auto_backup_freq');
    if (!mounted) return;
    setState(() {
      _snapshots = files;
      _dbBytes = size;
      _lastBackupMs = int.tryParse(lastStr ?? '0') ?? 0;
      _autoFreq = freq ?? 'weekly';
    });
  }

  String _formatSize(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  Future<void> _createLocalSnapshot({bool share = false}) async {
    setState(() => _busy = true);
    try {
      final db = ref.read(khataDbProvider);
      final path = share
          ? await db.exportBestAvailableBackup()
          : await db.exportJsonBackup(saveInBackupFolder: true);
      await _refreshMeta();
      if (share) {
        await Share.shareXFiles([XFile(path)], text: 'KhataOne Offline Backup');
      } else if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Snapshot saved: ${p.basename(path)}')),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restoreFromPath(String path) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Restore Backup?'),
        content: const Text(
          'This replaces current shops, products, parties & invoices with the selected backup file.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: KhataColors.accentCoral,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Restore Now'),
          ),
        ],
      ),
    );
    if (confirm != true) return;

    setState(() => _busy = true);
    try {
      final db = ref.read(khataDbProvider);
      if (path.endsWith('.khataone') && db.native.isLoaded) {
        final dir = await getApplicationDocumentsDirectory();
        final dbPath = p.join(dir.path, 'khataone.db');
        db.native.restoreZstdBackup(path, dbPath);
      } else {
        final raw = await File(path).readAsString();
        await db.restoreJsonBackup(raw);
      }
      invalidateAllBusinessData(ref);
      await _refreshMeta();
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Backup restored locally!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Restore failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final db = ref.watch(khataDbProvider);
    final products = ref.watch(productsProvider).valueOrNull ?? [];
    final parties = ref.watch(partiesProvider).valueOrNull ?? [];
    final invoices = ref.watch(invoicesProvider).valueOrNull ?? [];

    final lastLabel = _lastBackupMs > 0
        ? DateFormat('dd MMM yyyy, hh:mm a')
              .format(DateTime.fromMillisecondsSinceEpoch(_lastBackupMs))
        : (s.isHi ? 'अभी तक नहीं' : 'Not backed up yet');

    return Scaffold(
      appBar: AppBar(
        title: Text(
          s.isHi ? 'बैकअप व रीस्टोर' : 'Backup & Restore',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 40),
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [KhataColors.brandIndigo, KhataColors.brandNavy],
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 42,
                      height: 42,
                      decoration: BoxDecoration(
                        color: KhataColors.accentCoral.withOpacity(0.22),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.verified_user_outlined,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.isHi
                                ? 'लोकल ऑफ़लाइन बैकअप वॉल्ट'
                                : 'Offline Local Backup Vault',
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w800,
                              fontSize: 16,
                            ),
                          ),
                          Text(
                            'Last backup: $lastLabel',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.82),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  '${products.length} products • ${parties.length} parties • ${invoices.length} bills • DB ${_formatSize(_dbBytes)}',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.9),
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(
                    backgroundColor: KhataColors.brandIndigo,
                  ),
                  onPressed: _busy
                      ? null
                      : () => _createLocalSnapshot(share: false),
                  icon: const Icon(Icons.save_alt_rounded),
                  label: Text(s.isHi ? 'स्नैपशॉट सेव' : 'Save Snapshot'),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FilledButton.tonalIcon(
                  onPressed: _busy
                      ? null
                      : () => _createLocalSnapshot(share: true),
                  icon: const Icon(Icons.share_outlined),
                  label: Text(
                    db.native.isLoaded
                        ? 'Share .khataone'
                        : (s.isHi ? 'बैकअप शेयर' : 'Export & Share'),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _busy
                ? null
                : () async {
                    final res = await FilePicker.platform.pickFiles(
                      type: FileType.custom,
                      allowedExtensions: ['json', 'khataone'],
                    );
                    final path = res?.files.single.path;
                    if (path != null) {
                      await _restoreFromPath(path);
                    }
                  },
            icon: const Icon(Icons.restore_rounded),
            label: Text(
              s.isHi
                  ? '.JSON / .khataone फ़ाइल से रीस्टोर करें'
                  : 'Restore from .JSON / .khataone File',
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: DropdownButtonFormField<String>(
                value: _autoFreq,
                decoration: const InputDecoration(
                  labelText: 'Backup Reminder Schedule',
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                ),
                items: const [
                  DropdownMenuItem(value: 'off', child: Text('Manual only')),
                  DropdownMenuItem(value: 'daily', child: Text('Daily')),
                  DropdownMenuItem(value: 'weekly', child: Text('Weekly')),
                ],
                onChanged: (v) async {
                  if (v == null) return;
                  setState(() => _autoFreq = v);
                  await db.setKv('auto_backup_freq', v);
                },
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            '${s.isHi ? 'सेव किए गए लोकल बैकअप' : 'Saved Local Snapshots'} (${_snapshots.length})',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          if (_snapshots.isEmpty)
            const Card(
              child: Padding(
                padding: EdgeInsets.all(16),
                child: Text(
                  'No local backup snapshots yet. Tap "Save Snapshot" to create an instant offline restore point.',
                ),
              ),
            )
          else
            for (final file in _snapshots) ...[
              Card(
                child: ListTile(
                  leading: const CircleAvatar(
                    backgroundColor: Color(0xFFFCECE8),
                    child: Icon(
                      Icons.description_outlined,
                      color: KhataColors.accentCoral,
                    ),
                  ),
                  title: Text(
                    p.basename(file.path),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                    ),
                  ),
                  subtitle: Text(
                    '${DateFormat('dd MMM yyyy, hh:mm a').format(file.lastModifiedSync())} • ${_formatSize(file.lengthSync())}',
                    style: const TextStyle(fontSize: 11.5),
                  ),
                  trailing: PopupMenuButton<String>(
                    onSelected: (action) async {
                      if (action == 'restore') {
                        await _restoreFromPath(file.path);
                      } else if (action == 'share') {
                        await Share.shareXFiles([
                          XFile(file.path),
                        ], text: 'KhataOne Backup');
                      } else if (action == 'delete') {
                        await file.delete();
                        await _refreshMeta();
                      }
                    },
                    itemBuilder: (_) => const [
                      PopupMenuItem(
                        value: 'restore',
                        child: Text('Restore this backup'),
                      ),
                      PopupMenuItem(value: 'share', child: Text('Share file')),
                      PopupMenuItem(value: 'delete', child: Text('Delete')),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
        ],
      ),
    );
  }
}

/// Export All Store Data (CSV spreadsheets & complete JSON archive).
class ExportAllDataScreen extends ConsumerStatefulWidget {
  const ExportAllDataScreen({super.key});

  @override
  ConsumerState<ExportAllDataScreen> createState() =>
      _ExportAllDataScreenState();
}

class _ExportAllDataScreenState extends ConsumerState<ExportAllDataScreen> {
  bool _exporting = false;

  Future<void> _exportAndShare(
    Future<String> Function() builder,
    String title,
  ) async {
    setState(() => _exporting = true);
    try {
      final path = await builder();
      await Share.shareXFiles([XFile(path)], text: title);
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  Future<void> _exportAllBundle() async {
    final biz = await ref.read(businessProvider.future);
    final db = ref.read(khataDbProvider);
    setState(() => _exporting = true);
    try {
      final paths = await Future.wait([
        db.exportProductsCsv(biz.id),
        db.exportInvoicesCsv(biz.id),
        db.exportPartiesCsv(biz.id),
        db.exportExpensesCsv(biz.id),
        db.exportPurchaseOrdersCsv(biz.id),
        db.exportGstReportCsv(biz.id),
      ]);
      await Share.shareXFiles([
        for (final pth in paths) XFile(pth),
      ], text: '${biz.name} — Complete CSV Export Bundle');
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final biz = ref.watch(businessProvider).valueOrNull;
    final db = ref.watch(khataDbProvider);
    final products = ref.watch(productsProvider).valueOrNull ?? [];
    final invoices = ref.watch(invoicesProvider).valueOrNull ?? [];
    final parties = ref.watch(partiesProvider).valueOrNull ?? [];
    final expenses = ref.watch(expensesProvider).valueOrNull ?? [];
    final pos = ref.watch(purchaseOrdersProvider).valueOrNull ?? [];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          s.isHi ? 'पूरा डेटा एक्सपोर्ट करें' : 'Export all my data',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 40),
        children: [
          Card(
            color: KhataColors.brandNavy,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    biz?.name ?? s.appName,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 17,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    s.isHi
                        ? 'Excel / Google Sheets / Tally के लिए सभी CSV फाइलें 1-टैप में एक्सपोर्ट करें।'
                        : 'Export clean CSV spreadsheets & JSON archives for Excel, Sheets, or CA filing.',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.8),
                      fontSize: 12.5,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: KhataColors.emerald,
                      ),
                      onPressed: (_exporting || biz == null)
                          ? null
                          : _exportAllBundle,
                      icon: const Icon(Icons.archive_outlined),
                      label: Text(
                        _exporting
                            ? 'Preparing...'
                            : (s.isHi
                                  ? 'सभी 6 CSV एक साथ शेयर करें'
                                  : 'Export & Share All 6 CSV Files'),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: Column(
              children: [
                _ExportTile(
                  icon: Icons.inventory_2_outlined,
                  title: 'Products Catalog CSV',
                  subtitle:
                      '${products.length} items (name, SKU, barcode, HSN, prices, stock)',
                  onTap: (_exporting || biz == null)
                      ? null
                      : () => _exportAndShare(
                          () => db.exportProductsCsv(biz.id),
                          'Products CSV',
                        ),
                ),
                const Divider(height: 1),
                _ExportTile(
                  icon: Icons.receipt_long_outlined,
                  title: 'Sales, Estimates & Challans CSV',
                  subtitle: '${invoices.length} bills & documents',
                  onTap: (_exporting || biz == null)
                      ? null
                      : () => _exportAndShare(
                          () => db.exportInvoicesCsv(biz.id),
                          'Invoices CSV',
                        ),
                ),
                const Divider(height: 1),
                _ExportTile(
                  icon: Icons.people_outline_rounded,
                  title: 'Customers & Suppliers Khata CSV',
                  subtitle: '${parties.length} parties with balances & points',
                  onTap: (_exporting || biz == null)
                      ? null
                      : () => _exportAndShare(
                          () => db.exportPartiesCsv(biz.id),
                          'Parties CSV',
                        ),
                ),
                const Divider(height: 1),
                _ExportTile(
                  icon: Icons.account_balance_wallet_outlined,
                  title: 'Expenses Register CSV',
                  subtitle: '${expenses.length} recorded expenses',
                  onTap: (_exporting || biz == null)
                      ? null
                      : () => _exportAndShare(
                          () => db.exportExpensesCsv(biz.id),
                          'Expenses CSV',
                        ),
                ),
                const Divider(height: 1),
                _ExportTile(
                  icon: Icons.local_shipping_outlined,
                  title: 'Purchase Orders CSV',
                  subtitle: '${pos.length} supplier orders',
                  onTap: (_exporting || biz == null)
                      ? null
                      : () => _exportAndShare(
                          () => db.exportPurchaseOrdersCsv(biz.id),
                          'Purchase Orders CSV',
                        ),
                ),
                const Divider(height: 1),
                _ExportTile(
                  icon: Icons.bar_chart_rounded,
                  title: 'GST / Tax Summary CSV',
                  subtitle: 'CGST, SGST, IGST & taxable totals per invoice',
                  onTap: (_exporting || biz == null)
                      ? null
                      : () => _exportAndShare(
                          () => db.exportGstReportCsv(biz.id),
                          'GST Summary CSV',
                        ),
                ),
                const Divider(height: 1),
                _ExportTile(
                  icon: Icons.data_object_rounded,
                  title: 'Full JSON Database Archive',
                  subtitle: 'All businesses, settings, staff, accounts & bills',
                  onTap: _exporting
                      ? null
                      : () => _exportAndShare(
                          () => db.exportJsonBackup(),
                          'KhataOne Full JSON Export',
                        ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: () => context.push('/csv-import'),
            icon: const Icon(Icons.upload_file_outlined),
            label: Text(
              s.isHi
                  ? 'CSV से प्रोडक्ट्स इम्पोर्ट करें'
                  : 'Import Products from CSV',
            ),
          ),
        ],
      ),
    );
  }
}

class _ExportTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback? onTap;

  const _ExportTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: onTap,
      leading: CircleAvatar(
        backgroundColor: KhataColors.brandIndigo.withOpacity(0.10),
        child: Icon(icon, color: KhataColors.brandIndigo, size: 20),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
      trailing: const Icon(Icons.download_outlined),
    );
  }
}

/// 100% Offline Multi-Device Sync over Local Wi-Fi (HTTP LAN Host/Client) & Sync File Merge.
class MultiDeviceSyncScreen extends ConsumerStatefulWidget {
  const MultiDeviceSyncScreen({super.key});

  @override
  ConsumerState<MultiDeviceSyncScreen> createState() =>
      _MultiDeviceSyncScreenState();
}

class _MultiDeviceSyncScreenState extends ConsumerState<MultiDeviceSyncScreen> {
  HttpServer? _server;
  String? _hostUrl;
  bool _busy = false;
  final _urlCtrl = TextEditingController();
  String _lastSyncMsg = '';

  @override
  void dispose() {
    _server?.close(force: true);
    _urlCtrl.dispose();
    super.dispose();
  }

  Future<String> _findLocalIp() async {
    try {
      final interfaces = await NetworkInterface.list(
        type: InternetAddressType.IPv4,
        includeLoopback: false,
      );
      for (final iface in interfaces) {
        for (final addr in iface.addresses) {
          if (!addr.isLoopback) return addr.address;
        }
      }
    } catch (_) {}
    return '127.0.0.1';
  }

  Future<void> _toggleHostServer() async {
    if (_server != null) {
      await _server!.close(force: true);
      setState(() {
        _server = null;
        _hostUrl = null;
      });
      return;
    }

    setState(() => _busy = true);
    try {
      HttpServer server;
      try {
        server = await HttpServer.bind(InternetAddress.anyIPv4, 8765);
      } catch (_) {
        server = await HttpServer.bind(InternetAddress.anyIPv4, 0);
      }
      final ip = await _findLocalIp();
      final db = ref.read(khataDbProvider);

      server.listen((HttpRequest req) async {
        if (req.uri.path == '/sync') {
          final payload = await db.buildJsonBackupPayload();
          req.response.statusCode = HttpStatus.ok;
          req.response.headers.contentType = ContentType.json;
          req.response.write(payload);
        } else {
          req.response.statusCode = HttpStatus.ok;
          req.response.write('KhataOne Local Sync Ready');
        }
        await req.response.close();
      });

      if (!mounted) {
        await server.close(force: true);
        return;
      }
      setState(() {
        _server = server;
        _hostUrl = 'http://$ip:${server.port}/sync';
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Cannot start LAN sync: $e')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _pullFromHost() async {
    var rawUrl = _urlCtrl.text.trim();
    if (rawUrl.isEmpty) return;
    if (!rawUrl.startsWith('http://') && !rawUrl.startsWith('https://')) {
      rawUrl = 'http://$rawUrl';
    }
    if (!rawUrl.endsWith('/sync')) {
      rawUrl = rawUrl.endsWith('/') ? '${rawUrl}sync' : '$rawUrl/sync';
    }

    setState(() => _busy = true);
    try {
      final client = HttpClient()
        ..connectionTimeout = const Duration(seconds: 6);
      final req = await client.getUrl(Uri.parse(rawUrl));
      final res = await req.close();
      final body = await utf8.decoder.bind(res).join();
      client.close();

      final merged = await ref.read(khataDbProvider).mergeJsonSyncPayload(body);
      invalidateAllBusinessData(ref);
      await ref
          .read(khataDbProvider)
          .setKv('last_sync_at', '${DateTime.now().millisecondsSinceEpoch}');
      if (mounted) {
        setState(
          () => _lastSyncMsg =
              'Merged $merged records from $rawUrl (${DateFormat('hh:mm a').format(DateTime.now())})',
        );
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Synced $merged records over local Wi-Fi!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Sync failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _mergeFromFile() async {
    final res = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    final path = res?.files.single.path;
    if (path == null) return;
    setState(() => _busy = true);
    try {
      final raw = await File(path).readAsString();
      final merged = await ref.read(khataDbProvider).mergeJsonSyncPayload(raw);
      invalidateAllBusinessData(ref);
      if (mounted) {
        setState(
          () =>
              _lastSyncMsg = 'Merged $merged records from ${p.basename(path)}',
        );
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Merged $merged records cleanly!')),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Merge failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final db = ref.watch(khataDbProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          s.isHi ? 'मल्टी-डिवाइस सिंक (Offline LAN)' : 'Multi-device sync',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 40),
        children: [
          Card(
            color: KhataColors.brandNavy,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.wifi_tethering,
                        color: KhataColors.emeraldBright,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Zero-Cloud Local Wi-Fi Sync',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    s.isHi
                        ? 'बिना इंटरनेट और बिना लॉगिन के एक ही Wi-Fi / हॉटस्पॉट पर दो फ़ोन या PC के बीच डेटा सिंक करें।'
                        : 'Sync shops, products, parties & bills directly between devices on the same Wi-Fi or hotspot — no internet or login needed.',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.84),
                      fontSize: 12.5,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Host Section
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.isHi
                        ? '1. इस डिवाइस से शेयर करें (Host)'
                        : '1. Share from this device (Host)',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _hostUrl == null
                        ? 'Start local Wi-Fi server so another phone/PC can pull & merge your shop data.'
                        : 'Server active! Scan this QR or enter URL on your second device:',
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: KhataColors.mutedSlate,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (_hostUrl != null) ...[
                    Center(
                      child: Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: QrImageView(
                          data: _hostUrl!,
                          size: 140,
                          backgroundColor: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Center(
                      child: SelectableText(
                        _hostUrl!,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          color: KhataColors.brandIndigo,
                        ),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(
                        backgroundColor: _server == null
                            ? KhataColors.brandIndigo
                            : KhataColors.accentCoral,
                      ),
                      onPressed: _busy ? null : _toggleHostServer,
                      icon: Icon(
                        _server == null ? Icons.play_arrow_rounded : Icons.stop,
                      ),
                      label: Text(
                        _server == null
                            ? 'Start Local Wi-Fi Sync Host'
                            : 'Stop Sync Host',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Client Pull Section
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.isHi
                        ? '2. दूसरे डिवाइस से डेटा लें (Pull & Merge)'
                        : '2. Pull & Merge from Host Device',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _urlCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Host URL or IP:Port',
                            hintText: '192.168.1.25:8765',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton.filledTonal(
                        tooltip: 'Scan Host QR',
                        onPressed: () async {
                          final code = await context.push<String>(
                            '/scanner?pick=1',
                          );
                          if (code != null && code.trim().isNotEmpty) {
                            setState(() => _urlCtrl.text = code.trim());
                          }
                        },
                        icon: const Icon(Icons.qr_code_scanner_rounded),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.tonalIcon(
                      onPressed: _busy ? null : _pullFromHost,
                      icon: const Icon(Icons.sync_rounded),
                      label: Text(_busy ? 'Syncing...' : 'Connect & Merge Now'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),

          // Offline File Sync Fallback
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.isHi
                        ? '3. फ़ाइल द्वारा ऑफ़लाइन सिंक'
                        : '3. Offline File Sync (Nearby Share / USB)',
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _busy
                              ? null
                              : () async {
                                  final path = await db.exportJsonBackup();
                                  await Share.shareXFiles([
                                    XFile(path),
                                  ], text: 'KhataOne Sync Package');
                                },
                          icon: const Icon(Icons.upload_outlined),
                          label: const Text('Send Sync File'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: _busy ? null : _mergeFromFile,
                          icon: const Icon(Icons.merge_type_rounded),
                          label: const Text('Merge Sync File'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (_lastSyncMsg.isNotEmpty) ...[
            const SizedBox(height: 10),
            Card(
              color: KhataColors.softEmerald(
                Theme.of(context).brightness == Brightness.dark,
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Text(
                  _lastSyncMsg,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: KhataColors.emerald,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
