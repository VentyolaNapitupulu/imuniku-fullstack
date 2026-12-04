import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';
import '../viewmodels/children_view_model.dart';
import '../viewmodels/schedule_view_model.dart';
import 'format.dart';
import 'widgets.dart';

/// Jadwal: full immunization schedule of the selected child.
class ScheduleTab extends StatelessWidget {
  const ScheduleTab({super.key});

  Future<void> _reschedule(BuildContext context, ScheduleViewModel vm, Schedule s) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 7)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365 * 3)),
    );
    if (picked == null) return;
    final error = await vm.reschedule(s.id, picked);
    if (context.mounted) showMessage(context, error ?? 'Jadwal ditunda ke ${fmtDate(picked)}.');
  }

  Future<void> _complete(BuildContext context, ScheduleViewModel vm, Schedule s) async {
    final error = await vm.complete(s.id);
    if (context.mounted) showMessage(context, error ?? '${s.vaccineName} ditandai selesai.');
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ScheduleViewModel>();
    final child = context.watch<ChildrenViewModel>().selected;
    final report = vm.completeness;

    return RefreshIndicator(
      onRefresh: vm.load,
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          GradientHeader(
            child: HeaderTitle(
              title: 'Jadwal Imunisasi',
              subtitle: child == null ? '' : 'Jadwal untuk ${child.fullName}',
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: vm.loading && vm.schedules.isEmpty
                ? const Padding(
                    padding: EdgeInsets.only(top: 48),
                    child: Center(child: CircularProgressIndicator()),
                  )
                : vm.error != null
                    ? Text(vm.error!)
                    : Column(
                        children: [
                          if (report != null) _ReportCard(report: report),
                          const SizedBox(height: 8),
                          for (final s in vm.schedules)
                            _ScheduleTile(
                              schedule: s,
                              onComplete: () => _complete(context, vm, s),
                              onReschedule: () => _reschedule(context, vm, s),
                            ),
                        ],
                      ),
          ),
        ],
      ),
    );
  }
}

class _ReportCard extends StatelessWidget {
  final Completeness report;
  const _ReportCard({required this.report});

  Widget _stat(String label, int value, Color color) => Column(
        children: [
          Text('$value', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: color)),
          Text(label, style: const TextStyle(fontSize: 12, color: AppColors.muted)),
        ],
      );

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Kelengkapan imunisasi: ${report.percent.toStringAsFixed(0)}%',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.ink)),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: (report.percent / 100).clamp(0.0, 1.0),
              minHeight: 8,
              backgroundColor: const Color(0xFFE8EEF1),
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.teal),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _stat('Selesai', report.completed, statusColor('SELESAI')),
              _stat('Mendatang', report.upcoming, statusColor('MENDATANG')),
              _stat('Ditunda', report.postponed, statusColor('TERTUNDA')),
              _stat('Terlewat', report.missed, statusColor('TERLEWAT')),
            ],
          ),
        ],
      ),
    );
  }
}

class _ScheduleTile extends StatelessWidget {
  final Schedule schedule;
  final VoidCallback onComplete;
  final VoidCallback onReschedule;
  const _ScheduleTile({required this.schedule, required this.onComplete, required this.onReschedule});

  @override
  Widget build(BuildContext context) {
    final s = schedule;
    final done = s.status == 'SELESAI';
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AppCard(
        padding: const EdgeInsets.fromLTRB(16, 12, 8, 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(color: statusColor(s.status), borderRadius: BorderRadius.circular(8)),
              child: Text(statusLabel(s.status),
                  style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(s.vaccineName,
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.ink)),
                  const SizedBox(height: 2),
                  Text(s.disease, style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                  const SizedBox(height: 2),
                  Text(
                    done && s.completedDate != null
                        ? 'Diberikan ${fmtDate(s.completedDate!)}'
                        : 'Target ${fmtDate(s.targetDate)}',
                    style: const TextStyle(color: AppColors.ink, fontSize: 13),
                  ),
                ],
              ),
            ),
            done
                ? const Padding(
                    padding: EdgeInsets.all(8),
                    child: Icon(Icons.check_circle, color: AppColors.tealDark),
                  )
                : PopupMenuButton<String>(
                    onSelected: (v) => v == 'done' ? onComplete() : onReschedule(),
                    itemBuilder: (_) => const [
                      PopupMenuItem(value: 'done', child: Text('Tandai selesai')),
                      PopupMenuItem(value: 'later', child: Text('Tunda jadwal')),
                    ],
                  ),
          ],
        ),
      ),
    );
  }
}