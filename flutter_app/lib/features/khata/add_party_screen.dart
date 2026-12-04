import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/models/models.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';

/// Khazana-style Add / Edit Customer & Supplier page:
/// Organized into Contact card (Name, Phone number (optional), Email (optional)),
/// Opening balance card (Opening balance + Balance type receive/pay),
/// expandable More details (Credit limit, GSTIN (optional), Address (optional), Note),
/// and Save & new / Save bottom bar.
class AddPartyScreen extends ConsumerStatefulWidget {
  final String initialKind; // 'customer' | 'supplier'
  final PartyAccount? existing;

  const AddPartyScreen({
    super.key,
    this.initialKind = 'customer',
    this.existing,
  });

  @override
  ConsumerState<AddPartyScreen> createState() => _AddPartyScreenState();
}

class _AddPartyScreenState extends ConsumerState<AddPartyScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _openBalCtrl;
  late final TextEditingController _creditLimitCtrl;
  late final TextEditingController _gstCtrl;
  late final TextEditingController _addressCtrl;
  late final TextEditingController _noteCtrl;

  late String _kind;
  bool _receiveBalance = true; // true: To receive, false: To pay
  bool _showCreditTax = false;
  bool _showAddressNote = false;
  bool _saving = false;

  bool get _isEdit => widget.existing != null && widget.existing!.id.isNotEmpty;

  @override
  void initState() {
    super.initState();
    final p = widget.existing;
    _kind = p?.kind ?? widget.initialKind;
    _nameCtrl = TextEditingController(text: p?.name ?? '');
    _phoneCtrl = TextEditingController(text: p?.phone ?? '');
    _emailCtrl = TextEditingController();
    final bal = p?.balance ?? 0.0;
    _receiveBalance = bal >= 0;
    _openBalCtrl = TextEditingController(
      text: bal.abs() > 0 ? bal.abs().toStringAsFixed(0) : '',
    );
    _creditLimitCtrl = TextEditingController(
      text: (p?.creditLimit ?? 0) > 0 ? p!.creditLimit.toStringAsFixed(0) : '',
    );
    _gstCtrl = TextEditingController(text: p?.gstin ?? '');
    _addressCtrl = TextEditingController(text: p?.address ?? '');
    _noteCtrl = TextEditingController();

    _showCreditTax =
        (p?.creditLimit ?? 0) > 0 || (p?.gstin.isNotEmpty ?? false);
    _showAddressNote = p?.address.isNotEmpty ?? false;

    if (p != null && p.id.isNotEmpty) {
      _loadExtraMeta(p.id);
    }
  }

  Future<void> _loadExtraMeta(String id) async {
    final db = ref.read(khataDbProvider);
    final email = await db.getKv('party_email_$id');
    final note = await db.getKv('party_note_$id');
    if (!mounted) return;
    setState(() {
      if (email != null && email.isNotEmpty) _emailCtrl.text = email;
      if (note != null && note.isNotEmpty) {
        _noteCtrl.text = note;
        _showAddressNote = true;
      }
    });
  }

  @override
  void dispose() {
    for (final c in [
      _nameCtrl,
      _phoneCtrl,
      _emailCtrl,
      _openBalCtrl,
      _creditLimitCtrl,
      _gstCtrl,
      _addressCtrl,
      _noteCtrl,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  void _resetForNew() {
    _nameCtrl.clear();
    _phoneCtrl.clear();
    _emailCtrl.clear();
    _openBalCtrl.clear();
    _creditLimitCtrl.clear();
    _gstCtrl.clear();
    _addressCtrl.clear();
    _noteCtrl.clear();
    setState(() => _receiveBalance = _kind == 'customer');
  }

  Future<void> _save({required bool saveAndNew}) async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final biz = await ref.read(businessProvider.future);
      final rawBal = double.tryParse(_openBalCtrl.text.trim()) ?? 0.0;
      final signedBal = _receiveBalance ? rawBal.abs() : -rawBal.abs();
      final party = PartyAccount(
        id: _isEdit ? widget.existing!.id : '',
        businessId: biz.id,
        kind: _kind,
        name: _nameCtrl.text.trim(),
        phone: _phoneCtrl.text.trim(),
        gstin: _gstCtrl.text.trim().toUpperCase(),
        address: _addressCtrl.text.trim(),
        creditLimit: double.tryParse(_creditLimitCtrl.text.trim()) ?? 0.0,
        balance: signedBal,
        loyaltyPoints: widget.existing?.loyaltyPoints ?? 0,
      );

      await ref.read(partiesProvider.notifier).saveParty(party);
      final all = await ref.read(partiesProvider.future);
      final saved = _isEdit
          ? all.where((e) => e.id == party.id).firstOrNull
          : all
                .where(
                  (e) =>
                      e.kind == party.kind &&
                      e.name == party.name &&
                      e.phone == party.phone,
                )
                .lastOrNull;

      if (saved != null) {
        final db = ref.read(khataDbProvider);
        if (_emailCtrl.text.trim().isNotEmpty || _isEdit) {
          await db.setKv('party_email_${saved.id}', _emailCtrl.text.trim());
        }
        if (_noteCtrl.text.trim().isNotEmpty || _isEdit) {
          await db.setKv('party_note_${saved.id}', _noteCtrl.text.trim());
        }
      }

      if (!mounted) return;
      final s = ref.read(stringsProvider);
      if (saveAndNew) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              s.isHi
                  ? 'संपर्क सेव हो गया: ${party.name}'
                  : 'Saved: ${party.name}',
            ),
            duration: const Duration(milliseconds: 1000),
          ),
        );
        _resetForNew();
      } else {
        Navigator.pop(context, saved ?? party);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = ref.watch(stringsProvider);
    final biz = ref.watch(businessProvider).valueOrNull;
    final symbol = biz?.currencySymbol ?? '₹';
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isCustomer = _kind == 'customer';
    final canSave = _nameCtrl.text.trim().isNotEmpty && !_saving;

    final title = _isEdit
        ? (isCustomer
              ? (s.isHi ? 'ग्राहक बदलें' : 'Edit customer')
              : (s.isHi ? 'सप्लायर बदलें' : 'Edit supplier'))
        : (isCustomer
              ? (s.isHi ? 'नया ग्राहक जोड़ें' : 'Add customer')
              : (s.isHi ? 'नया सप्लायर जोड़ें' : 'Add new supplier'));

    return Scaffold(
      appBar: AppBar(
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w800)),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 6, 16, 24),
          children: [
            // Contact Identity Card
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Container(
                      width: 60,
                      height: 60,
                      decoration: BoxDecoration(
                        color: KhataColors.softIndigo(isDark),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Icon(
                        isCustomer
                            ? Icons.person_outline_rounded
                            : Icons.local_shipping_outlined,
                        size: 28,
                        color: isDark
                            ? KhataColors.navIndigoLight
                            : KhataColors.brandIndigo,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _nameCtrl,
                      onChanged: (_) => setState(() {}),
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                      decoration: InputDecoration(
                        hintText: isCustomer
                            ? (s.isHi ? 'ग्राहक का नाम' : 'Customer name')
                            : (s.isHi ? 'सप्लायर का नाम' : 'Supplier name'),
                        filled: true,
                        fillColor: isDark
                            ? KhataColors.darkSurface
                            : KhataColors.lightBg,
                      ),
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Required' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _phoneCtrl,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        labelText: s.isHi
                            ? 'फ़ोन नंबर (वैकल्पिक)'
                            : 'Phone number (optional)',
                        prefixIcon: const Icon(Icons.phone_outlined, size: 19),
                        isDense: true,
                        filled: true,
                        fillColor: isDark
                            ? KhataColors.darkSurface
                            : KhataColors.lightBg,
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: InputDecoration(
                        labelText: s.isHi
                            ? 'ईमेल (वैकल्पिक)'
                            : 'Email (optional)',
                        prefixIcon: const Icon(Icons.email_outlined, size: 19),
                        isDense: true,
                        filled: true,
                        fillColor: isDark
                            ? KhataColors.darkSurface
                            : KhataColors.lightBg,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Opening Balance Card (Khazana "Opening balance" + "Balance type")
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.isHi
                          ? 'शुरुआती बकाया (Opening balance)'
                          : 'Opening balance',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _openBalCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                      ),
                      decoration: InputDecoration(
                        prefixText: '$symbol ',
                        hintText: '0',
                        filled: true,
                        fillColor: isDark
                            ? KhataColors.darkSurface
                            : KhataColors.lightBg,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      s.isHi
                          ? 'बकाया का प्रकार'
                          : 'Balance type (receive / pay)',
                      style: const TextStyle(
                        fontSize: 12,
                        color: KhataColors.mutedSlate,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: isDark
                            ? KhataColors.darkSurface
                            : KhataColors.lightBg,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: isDark
                              ? KhataColors.darkBorder
                              : KhataColors.lightBorder,
                        ),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: _BalTypePill(
                              label: s.isHi
                                  ? 'लेना है (Receive)'
                                  : 'To Receive',
                              active: _receiveBalance,
                              activeColor: KhataColors.emerald,
                              onTap: () =>
                                  setState(() => _receiveBalance = true),
                            ),
                          ),
                          Expanded(
                            child: _BalTypePill(
                              label: s.isHi ? 'देना है (Pay)' : 'To Pay',
                              active: !_receiveBalance,
                              activeColor: KhataColors.accentCoral,
                              onTap: () =>
                                  setState(() => _receiveBalance = false),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // More Details (Credit limit, GSTIN, Address, Note)
            Text(
              s.isHi ? 'अन्य जानकारी (More details)' : 'More details',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 8),
            Card(
              child: Column(
                children: [
                  ListTile(
                    onTap: () =>
                        setState(() => _showCreditTax = !_showCreditTax),
                    leading: CircleAvatar(
                      radius: 16,
                      backgroundColor: KhataColors.softIndigo(isDark),
                      child: const Icon(
                        Icons.account_balance_outlined,
                        size: 17,
                        color: KhataColors.brandIndigo,
                      ),
                    ),
                    title: Text(
                      s.isHi ? 'उधार सीमा व GSTIN' : 'Credit limit & GSTIN',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    trailing: Icon(_showCreditTax ? Icons.remove : Icons.add),
                  ),
                  if (_showCreditTax)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                      child: Column(
                        children: [
                          TextFormField(
                            controller: _creditLimitCtrl,
                            keyboardType: const TextInputType.numberWithOptions(
                              decimal: true,
                            ),
                            decoration: InputDecoration(
                              labelText: s.isHi
                                  ? 'उधार सीमा (Credit limit)'
                                  : 'Credit limit',
                              prefixText: '$symbol ',
                              isDense: true,
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextFormField(
                            controller: _gstCtrl,
                            textCapitalization: TextCapitalization.characters,
                            decoration: InputDecoration(
                              labelText: isCustomer
                                  ? (s.isHi
                                        ? 'ग्राहक GSTIN (वैकल्पिक)'
                                        : 'Customer GSTIN')
                                  : (s.isHi
                                        ? 'सप्लायर GSTIN (वैकल्पिक)'
                                        : 'Supplier GSTIN'),
                              hintText: 'GSTIN (optional)',
                              isDense: true,
                            ),
                          ),
                        ],
                      ),
                    ),
                  const Divider(height: 1),
                  ListTile(
                    onTap: () =>
                        setState(() => _showAddressNote = !_showAddressNote),
                    leading: CircleAvatar(
                      radius: 16,
                      backgroundColor: KhataColors.softIndigo(isDark),
                      child: const Icon(
                        Icons.location_on_outlined,
                        size: 17,
                        color: KhataColors.brandIndigo,
                      ),
                    ),
                    title: Text(
                      s.isHi ? 'पता व नोट' : 'Address & note',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    trailing: Icon(_showAddressNote ? Icons.remove : Icons.add),
                  ),
                  if (_showAddressNote)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
                      child: Column(
                        children: [
                          TextFormField(
                            controller: _addressCtrl,
                            maxLines: 2,
                            decoration: InputDecoration(
                              labelText: s.isHi
                                  ? 'पता (वैकल्पिक)'
                                  : 'Address (optional)',
                              isDense: true,
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextFormField(
                            controller: _noteCtrl,
                            maxLines: 2,
                            decoration: InputDecoration(
                              labelText: isCustomer
                                  ? (s.isHi
                                        ? 'ग्राहक के लिए नोट'
                                        : 'Note for the customer')
                                  : (s.isHi
                                        ? 'सप्लायर के लिए नोट'
                                        : 'Note for the supplier'),
                              isDense: true,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 14),
          child: _isEdit
              ? SizedBox(
                  height: 50,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: KhataColors.brandIndigo,
                      shape: const StadiumBorder(),
                    ),
                    onPressed: canSave ? () => _save(saveAndNew: false) : null,
                    child: Text(
                      s.isHi ? 'सेव करें' : 'Save changes',
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                )
              : Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 50,
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            shape: const StadiumBorder(),
                            side: BorderSide(
                              color: isDark
                                  ? KhataColors.darkBorder
                                  : KhataColors.lightBorder,
                            ),
                          ),
                          onPressed: canSave
                              ? () => _save(saveAndNew: true)
                              : null,
                          child: Text(
                            s.isHi ? 'सेव व नया' : 'Save & new',
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: SizedBox(
                        height: 50,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: KhataColors.brandIndigo,
                            shape: const StadiumBorder(),
                          ),
                          onPressed: canSave
                              ? () => _save(saveAndNew: false)
                              : null,
                          child: Text(
                            s.isHi ? 'सेव करें' : 'Save contact',
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

class _BalTypePill extends StatelessWidget {
  final String label;
  final bool active;
  final Color activeColor;
  final VoidCallback onTap;

  const _BalTypePill({
    required this.label,
    required this.active,
    required this.activeColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: const EdgeInsets.symmetric(vertical: 9),
        decoration: BoxDecoration(
          color: active ? activeColor : Colors.transparent,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: active ? Colors.white : KhataColors.mutedSlate,
          ),
        ),
      ),
    );
  }
}
