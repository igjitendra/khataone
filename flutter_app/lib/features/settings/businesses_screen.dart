import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/catalog/niche_catalogs.dart';
import '../../core/models/models.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';

/// Local Multi-Business Switcher (Zero Login — switch or create shops stored locally in SQLite).
class BusinessesScreen extends ConsumerWidget {
  const BusinessesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final active = ref.watch(businessProvider).valueOrNull;
    final listAsync = ref.watch(allBusinessesProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          s.isHi ? 'मेरे व्यापार / दुकानें' : 'My Businesses (Local)',
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddBusinessDialog(context, ref),
        icon: const Icon(Icons.add_business),
        label: Text(s.isHi ? 'नया व्यापार जोड़ें' : 'Add Business'),
      ),
      body: listAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (list) => ListView.separated(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 88),
          itemCount: list.length,
          separatorBuilder: (_, __) => const SizedBox(height: 8),
          itemBuilder: (_, idx) {
            final b = list[idx];
            final isActive = b.id == active?.id;
            return Card(
              child: ListTile(
                onTap: () async {
                  if (!isActive) {
                    await ref
                        .read(businessProvider.notifier)
                        .switchBusiness(b.id);
                  }
                  if (context.mounted) Navigator.pop(context);
                },
                leading: CircleAvatar(
                  backgroundColor: isActive
                      ? KhataColors.emerald
                      : KhataColors.brandNavy.withOpacity(0.12),
                  child: Icon(
                    Icons.storefront,
                    color: isActive ? Colors.white : KhataColors.brandNavy,
                  ),
                ),
                title: Text(
                  b.name,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: Text(
                  '${b.taxMode.name} • ${b.currencyCode} (${b.currencySymbol})',
                ),
                trailing: isActive
                    ? const Chip(label: Text('Active'))
                    : const Icon(Icons.swap_horiz),
              ),
            );
          },
        ),
      ),
    );
  }

  Future<void> _showAddBusinessDialog(
    BuildContext context,
    WidgetRef ref,
  ) async {
    final nameCtrl = TextEditingController();
    TaxMode mode = TaxMode.indiaGst;
    String nicheId = 'grocery';

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('New Local Business'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Business Name *'),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: nicheId,
                decoration: const InputDecoration(
                  labelText: 'What do you sell?',
                ),
                items: [
                  for (final n in businessNiches)
                    DropdownMenuItem(value: n.id, child: Text(n.labelEn)),
                ],
                onChanged: (v) => setState(() => nicheId = v ?? 'grocery'),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<TaxMode>(
                value: mode,
                decoration: const InputDecoration(labelText: 'Tax Mode'),
                items: const [
                  DropdownMenuItem(
                    value: TaxMode.indiaGst,
                    child: Text('India GST'),
                  ),
                  DropdownMenuItem(
                    value: TaxMode.uaeVat,
                    child: Text('UAE VAT'),
                  ),
                  DropdownMenuItem(
                    value: TaxMode.saudiZatca,
                    child: Text('Saudi ZATCA'),
                  ),
                  DropdownMenuItem(value: TaxMode.none, child: Text('No Tax')),
                ],
                onChanged: (v) => setState(() => mode = v ?? TaxMode.indiaGst),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) return;
                await ref
                    .read(businessProvider.notifier)
                    .createBusiness(
                      nameCtrl.text.trim(),
                      mode,
                      nicheId: nicheId,
                    );
                if (ctx.mounted) Navigator.pop(ctx);
                if (context.mounted) {
                  context.push('/ready-list?niche=$nicheId');
                }
              },
              child: const Text('Create & Pick Products'),
            ),
          ],
        ),
      ),
    );
  }
}
