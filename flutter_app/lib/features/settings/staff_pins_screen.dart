import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';

/// Optional Local Staff PIN Lock Screen (100% offline, zero login).
class StaffPinsScreen extends ConsumerWidget {
  const StaffPinsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final pinsAsync = ref.watch(staffPinsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          s.isHi ? 'वैकल्पिक लोकल PIN लॉक' : 'Optional Local Staff PIN',
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showAddPinDialog(context, ref),
        icon: const Icon(Icons.lock_outline),
        label: Text(s.isHi ? 'PIN जोड़ें' : 'Add Local PIN'),
      ),
      body: pinsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (pins) => ListView(
          padding: const EdgeInsets.fromLTRB(14, 14, 14, 88),
          children: [
            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Text(
                  s.isHi
                      ? 'यह पूरी तरह वैकल्पिक है। कोई ऑनलाइन लॉगिन नहीं है — यदि आप काउंटर पर किसी स्टाफ को डिवाइस देते हैं, तो आप यहाँ से लोकल 4-अंकों का PIN लॉक सेट कर सकते हैं।'
                      : 'Completely optional & 100% offline. No login is ever required; add a local 4-digit PIN only if you want to lock the counter screen.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
            ),
            const SizedBox(height: 12),
            if (pins.isNotEmpty) ...[
              FilledButton.icon(
                onPressed: () {
                  ref.read(appLockedProvider.notifier).state = true;
                  Navigator.pop(context);
                },
                icon: const Icon(Icons.lock),
                label: Text(
                  s.isHi ? 'अभी स्क्रीन लॉक करें' : 'Lock Counter Screen Now',
                ),
              ),
              const SizedBox(height: 14),
            ],
            for (final p in pins)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Card(
                  child: ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: Color(0x1F1D254C),
                      child: Icon(
                        Icons.badge_outlined,
                        color: KhataColors.brandNavy,
                      ),
                    ),
                    title: Text(
                      p.name,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      'Role: ${p.role.toUpperCase()} • PIN stored as SHA-256 locally',
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () =>
                          ref.read(staffPinsProvider.notifier).deletePin(p.id),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _showAddPinDialog(BuildContext context, WidgetRef ref) async {
    final nameCtrl = TextEditingController(text: 'Owner');
    final pinCtrl = TextEditingController();
    String role = 'owner';

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: const Text('Add Local Counter PIN'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameCtrl,
                decoration: const InputDecoration(labelText: 'Name *'),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                value: role,
                decoration: const InputDecoration(labelText: 'Role'),
                items: const [
                  DropdownMenuItem(value: 'owner', child: Text('Owner')),
                  DropdownMenuItem(value: 'manager', child: Text('Manager')),
                  DropdownMenuItem(value: 'cashier', child: Text('Cashier')),
                ],
                onChanged: (v) => setState(() => role = v ?? 'owner'),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: pinCtrl,
                obscureText: true,
                keyboardType: TextInputType.number,
                maxLength: 6,
                decoration: const InputDecoration(labelText: '4–6 Digit PIN *'),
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
                if (nameCtrl.text.trim().isEmpty ||
                    pinCtrl.text.trim().length < 4)
                  return;
                await ref
                    .read(staffPinsProvider.notifier)
                    .addPin(nameCtrl.text.trim(), role, pinCtrl.text.trim());
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Save PIN'),
            ),
          ],
        ),
      ),
    );
  }
}
