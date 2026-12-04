import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../services/repository.dart';
import '../viewmodels/schedule_view_model.dart';
import 'format.dart';

class SchedulePage extends StatelessWidget {
  final Child child;
  const SchedulePage({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (ctx) => ScheduleViewModel(ctx.read<ImunikuRepository>(), child.id)..load(),
      child: _ScheduleView(child: child),
    );
  }
}

class _ScheduleView extends StatelessWidget {
  final Child child;
  const _ScheduleView({required this.child});

  Future<void> _reschedule(BuildContext context, Schedule s) async {
    final vm = context.read<ScheduleViewModel>();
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

  Future<void> _complete(BuildContext context, Schedule s) async {
    final vm = context.read<ScheduleViewModel>();
    final error = await vm.complete(s.id);
    if (context.mounted) showMessage(context, error ?? '${s.vaccineName} ditandai selesai.');
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ScheduleViewModel>();
    final report = vm.completeness;

    return Scaffold(
      appBar: AppBar(title: Text('Jadwal ${child.fullName}')),
      body: vm.loading && vm.schedules.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : vm.error != null
              ? Center(child: Text(vm.error!))
              : RefreshIndicator(
                  onRefresh: vm.load,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      if (report != null) _ReportCard(report: report),
                      const SizedBox(height: 8),
                      for (final s in vm.schedules) _ScheduleTile(
                        schedule: s,
                        onComplete: () => _complete(context, s),
                        onReschedule: () => _reschedule(context, s),
                      ),
                    ],
                  ),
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
          Text(label, style: const TextStyle(fontSize: 12)),
        ],
      );

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Kelengkapan imunisasi: ${report.percent.toStringAsFixed(0)}%',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            LinearProgressIndicator(value: report.percent / 100, minHeight: 8),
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
    return Card(
      child: ListTile(
        title: Text(s.vaccineName),
        subtitle: Text(
          '${s.disease}\n${done && s.completedDate != null ? 'Diberikan ${fmtDate(s.completedDate!)}' : 'Target ${fmtDate(s.targetDate)}'}',
        ),
        isThreeLine: true,
        leading: Chip(
          label: Text(statusLabel(s.status), style: const TextStyle(color: Colors.white, fontSize: 11)),
          backgroundColor: statusColor(s.status),
          padding: EdgeInsets.zero,
        ),
        trailing: done
            ? const Icon(Icons.check_circle, color: Colors.green)
            : PopupMenuButton<String>(
                onSelected: (v) => v == 'done' ? onComplete() : onReschedule(),
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'done', child: Text('Tandai selesai')),
                  PopupMenuItem(value: 'later', child: Text('Tunda jadwal')),
                ],
              ),
      ),
    );
  }
}
