import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/models/models.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';

/// Offline Staff Management Screen (Owner, Manager, Cashier, Helper + Salary + Counter PIN).
class StaffScreen extends ConsumerWidget {
  const StaffScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final biz = ref.watch(businessProvider).valueOrNull;
    final symbol = biz?.currencySymbol ?? '₹';
    final staffAsync = ref.watch(staffMembersProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          s.isHi ? 'स्टाफ़ व कर्मचारी (Staff)' : 'Staff & Team',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
        actions: [
          IconButton(
            tooltip: s.isHi ? 'उपस्थिति व वेतन' : 'Attendance & Salary',
            onPressed: () => context.push('/attendance'),
            icon: const Icon(Icons.event_available_outlined),
          ),
          IconButton(
            tooltip: s.isHi ? 'ऐप लॉक / PIN' : 'App Lock & PINs',
            onPressed: () => context.push('/app-lock'),
            icon: const Icon(Icons.fingerprint_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: KhataColors.brandIndigo,
        foregroundColor: Colors.white,
        onPressed: () => _showStaffDialog(context, ref),
        icon: const Icon(Icons.person_add_alt_1_outlined),
        label: Text(s.isHi ? 'स्टाफ़ जोड़ें' : 'Add Staff'),
      ),
      body: staffAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (list) {
          final activeCount = list.where((m) => m.isActive).length;
          final monthlyPayroll = list
              .where((m) => m.isActive)
              .fold<double>(
                0,
                (sum, m) =>
                    sum +
                    (m.salaryType == 'daily'
                        ? m.salaryAmount * 30
                        : m.salaryAmount),
              );

          return ListView(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 96),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.isHi ? 'सक्रिय स्टाफ़' : 'Active Staff',
                              style: const TextStyle(
                                fontSize: 12,
                                color: KhataColors.mutedSlate,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '$activeCount / ${list.length}',
                              style: const TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.isHi
                                  ? 'अनुमानित मासिक वेतन'
                                  : 'Est. Monthly Payroll',
                              style: const TextStyle(
                                fontSize: 12,
                                color: KhataColors.mutedSlate,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '$symbol${monthlyPayroll.toStringAsFixed(0)}',
                              style: const TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                                color: KhataColors.brandIndigo,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Card(
                child: ListTile(
                  onTap: () => context.push('/attendance'),
                  leading: CircleAvatar(
                    backgroundColor: KhataColors.softIndigo(isDark),
                    child: const Icon(
                      Icons.event_available_outlined,
                      color: KhataColors.brandIndigo,
                    ),
                  ),
                  title: Text(
                    s.isHi ? 'उपस्थिति व वेतन रजिस्टर' : 'Attendance & Salary',
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    s.isHi
                        ? 'दैनिक हाज़िरी लगाएँ और वेतन भुगतान करें'
                        : 'Mark daily attendance and calculate monthly salary',
                  ),
                  trailing: const Icon(Icons.chevron_right),
                ),
              ),
              const SizedBox(height: 14),
              if (list.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        Icon(
                          Icons.groups_outlined,
                          size: 46,
                          color: KhataColors.mutedSlate.withOpacity(0.6),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          s.isHi
                              ? 'अभी कोई स्टाफ़ सदस्य नहीं जुड़ा है'
                              : 'No staff members added yet',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          s.isHi
                              ? 'कैशियर, मैनेजर या हेल्पर जोड़ें और उनकी हाज़िरी व सैलरी ट्रैक करें।'
                              : 'Add cashiers, managers or helpers to track attendance, salary & counter PINs offline.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: KhataColors.mutedSlate,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              else
                for (final m in list) ...[
                  Card(
                    child: ListTile(
                      onTap: () => _showStaffDialog(context, ref, existing: m),
                      leading: CircleAvatar(
                        backgroundColor: m.isActive
                            ? KhataColors.softIndigo(isDark)
                            : Colors.grey.withOpacity(0.18),
                        child: Text(
                          m.name.isNotEmpty ? m.name[0].toUpperCase() : 'S',
                          style: TextStyle(
                            fontWeight: FontWeight.w800,
                            color: m.isActive
                                ? KhataColors.brandIndigo
                                : KhataColors.mutedSlate,
                          ),
                        ),
                      ),
                      title: Row(
                        children: [
                          Flexible(
                            child: Text(
                              m.name,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: KhataColors.softIndigo(isDark),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              m.role.toUpperCase(),
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: KhataColors.brandIndigo,
                              ),
                            ),
                          ),
                        ],
                      ),
                      subtitle: Text(
                        '${m.phone.isEmpty ? 'No phone' : m.phone} • '
                        '$symbol${m.salaryAmount.toStringAsFixed(0)}/${m.salaryType == 'daily' ? 'day' : 'mo'}'
                        '${m.pinHash.isNotEmpty ? ' • PIN set' : ''}',
                      ),
                      trailing: IconButton(
                        icon: const Icon(Icons.delete_outline_rounded),
                        onPressed: () async {
                          await ref
                              .read(staffMembersProvider.notifier)
                              .deleteStaff(m.id);
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text('${m.name} moved to Recycle bin'),
                              ),
                            );
                          }
                        },
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
            ],
          );
        },
      ),
    );
  }

  Future<void> _showStaffDialog(
    BuildContext context,
    WidgetRef ref, {
    StaffMember? existing,
  }) async {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
    final salaryCtrl = TextEditingController(
      text: existing != null && existing.salaryAmount > 0
          ? existing.salaryAmount.toStringAsFixed(0)
          : '',
    );
    final pinCtrl = TextEditingController();
    String role = existing?.role ?? 'cashier';
    String salaryType = existing?.salaryType ?? 'monthly';
    bool isActive = existing?.isActive ?? true;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text(existing == null ? 'Add Staff Member' : 'Edit Staff'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Full Name *'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Phone Number'),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  value: role,
                  decoration: const InputDecoration(labelText: 'Role'),
                  items: const [
                    DropdownMenuItem(value: 'owner', child: Text('Owner')),
                    DropdownMenuItem(value: 'manager', child: Text('Manager')),
                    DropdownMenuItem(value: 'cashier', child: Text('Cashier')),
                    DropdownMenuItem(value: 'helper', child: Text('Helper')),
                  ],
                  onChanged: (v) => setState(() => role = v ?? 'cashier'),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: DropdownButtonFormField<String>(
                        value: salaryType,
                        decoration: const InputDecoration(
                          labelText: 'Pay Basis',
                        ),
                        items: const [
                          DropdownMenuItem(
                            value: 'monthly',
                            child: Text('Monthly'),
                          ),
                          DropdownMenuItem(
                            value: 'daily',
                            child: Text('Daily'),
                          ),
                        ],
                        onChanged: (v) =>
                            setState(() => salaryType = v ?? 'monthly'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: salaryCtrl,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(labelText: 'Salary'),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: pinCtrl,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  decoration: InputDecoration(
                    labelText: existing?.pinHash.isNotEmpty == true
                        ? 'New Counter PIN (leave blank to keep)'
                        : 'Counter PIN (4–6 digits, optional)',
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Active'),
                  value: isActive,
                  onChanged: (v) => setState(() => isActive = v),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: KhataColors.brandIndigo,
              ),
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty) return;
                final biz = await ref.read(businessProvider.future);
                final rawPin = pinCtrl.text.trim();
                await ref
                    .read(staffMembersProvider.notifier)
                    .saveStaff(
                      StaffMember(
                        id: existing?.id ?? '',
                        businessId: biz.id,
                        name: nameCtrl.text.trim(),
                        phone: phoneCtrl.text.trim(),
                        role: role,
                        salaryType: salaryType,
                        salaryAmount: double.tryParse(salaryCtrl.text) ?? 0,
                        pinHash: existing?.pinHash ?? '',
                        isActive: isActive,
                        joinedAt:
                            existing?.joinedAt ??
                            DateTime.now().millisecondsSinceEpoch,
                      ),
                      newRawPin: rawPin.length >= 4 ? rawPin : null,
                    );
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }
}

/// Dedicated App Lock & Security Policy Screen.
class AppLockScreen extends ConsumerWidget {
  const AppLockScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final pins = ref.watch(staffPinsProvider).valueOrNull ?? [];
    final staff = ref.watch(staffMembersProvider).valueOrNull ?? [];
    final prefsAsync = ref.watch(appLockPrefsProvider);
    final hasAnyPin =
        pins.isNotEmpty || staff.any((m) => m.isActive && m.pinHash.isNotEmpty);

    return Scaffold(
      appBar: AppBar(
        title: Text(
          s.isHi ? 'ऐप लॉक व सुरक्षा (App Lock)' : 'App Lock & Security',
          style: const TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: KhataColors.brandIndigo,
        foregroundColor: Colors.white,
        onPressed: () => _showAddPinDialog(context, ref),
        icon: const Icon(Icons.pin_outlined),
        label: Text(s.isHi ? 'PIN जोड़ें' : 'Add Counter PIN'),
      ),
      body: prefsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
        data: (prefs) => ListView(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 96),
          children: [
            Card(
              color: hasAnyPin
                  ? KhataColors.brandNavy
                  : KhataColors.brandIndigo.withOpacity(0.08),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          hasAnyPin
                              ? Icons.verified_user_rounded
                              : Icons.lock_open_rounded,
                          color: hasAnyPin
                              ? KhataColors.emeraldBright
                              : KhataColors.brandIndigo,
                          size: 28,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                hasAnyPin
                                    ? (s.isHi
                                          ? 'लोकल PIN सुरक्षा तैयार है'
                                          : 'Local Counter PIN Ready')
                                    : (s.isHi
                                          ? 'कोई PIN सेट नहीं है'
                                          : 'No Counter PIN Set'),
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: hasAnyPin ? Colors.white : null,
                                ),
                              ),
                              Text(
                                s.isHi
                                    ? 'सभी PIN आपके डिवाइस पर SHA-256 से ऑफ़लाइन सुरक्षित रहते हैं।'
                                    : '100% offline SHA-256 counter lock — no cloud account needed.',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: hasAnyPin
                                      ? Colors.white.withOpacity(0.8)
                                      : KhataColors.mutedSlate,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (hasAnyPin) ...[
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton.icon(
                          style: FilledButton.styleFrom(
                            backgroundColor: KhataColors.accentCoral,
                          ),
                          onPressed: () {
                            ref.read(appLockedProvider.notifier).state = true;
                            Navigator.pop(context);
                          },
                          icon: const Icon(Icons.lock_rounded),
                          label: Text(
                            s.isHi
                                ? 'अभी काउंटर लॉक करें'
                                : 'Lock Counter Screen Now',
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              s.isHi ? 'सुरक्षा नियम' : 'Protection Rules',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: [
                  SwitchListTile(
                    title: Text(
                      s.isHi ? 'ऐप खुलते ही लॉक करें' : 'Lock app on launch',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      s.isHi
                          ? 'कम से कम 1 PIN होने पर लागू'
                          : 'Requires counter PIN when opening app',
                    ),
                    value: prefs.lockOnLaunch,
                    onChanged: (v) => ref
                        .read(appLockPrefsProvider.notifier)
                        .save(prefs.copyWith(lockOnLaunch: v)),
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    title: Text(
                      s.isHi
                          ? 'सेटिंग्स व बैकअप के लिए PIN'
                          : 'Protect Shop Settings & Backup',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    value: prefs.requirePinSettings,
                    onChanged: (v) => ref
                        .read(appLockPrefsProvider.notifier)
                        .save(prefs.copyWith(requirePinSettings: v)),
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    title: Text(
                      s.isHi
                          ? 'रिपोर्ट्स व खाताबही के लिए PIN'
                          : 'Protect Reports & Books',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    value: prefs.requirePinReports,
                    onChanged: (v) => ref
                        .read(appLockPrefsProvider.notifier)
                        .save(prefs.copyWith(requirePinReports: v)),
                  ),
                  const Divider(height: 1),
                  SwitchListTile(
                    title: Text(
                      s.isHi
                          ? 'डिलीट / रीसायकल बिन के लिए PIN'
                          : 'Protect Delete & Recycle Bin',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    value: prefs.requirePinDelete,
                    onChanged: (v) => ref
                        .read(appLockPrefsProvider.notifier)
                        .save(prefs.copyWith(requirePinDelete: v)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Text(
              '${s.isHi ? 'काउंटर PIN सूची' : 'Counter PINs'} (${pins.length})',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            if (pins.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    s.isHi ? 'नीचे "PIN जोड़ें" दबाकर 4–6 अंकों का PIN बनाएँ।' : 'Tap "Add Counter PIN" below to create a 4–6 digit offline PIN.',
                    style: const TextStyle(color: KhataColors.mutedSlate),
                  ),
                ),
              )
            else
              for (final p in pins) ...[
                Card(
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
                      'Role: ${p.role.toUpperCase()} • SHA-256 Local Hash',
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline_rounded),
                      onPressed: () =>
                          ref.read(staffPinsProvider.notifier).deletePin(p.id),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
              ],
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
          title: const Text('Add Counter PIN'),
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
              style: FilledButton.styleFrom(
                backgroundColor: KhataColors.brandIndigo,
              ),
              onPressed: () async {
                if (nameCtrl.text.trim().isEmpty ||
                    pinCtrl.text.trim().length < 4) {
                  return;
                }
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

/// Offline Staff Attendance & Monthly Salary Calculator Screen.
class AttendanceSalaryScreen extends ConsumerStatefulWidget {
  const AttendanceSalaryScreen({super.key});

  @override
  ConsumerState<AttendanceSalaryScreen> createState() =>
      _AttendanceSalaryScreenState();
}

class _AttendanceSalaryScreenState
    extends ConsumerState<AttendanceSalaryScreen> {
  DateTime _selectedDate = DateTime.now();
  DateTime _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  Map<String, String> _dayStatus = {};
  List<StaffAttendanceRecord> _monthRecords = [];
  bool _loading = true;

  String get _dateKey => DateFormat('yyyy-MM-dd').format(_selectedDate);
  String get _monthPrefix => DateFormat('yyyy-MM').format(_selectedMonth);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadData());
  }

  Future<void> _loadData() async {
    setState(() => _loading = true);
    try {
      final biz = await ref.read(businessProvider.future);
      final db = ref.read(khataDbProvider);
      final dayList = await db.loadAttendanceForDate(biz.id, _dateKey);
      final monthList = await db.loadAttendanceForMonth(biz.id, _monthPrefix);
      if (!mounted) return;
      setState(() {
        _dayStatus = {for (final r in dayList) r.staffId: r.status};
        _monthRecords = monthList;
        _loading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _setStatus(String staffId, String status) async {
    final biz = await ref.read(businessProvider.future);
    await ref
        .read(khataDbProvider)
        .markStaffAttendance(
          businessId: biz.id,
          staffId: staffId,
          dateKey: _dateKey,
          status: status,
        );
    await _loadData();
  }

  Future<void> _markAllPresent(List<StaffMember> activeStaff) async {
    final biz = await ref.read(businessProvider.future);
    final db = ref.read(khataDbProvider);
    for (final m in activeStaff) {
      await db.markStaffAttendance(
        businessId: biz.id,
        staffId: m.id,
        dateKey: _dateKey,
        status: 'present',
      );
    }
    await _loadData();
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final biz = ref.watch(businessProvider).valueOrNull;
    final symbol = biz?.currencySymbol ?? '₹';
    final staff = ref.watch(staffMembersProvider).valueOrNull ?? [];
    final activeStaff = staff.where((m) => m.isActive).toList();

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            s.isHi ? 'उपस्थिति व वेतन' : 'Attendance & Salary',
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
          actions: [
            TextButton.icon(
              onPressed: () => context.push('/staff'),
              icon: const Icon(Icons.groups_outlined, size: 18),
              label: Text(s.isHi ? 'स्टाफ़' : 'Staff'),
            ),
          ],
          bottom: TabBar(
            tabs: [
              Tab(text: s.isHi ? 'दैनिक हाज़िरी' : 'Daily Attendance'),
              Tab(text: s.isHi ? 'मासिक वेतन' : 'Monthly Salary'),
            ],
          ),
        ),
        body: staff.isEmpty
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.event_available_outlined,
                        size: 52,
                        color: KhataColors.mutedSlate,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        s.isHi
                            ? 'हाज़िरी लगाने के लिए पहले स्टाफ़ जोड़ें'
                            : 'Add staff members first to mark attendance',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: KhataColors.brandIndigo,
                        ),
                        onPressed: () => context.push('/staff'),
                        icon: const Icon(Icons.person_add_alt_1_outlined),
                        label: Text(s.isHi ? 'स्टाफ़ जोड़ें' : 'Go to Staff'),
                      ),
                    ],
                  ),
                ),
              )
            : TabBarView(
                children: [
                  // Tab 1: Daily Attendance
                  ListView(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 40),
                    children: [
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 6,
                          ),
                          child: Row(
                            children: [
                              IconButton(
                                onPressed: () {
                                  setState(
                                    () => _selectedDate = _selectedDate
                                        .subtract(const Duration(days: 1)),
                                  );
                                  _loadData();
                                },
                                icon: const Icon(Icons.chevron_left),
                              ),
                              Expanded(
                                child: InkWell(
                                  onTap: () async {
                                    final picked = await showDatePicker(
                                      context: context,
                                      initialDate: _selectedDate,
                                      firstDate: DateTime(2020),
                                      lastDate: DateTime(2035),
                                    );
                                    if (picked != null) {
                                      setState(() => _selectedDate = picked);
                                      _loadData();
                                    }
                                  },
                                  child: Column(
                                    children: [
                                      Text(
                                        DateFormat('EEE, dd MMM yyyy')
                                            .format(_selectedDate),
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 15,
                                        ),
                                      ),
                                      const Text(
                                        'Tap to change date',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: KhataColors.mutedSlate,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              IconButton(
                                onPressed: () {
                                  setState(
                                    () => _selectedDate = _selectedDate.add(
                                      const Duration(days: 1),
                                    ),
                                  );
                                  _loadData();
                                },
                                icon: const Icon(Icons.chevron_right),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${s.isHi ? 'सक्रिय स्टाफ़' : 'Active Staff'} (${activeStaff.length})',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 15,
                              ),
                            ),
                          ),
                          FilledButton.tonalIcon(
                            onPressed: activeStaff.isEmpty
                                ? null
                                : () => _markAllPresent(activeStaff),
                            icon: const Icon(Icons.done_all, size: 17),
                            label: Text(s.isHi ? 'सभी उपस्थित' : 'All Present'),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      if (_loading)
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.all(24),
                            child: CircularProgressIndicator(),
                          ),
                        )
                      else
                        for (final m in activeStaff) ...[
                          Card(
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          m.name,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                            fontSize: 15,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        m.role.toUpperCase(),
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: KhataColors.mutedSlate,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 6,
                                    children: [
                                      _AttendanceChip(
                                        label: s.isHi
                                            ? 'उपस्थित (P)'
                                            : 'Present',
                                        selected: _dayStatus[m.id] == 'present',
                                        color: KhataColors.emerald,
                                        onTap: () =>
                                            _setStatus(m.id, 'present'),
                                      ),
                                      _AttendanceChip(
                                        label: s.isHi ? 'आधा दिन' : 'Half Day',
                                        selected:
                                            _dayStatus[m.id] == 'half_day',
                                        color: KhataColors.amber,
                                        onTap: () =>
                                            _setStatus(m.id, 'half_day'),
                                      ),
                                      _AttendanceChip(
                                        label: s.isHi ? 'अनुपस्थित' : 'Absent',
                                        selected: _dayStatus[m.id] == 'absent',
                                        color: KhataColors.danger,
                                        onTap: () => _setStatus(m.id, 'absent'),
                                      ),
                                      _AttendanceChip(
                                        label: s.isHi ? 'अवकाश' : 'Paid Leave',
                                        selected: _dayStatus[m.id] == 'leave',
                                        color: KhataColors.brandIndigo,
                                        onTap: () => _setStatus(m.id, 'leave'),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                        ],
                    ],
                  ),

                  // Tab 2: Monthly Salary
                  ListView(
                    padding: const EdgeInsets.fromLTRB(14, 12, 14, 40),
                    children: [
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 6,
                          ),
                          child: Row(
                            children: [
                              IconButton(
                                onPressed: () {
                                  setState(() {
                                    _selectedMonth = DateTime(
                                      _selectedMonth.year,
                                      _selectedMonth.month - 1,
                                    );
                                  });
                                  _loadData();
                                },
                                icon: const Icon(Icons.chevron_left),
                              ),
                              Expanded(
                                child: Text(
                                  DateFormat('MMMM yyyy')
                                      .format(_selectedMonth),
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                              IconButton(
                                onPressed: () {
                                  setState(() {
                                    _selectedMonth = DateTime(
                                      _selectedMonth.year,
                                      _selectedMonth.month + 1,
                                    );
                                  });
                                  _loadData();
                                },
                                icon: const Icon(Icons.chevron_right),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      for (final m in staff) ...[
                        _SalaryCard(
                          member: m,
                          symbol: symbol,
                          month: _selectedMonth,
                          records: _monthRecords
                              .where((r) => r.staffId == m.id)
                              .toList(),
                          onPay: (earned) =>
                              _paySalaryDialog(context, symbol, m, earned),
                        ),
                        const SizedBox(height: 8),
                      ],
                    ],
                  ),
                ],
              ),
      ),
    );
  }

  Future<void> _paySalaryDialog(
    BuildContext context,
    String symbol,
    StaffMember m,
    double suggestedAmount,
  ) async {
    final amtCtrl = TextEditingController(
      text: suggestedAmount.toStringAsFixed(0),
    );
    String mode = 'cash';

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setState) => AlertDialog(
          title: Text('Pay Salary — ${m.name}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: amtCtrl,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(labelText: 'Amount ($symbol)'),
              ),
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                value: mode,
                decoration: const InputDecoration(labelText: 'Payment Mode'),
                items: const [
                  DropdownMenuItem(value: 'cash', child: Text('Cash')),
                  DropdownMenuItem(value: 'upi', child: Text('UPI / Bank')),
                ],
                onChanged: (v) => setState(() => mode = v ?? 'cash'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: KhataColors.brandIndigo,
              ),
              onPressed: () async {
                final amt = double.tryParse(amtCtrl.text) ?? 0;
                if (amt <= 0) return;
                await ref
                    .read(expensesProvider.notifier)
                    .addExpense(
                      'Staff Salary',
                      amt,
                      mode,
                      'Salary for ${m.name} (${DateFormat('MMM yyyy').format(_selectedMonth)})',
                    );
                ref.invalidate(activityLogsProvider);
                if (ctx.mounted) Navigator.pop(ctx);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Recorded salary expense $symbol${amt.toStringAsFixed(0)} for ${m.name}',
                      ),
                    ),
                  );
                }
              },
              child: const Text('Record Salary Expense'),
            ),
          ],
        ),
      ),
    );
  }
}

class _AttendanceChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback onTap;

  const _AttendanceChip({
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(
        label,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          color: selected ? Colors.white : color,
        ),
      ),
      selected: selected,
      selectedColor: color,
      backgroundColor: color.withOpacity(0.10),
      side: BorderSide(color: color.withOpacity(0.35)),
      onSelected: (_) => onTap(),
    );
  }
}

class _SalaryCard extends StatelessWidget {
  final StaffMember member;
  final String symbol;
  final DateTime month;
  final List<StaffAttendanceRecord> records;
  final ValueChanged<double> onPay;

  const _SalaryCard({
    required this.member,
    required this.symbol,
    required this.month,
    required this.records,
    required this.onPay,
  });

  @override
  Widget build(BuildContext context) {
    final present = records.where((r) => r.status == 'present').length;
    final half = records.where((r) => r.status == 'half_day').length;
    final leave = records.where((r) => r.status == 'leave').length;
    final absent = records.where((r) => r.status == 'absent').length;
    final payableDays = present + (half * 0.5) + leave;
    final daysInMonth = DateTime(month.year, month.month + 1, 0).day;
    final earned = member.salaryType == 'daily'
        ? member.salaryAmount * payableDays
        : (member.salaryAmount / daysInMonth) * payableDays;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        member.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.w800,
                          fontSize: 15,
                        ),
                      ),
                      Text(
                        'Base: $symbol${member.salaryAmount.toStringAsFixed(0)}/${member.salaryType == 'daily' ? 'day' : 'month'}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: KhataColors.mutedSlate,
                        ),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '$symbol${earned.toStringAsFixed(0)}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: KhataColors.emerald,
                      ),
                    ),
                    const Text(
                      'Earned',
                      style: TextStyle(
                        fontSize: 11,
                        color: KhataColors.mutedSlate,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: Text(
                    'P: $present • Half: $half • Leave: $leave • A: $absent',
                    style: const TextStyle(
                      fontSize: 12,
                      color: KhataColors.mutedSlate,
                    ),
                  ),
                ),
                FilledButton.tonal(
                  onPressed: earned > 0 ? () => onPay(earned) : null,
                  child: const Text('Pay Salary'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
