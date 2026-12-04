import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../core/models/models.dart';
import '../../core/state/app_providers.dart';
import '../../core/theme/app_theme.dart';

class SalesScreen extends ConsumerWidget {
  const SalesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(stringsProvider);
    final biz = ref.watch(businessProvider).valueOrNull;
    final symbol = biz?.currencySymbol ?? '₹';
    final invoicesAsync = ref.watch(invoicesProvider);

    return invoicesAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error: $e')),
      data: (list) {
        final totalSales = list.fold(0.0, (sum, inv) => sum + inv.grandTotal);
        final totalDue = list.fold(0.0, (sum, inv) => sum + inv.dueAmount);

        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Expanded(
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.isHi
                                  ? 'कुल बिक्री (${list.length})'
                                  : 'Total Sales (${list.length})',
                              style: const TextStyle(
                                fontSize: 12,
                                color: KhataColors.mutedSlate,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '$symbol${totalSales.toStringAsFixed(2)}',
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
                              s.isHi ? 'कुल बकाया (Due)' : 'Total Due',
                              style: const TextStyle(
                                fontSize: 12,
                                color: KhataColors.mutedSlate,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '$symbol${totalDue.toStringAsFixed(2)}',
                              style: TextStyle(
                                fontSize: 19,
                                fontWeight: FontWeight.w800,
                                color: totalDue > 0
                                    ? KhataColors.accentCoral
                                    : KhataColors.emerald,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: list.isEmpty
                  ? Center(
                      child: Text(
                        s.isHi
                            ? 'अभी कोई बिल नहीं बना है।'
                            : 'No bills yet. Make your first sale in POS!',
                        style: const TextStyle(color: KhataColors.mutedSlate),
                      ),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(14, 0, 14, 24),
                      itemCount: list.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (_, idx) {
                        final inv = list[idx];
                        final dt = DateTime.fromMillisecondsSinceEpoch(
                          inv.createdAt,
                        );
                        final dateStr = DateFormat('dd MMM, hh:mm a')
                            .format(dt);
                        final statusColor = inv.status == 'paid'
                            ? KhataColors.emerald
                            : (inv.status == 'partial'
                                  ? KhataColors.amber
                                  : KhataColors.danger);

                        return Card(
                          child: ListTile(
                            onTap: () =>
                                context.push('/invoice-detail', extra: inv),
                            title: Row(
                              children: [
                                Text(
                                  inv.billNo,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: statusColor.withOpacity(0.12),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    inv.status.toUpperCase(),
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      color: statusColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            subtitle: Text(
                              '${inv.partyName} • $dateStr • ${formatPaymentLabel(inv.paymentModes)}',
                            ),
                            trailing: Text(
                              '$symbol${inv.grandTotal.toStringAsFixed(2)}',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                decoration: inv.status == 'cancelled'
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        );
      },
    );
  }
}
