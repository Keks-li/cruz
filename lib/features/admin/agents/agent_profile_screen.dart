import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/providers.dart';
import '../../../core/theme.dart';
import '../../../providers/admin_providers.dart';
import '../../../providers/agent_providers.dart';
import '../../../data/models/profile.dart';
import '../../../data/models/payment.dart';

/// Selected date provider for admin agent profile view
final adminAgentSelectedDateProvider = StateProvider.family<DateTime, String>((ref, agentId) {
  return DateTime.now();
});

class AgentProfileScreen extends ConsumerWidget {
  final Profile agent;

  const AgentProfileScreen({super.key, required this.agent});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedDate = ref.watch(adminAgentSelectedDateProvider(agent.id));
    final dailyCollectionAsync = ref.watch(
      agentDailyCollectionForAdminProvider((agentId: agent.id, date: selectedDate)),
    );
    final dailyPaymentsAsync = ref.watch(
      agentDailyPaymentsForAdminProvider((agentId: agent.id, date: selectedDate)),
    );
    final customerCountAsync = ref.watch(
      agentCustomerCountForAdminProvider(agent.id),
    );
    final dailyRegistrationsAsync = ref.watch(
      agentDailyRegistrationsForAdminProvider((agentId: agent.id, date: selectedDate)),
    );
    final cyclesAsync = ref.watch(cyclesListProvider);
    final currentCycleAsync = ref.watch(currentAdminCycleProvider);

