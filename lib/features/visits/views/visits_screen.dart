import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';

import '../../../app/routes/app_routes.dart';
import '../../../data/models/visit_model.dart';
import '../controllers/visit_controller.dart';

class VisitsScreen extends StatefulWidget {
  const VisitsScreen({super.key});

  @override
  State<VisitsScreen> createState() => _VisitsScreenState();
}

class _VisitsScreenState extends State<VisitsScreen> {
  late final VisitController controller;

  @override
  void initState() {
    super.initState();
    controller = Get.find<VisitController>();
    WidgetsBinding.instance.addPostFrameCallback((_) => controller.loadVisits());
  }

  @override
  Widget build(BuildContext context) {
    final todayLabel = DateFormat('EEEE, MMMM d').format(DateTime.now());
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Works Without Signal',
          style: TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh visits',
            onPressed: controller.loadVisits,
            icon: const Icon(Icons.refresh_rounded),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Today’s visits',
                        style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                              letterSpacing: -0.5,
                            ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        todayLabel,
                        style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                              color: const Color(0xFF64716D),
                            ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Obx(() {
                    if (controller.isLoading.value && controller.visits.isEmpty) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    if (controller.errorMessage.value != null &&
                        controller.visits.isEmpty) {
                      return _MessageState(
                        icon: Icons.cloud_off_outlined,
                        title: 'Visits aren’t available',
                        message: controller.errorMessage.value!,
                        actionLabel: 'Try again',
                        onAction: controller.loadVisits,
                      );
                    }
                    if (controller.visits.isEmpty) {
                      return _MessageState(
                        icon: Icons.storefront_outlined,
                        title: 'No visits yet',
                        message: 'Your visits for today will appear here.',
                      );
                    }
                    return RefreshIndicator(
                      onRefresh: controller.loadVisits,
                      child: ListView.separated(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 100),
                        itemCount: controller.visits.length,
                        separatorBuilder: (_, _) => const SizedBox(height: 12),
                        itemBuilder: (context, index) =>
                            _VisitCard(visit: controller.visits[index]),
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Get.toNamed(AppRoutes.addVisit),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Add visit'),
      ),
    );
  }
}

class _VisitCard extends StatelessWidget {
  const _VisitCard({required this.visit});

  final VisitModel visit;

  @override
  Widget build(BuildContext context) {
    final statusColor = visit.isSynced
        ? const Color(0xFF26734D)
        : const Color(0xFF9A6414);
    final statusBackground = visit.isSynced
        ? const Color(0xFFE8F4EC)
        : const Color(0xFFFFF3DC);
    return Card(
      margin: EdgeInsets.zero,
      color: Colors.white,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: Color(0xFFE7ECEA)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    visit.shopName,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF1B2824),
                        ),
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: statusBackground,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    visit.isSynced ? 'Synced' : 'Pending',
                    style: TextStyle(
                      color: statusColor,
                      fontWeight: FontWeight.w600,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 9),
            Row(
              children: [
                const Icon(Icons.check_circle_outline, size: 16, color: Color(0xFF687772)),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    visit.outcome,
                    style: const TextStyle(
                      color: Color(0xFF475650),
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                const Icon(Icons.schedule_rounded, size: 15, color: Color(0xFF7B8984)),
                const SizedBox(width: 5),
                Text(
                  DateFormat.jm().format(visit.createdAt),
                  style: const TextStyle(color: Color(0xFF687772), fontSize: 13),
                ),
              ],
            ),
            if (visit.note?.isNotEmpty ?? false) ...[
              const SizedBox(height: 12),
              Text(
                visit.note!,
                style: const TextStyle(color: Color(0xFF687772), height: 1.4),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _MessageState extends StatelessWidget {
  const _MessageState({
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 48, color: const Color(0xFF91A19A)),
            const SizedBox(height: 16),
            Text(
              title,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: const TextStyle(color: Color(0xFF687772), height: 1.4),
              textAlign: TextAlign.center,
            ),
            if (actionLabel != null) ...[
              const SizedBox(height: 16),
              OutlinedButton(onPressed: onAction, child: Text(actionLabel!)),
            ],
          ],
        ),
      ),
    );
  }
}