    return Scaffold(
      backgroundColor: AppTheme.adminBackgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded, color: AppTheme.adminTextColor),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Agent Profile',
              style: TextStyle(
                color: AppTheme.adminTextColor,
                fontWeight: FontWeight.w800,
              ),
            ),
            currentCycleAsync.when(
              data: (cycle) => Text(
                cycle != null
                    ? '${cycle.name}${cycle.isActive ? " (Active Cycle)" : ""}'
                    : 'No Cycle Selected',
                style: TextStyle(
                  fontSize: 12,
                  color: cycle?.isActive == true
                      ? AppTheme.adminAccentRevenue
                      : Colors.grey.shade600,
                  fontWeight: FontWeight.w600,
                ),
              ),
              loading: () => const SizedBox.shrink(),
              error: (_, __) => const SizedBox.shrink(),
            ),
          ],
        ),
        actions: [
          cyclesAsync.when(
            data: (cycles) {
              final currentCycle = currentCycleAsync.value;
              return Container(
                margin: const EdgeInsets.only(right: 16),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppTheme.adminPrimaryColor.withOpacity(0.06),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.adminPrimaryColor.withOpacity(0.15)),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<int?>(
                    value: currentCycle?.id,
                    icon: const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      size: 18,
                      color: AppTheme.adminPrimaryColor,
                    ),
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      color: AppTheme.adminPrimaryColor,
                      fontSize: 13,
                    ),
                    items: cycles.map((c) {
                      return DropdownMenuItem<int?>(
                        value: c.id,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              c.isActive
                                  ? Icons.play_circle_filled_rounded
                                  : Icons.history_rounded,
                              size: 16,
                              color: c.isActive ? AppTheme.adminAccentRevenue : Colors.grey,
                            ),
                            const SizedBox(width: 6),
                            Text('${c.name}${c.isActive ? ' (Active)' : ''}'),
                          ],
                        ),
                      );
                    }).toList(),
                    onChanged: (newId) {
                      ref.read(selectedCycleIdProvider.notifier).state = newId;
                      ref.invalidate(dashboardStatsProvider);
                      ref.invalidate(allCustomersProvider);
                      ref.invalidate(agentDailyCollectionForAdminProvider);
                      ref.invalidate(agentDailyPaymentsForAdminProvider);
                      ref.invalidate(agentCustomerCountForAdminProvider);
                      ref.invalidate(agentDailyRegistrationsForAdminProvider);
                    },
                  ),
                ),
              );
            },
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Agent Info Card
            _buildAgentInfoCard(context),
            const SizedBox(height: 24),

            // Daily Collection Card with Date Picker (Point 9)
            _buildDailyCollectionCard(context, ref, selectedDate, dailyCollectionAsync),
            const SizedBox(height: 16),

            // Daily Registrations Card
            _buildDailyRegistrationsCard(selectedDate, dailyRegistrationsAsync),
            const SizedBox(height: 16),

            // Customer Count Card
            _buildCustomerCountCard(customerCountAsync),
            const SizedBox(height: 32),

            // Collections History for Selected Date
            _buildCollectionsHistorySection(context, ref, dailyPaymentsAsync, selectedDate),
          ],
        ),
      ),
    );
  }

  Widget _buildAgentInfoCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: AppTheme.cardShadow,
        border: Border.all(color: Colors.grey.shade100),
      ),
      child: Row(
        children: [
          Container(
            height: 64,
            width: 64,
            decoration: BoxDecoration(
              color: agent.isActive
                  ? AppTheme.adminAccentRevenue.withOpacity(0.1)
                  : Colors.grey.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.person_rounded,
              color: agent.isActive ? AppTheme.adminAccentRevenue : Colors.grey.shade400,
              size: 32,
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  agent.fullName ?? 'Agent',
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: AppTheme.adminTextColor,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  agent.email ?? 'No email',
                  style: TextStyle(
                    color: Colors.grey.shade500,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: agent.isActive
                        ? AppTheme.adminAccentRevenue.withOpacity(0.1)
                        : Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    agent.isActive ? 'ACTIVE' : 'INACTIVE',
                    style: TextStyle(
                      color: agent.isActive ? AppTheme.adminAccentRevenue : Colors.grey.shade600,
                      fontWeight: FontWeight.w800,
                      fontSize: 10,
                      letterSpacing: 1,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDailyCollectionCard(
    BuildContext context,
    WidgetRef ref,
    DateTime selectedDate,
    AsyncValue<double> dailyCollectionAsync,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.adminPrimaryColor,
        borderRadius: BorderRadius.circular(24),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                "TOTAL COLLECTED",
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.5,
                ),
              ),
              // Date Picker Button
              InkWell(
                onTap: () => _selectDate(context, ref, selectedDate),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.calendar_today_rounded, color: Colors.white, size: 14),
                      const SizedBox(width: 6),
                      Text(
                        _formatDate(selectedDate),
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          dailyCollectionAsync.when(
            data: (collection) => Text(
              'GHC ${collection.toStringAsFixed(2)}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 36,
                fontWeight: FontWeight.w800,
              ),
            ),
            loading: () => const SizedBox(
              height: 36,
              child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
            ),
            error: (_, __) => const Text(
              'Error loading',
              style: TextStyle(color: Colors.white70),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDailyRegistrationsCard(
    DateTime selectedDate,
    AsyncValue<int> dailyRegistrationsAsync,
  ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.adminAccentRevenue.withOpacity(0.1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.person_add_rounded,
              color: AppTheme.adminAccentRevenue,
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'TOTAL REGISTERED ${_formatDateLabel(selectedDate)}',
                  style: TextStyle(
                    color: Colors.grey.shade500,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 4),
                dailyRegistrationsAsync.when(
                  data: (count) => Text(
                    '$count',
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.adminTextColor,
                    ),
                  ),
                  loading: () => const SizedBox(
                    height: 28,
                    width: 28,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  error: (_, __) => const Text('Error', style: TextStyle(color: AppTheme.dangerColor)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCustomerCountCard(AsyncValue<int> customerCountAsync) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade200),
        boxShadow: AppTheme.cardShadow,
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppTheme.adminPrimaryColor.withOpacity(0.1),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.group_rounded,
              color: AppTheme.adminPrimaryColor,
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'TOTAL PRODUCTS REGISTERED',
                  style: TextStyle(
                    color: Colors.grey.shade500,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 4),
                customerCountAsync.when(
                  data: (count) => Text(
                    '$count',
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w800,
                      color: AppTheme.adminTextColor,
                    ),
                  ),
                  loading: () => const SizedBox(
                    height: 28,
                    width: 28,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  error: (_, __) => const Text('Error', style: TextStyle(color: AppTheme.dangerColor)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCollectionsHistorySection(
    BuildContext context,
    WidgetRef ref,
    AsyncValue<List<Payment>> dailyPaymentsAsync,
    DateTime selectedDate,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'COLLECTIONS - ${_formatDate(selectedDate)}',
              style: TextStyle(
                color: Colors.grey.shade600,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 1,
              ),
            ),
            Text(
              dailyPaymentsAsync.when(
                data: (payments) => '${payments.length} transactions',
                loading: () => '...',
                error: (_, __) => 'Error',
              ),
              style: TextStyle(
                color: Colors.grey.shade400,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        dailyPaymentsAsync.when(
          data: (payments) {
            if (payments.isEmpty) {
              return Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(vertical: 40),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: Column(
                  children: [
                    Icon(Icons.receipt_long_rounded, size: 40, color: Colors.grey.shade300),
                    const SizedBox(height: 12),
                    Text(
                      'No collections for this date',
                      style: TextStyle(color: Colors.grey.shade400, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
              );
            }

            return Column(
              children: payments
                  .map((payment) => _buildPaymentHistoryItem(context, ref, payment))
                  .toList(),
            );
          },
          loading: () => const Center(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 40),
              child: CircularProgressIndicator(color: AppTheme.adminPrimaryColor),
            ),
          ),
          error: (error, _) => Center(
            child: Text('Error: $error', style: const TextStyle(color: AppTheme.dangerColor)),
          ),
        ),
      ],
    );
  }

  Widget _buildPaymentHistoryItem(
    BuildContext context,
    WidgetRef ref,
    Payment payment,
  ) {
    final timeStr =
        '${payment.timestamp.hour.toString().padLeft(2, '0')}:${payment.timestamp.minute.toString().padLeft(2, '0')}';

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: payment.isApproved ? Colors.grey.shade200 : Colors.orange.shade200,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: (payment.isApproved ? AppTheme.adminAccentRevenue : Colors.orange)
                  .withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              payment.isApproved ? Icons.check_rounded : Icons.schedule_rounded,
              color: payment.isApproved ? AppTheme.adminAccentRevenue : Colors.orange.shade700,
              size: 20,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        payment.customerName ?? 'Customer',
                        style: const TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 15,
                          color: AppTheme.adminTextColor,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (!payment.isApproved) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.orange.shade50,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          'PENDING',
                          style: TextStyle(
                            color: Colors.orange.shade800,
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${payment.productName ?? 'Product'} • $timeStr',
                  style: TextStyle(
                    color: Colors.grey.shade500,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'GHC ${payment.amountPaid.toStringAsFixed(0)}',
                style: TextStyle(
                  color: payment.isApproved ? AppTheme.adminAccentRevenue : Colors.orange.shade700,
                  fontWeight: FontWeight.w800,
                  fontSize: 16,
                ),
              ),
              if (payment.boxesEquivalent != null)
                Text(
                  '${payment.boxesEquivalent} Boxes',
                  style: TextStyle(
                    color: Colors.grey.shade500,
                    fontWeight: FontWeight.w600,
                    fontSize: 11,
                  ),
                ),
            ],
          ),
          const SizedBox(width: 8),
          IconButton(
            tooltip: 'Delete collection permanently',
            onPressed: () => _confirmDeletePayment(context, ref, payment),
            icon: const Icon(
              Icons.delete_outline_rounded,
              color: AppTheme.dangerColor,
              size: 22,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmDeletePayment(
    BuildContext context,
    WidgetRef ref,
    Payment payment,
  ) async {
    final cycleName = ref.read(currentAdminCycleProvider).value?.name ?? 'current cycle';
    var isDeleting = false;

    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (dialogContext, setDialogState) {
            return AlertDialog(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
              title: const Row(
                children: [
                  Icon(Icons.warning_amber_rounded, color: AppTheme.dangerColor),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Delete Collection?',
                      style: TextStyle(fontWeight: FontWeight.w800),
                    ),
                  ),
                ],
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'This will permanently delete this collection from $cycleName and update the customer balance, product balance, and cycle totals accordingly.',
                    style: TextStyle(color: Colors.grey.shade700, height: 1.4),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.red.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.red.shade100),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          payment.customerName ?? 'Customer',
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            color: AppTheme.adminTextColor,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          payment.productName ?? 'Product',
                          style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'GHC ${payment.amountPaid.toStringAsFixed(2)}'
                          '${payment.boxesEquivalent != null ? ' (${payment.boxesEquivalent} Boxes)' : ''}',
                          style: const TextStyle(
                            color: AppTheme.dangerColor,
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: isDeleting ? null : () => Navigator.of(dialogContext).pop(),
                  child: const Text('Cancel'),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.dangerColor,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  onPressed: isDeleting
                      ? null
                      : () async {
                          setDialogState(() => isDeleting = true);
                          try {
                            await ref.read(paymentRepositoryProvider).deletePayment(payment.id);

                            // Refresh all cycle-scoped admin & agent totals and balances.
                            ref.invalidate(agentDailyCollectionForAdminProvider);
                            ref.invalidate(agentDailyPaymentsForAdminProvider);
                            ref.invalidate(dailyCollectionsProvider);
                            ref.invalidate(dashboardStatsProvider);
                            ref.invalidate(allCustomersProvider);
                            ref.invalidate(pendingPaymentApprovalsProvider);
                            ref.invalidate(pendingEditRequestsProvider);
                            ref.invalidate(allEditRequestsProvider);
                            ref.invalidate(customerProductsProvider(payment.customerId));
                            ref.invalidate(customerPaymentHistoryProvider(payment.customerId));
                            ref.invalidate(assignedCustomersProvider);
                            ref.invalidate(agentDailyCollectionProvider);
                            ref.invalidate(agentDailyPaymentsProvider);
                            ref.invalidate(agentStatsProvider);
                            ref.invalidate(agentPaymentsProvider);

                            if (dialogContext.mounted) {
                              Navigator.of(dialogContext).pop();
                            }
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    'Deleted GHC ${payment.amountPaid.toStringAsFixed(2)} collection and updated $cycleName totals.',
                                    style: const TextStyle(fontWeight: FontWeight.w600),
                                  ),
                                  backgroundColor: AppTheme.adminPrimaryColor,
                                  behavior: SnackBarBehavior.floating,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              );
                            }
                          } catch (e) {
                            if (dialogContext.mounted) {
                              setDialogState(() => isDeleting = false);
                            }
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(
                                    e.toString().replaceAll('Exception: ', ''),
                                  ),
                                  backgroundColor: AppTheme.dangerColor,
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                            }
                          }
                        },
                  child: isDeleting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Delete Permanently',
                          style: TextStyle(fontWeight: FontWeight.w700),
                        ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Future<void> _selectDate(BuildContext context, WidgetRef ref, DateTime currentDate) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: currentDate,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: const ColorScheme.light(
              primary: AppTheme.adminPrimaryColor,
              onPrimary: Colors.white,
              surface: Colors.white,
              onSurface: AppTheme.adminTextColor,
            ),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      ref.read(adminAgentSelectedDateProvider(agent.id).notifier).state = picked;
    }
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dateToCheck = DateTime(date.year, date.month, date.day);

    if (dateToCheck == today) {
      return 'Today';
    } else if (dateToCheck == today.subtract(const Duration(days: 1))) {
      return 'Yesterday';
    }
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  String _formatDateLabel(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final dateToCheck = DateTime(date.year, date.month, date.day);

    if (dateToCheck == today) {
      return 'TODAY';
    } else if (dateToCheck == today.subtract(const Duration(days: 1))) {
      return 'YESTERDAY';
    }
    return 'ON ${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }
}
