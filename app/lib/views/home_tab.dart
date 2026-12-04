import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';
import '../viewmodels/children_view_model.dart';
import '../viewmodels/schedule_view_model.dart';
import 'child_actions.dart';
import 'format.dart';
import 'widgets.dart';

/// Beranda: greeting, next vaccine, progress, quick menu, upcoming schedules.
class HomeTab extends StatelessWidget {
  final void Function(int tabIndex) onGoTo;
  const HomeTab({super.key, required this.onGoTo});

  @override
  Widget build(BuildContext context) {
    final kids = context.watch<ChildrenViewModel>();
    final sched = context.watch<ScheduleViewModel>();
    final child = kids.selected;
    if (child == null) return const SizedBox.shrink();

    final pending = sched.schedules
        .where((s) => s.status == 'MENDATANG' || s.status == 'TERTUNDA')
        .toList()
      ..sort((a, b) => a.targetDate.compareTo(b.targetDate));
    final missed = sched.schedules.where((s) => s.status == 'TERLEWAT').toList()
      ..sort((a, b) => a.targetDate.compareTo(b.targetDate));
    final Schedule? next = pending.isNotEmpty ? pending.first : (missed.isNotEmpty ? missed.first : null);
    final report = sched.completeness;

    return RefreshIndicator(
      onRefresh: sched.load,
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          GradientHeader(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(14)),
                      child: const Icon(Icons.child_care, color: AppColors.tealDark),
                    ),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('ImuniKu',
                              style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w700)),
                          Text('Pantau Imunisasi Anak', style: TextStyle(color: AppColors.whiteA70, fontSize: 12)),
                        ],
                      ),
                    ),
                    InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () => onGoTo(4),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: const BoxDecoration(color: AppColors.whiteA20, shape: BoxShape.circle),
                        child: const Icon(Icons.settings_outlined, color: Colors.white),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => showChildSwitcher(context, kids),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 28,
                        backgroundColor: AppColors.whiteA20,
                        child: Icon(child.gender == 'P' ? Icons.girl : Icons.boy, color: Colors.white, size: 34),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Halo,', style: TextStyle(color: AppColors.whiteA70, fontSize: 13)),
                            Text(child.fullName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w700)),
                            Text(ageText(child.birthDate),
                                style: const TextStyle(color: AppColors.whiteA70, fontSize: 13)),
                          ],
                        ),
                      ),
                      const Icon(Icons.unfold_more, color: Colors.white),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                _NextCard(next: next, loading: sched.loading && sched.schedules.isEmpty),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (sched.error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(sched.error!, style: const TextStyle(color: Colors.red)),
                  ),
                _ProgressCard(report: report),
                const SizedBox(height: 24),
                const Text('Menu Cepat',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.ink)),
                const SizedBox(height: 14),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _QuickItem(
                      icon: Icons.calendar_month_outlined,
                      label: 'Jadwal',
                      colors: const [Color(0xFF00BFA6), Color(0xFF00A5C2)],
                      onTap: () => onGoTo(1),
                    ),
                    _QuickItem(
                      icon: Icons.description_outlined,
                      label: 'Riwayat',
                      colors: const [Color(0xFF16B5E0), Color(0xFF4F8DF7)],
                      onTap: () => onGoTo(2),
                    ),
                    _QuickItem(
                      icon: Icons.notifications_none,
                      label: 'Pengingat',
                      colors: const [Color(0xFF3B9CFF), Color(0xFF0EA5FF)],
                      onTap: () => showMessage(context, 'Fitur pengingat segera hadir.'),
                    ),
                    _QuickItem(
                      icon: Icons.place_outlined,
                      label: 'Cari Faskes',
                      colors: const [Color(0xFF10B981), Color(0xFF00BFA6)],
                      onTap: () => onGoTo(3),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    const Expanded(
                      child: Text('Jadwal Mendatang',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.ink)),
                    ),
                    TextButton(
                      onPressed: () => onGoTo(1),
                      child: const Text('Lihat Semua >'),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                if (pending.isEmpty)
                  const AppCard(
                    child: Text('Tidak ada jadwal mendatang.', style: TextStyle(color: AppColors.muted)),
                  ),
                for (final s in pending.take(3))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: AppCard(
                      onTap: () => onGoTo(1),
                      child: Row(
                        children: [
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: AppColors.yellowSoft,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.vaccines, color: AppColors.amber),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(s.vaccineName,
                                    style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.ink)),
                                const SizedBox(height: 2),
                                Text(fmtDate(s.targetDate),
                                    style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                              ],
                            ),
                          ),
                          const Icon(Icons.chevron_right, color: AppColors.muted),
                        ],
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
}

class _NextCard extends StatelessWidget {
  final Schedule? next;
  final bool loading;
  const _NextCard({required this.next, required this.loading});

  @override
  Widget build(BuildContext context) {
    final n = next;
    final overdue = n != null && n.status == 'TERLEWAT';
    return AppCard(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Imunisasi Berikutnya', style: TextStyle(color: AppColors.muted, fontSize: 13)),
                const SizedBox(height: 4),
                Text(
                  loading ? 'Memuat...' : (n?.vaccineName ?? 'Semua imunisasi selesai'),
                  style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: AppColors.ink),
                ),
                if (n != null) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(Icons.calendar_today_outlined,
                          size: 16, color: overdue ? Colors.red.shade700 : AppColors.tealDark),
                      const SizedBox(width: 6),
                      Text(
                        dueText(n.targetDate),
                        style: TextStyle(color: overdue ? Colors.red.shade700 : AppColors.ink),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(color: AppColors.mint, borderRadius: BorderRadius.circular(16)),
            child: Icon(n == null ? Icons.verified_outlined : Icons.schedule, color: AppColors.tealDark, size: 28),
          ),
        ],
      ),
    );
  }
}

class _ProgressCard extends StatelessWidget {
  final Completeness? report;
  const _ProgressCard({required this.report});

  @override
  Widget build(BuildContext context) {
    final r = report;
    final percent = r?.percent ?? 0;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text('Progress Imunisasi',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.ink)),
              ),
              Text('${percent.toStringAsFixed(0)}%',
                  style: const TextStyle(fontWeight: FontWeight.w700, color: AppColors.tealDark)),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: (percent / 100).clamp(0.0, 1.0),
              minHeight: 10,
              backgroundColor: const Color(0xFFE8EEF1),
              valueColor: const AlwaysStoppedAnimation<Color>(AppColors.teal),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            r == null ? 'Memuat...' : '${r.completed} dari ${r.total} imunisasi selesai',
            style: const TextStyle(color: AppColors.muted, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _QuickItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final List<Color> colors;
  final VoidCallback onTap;
  const _QuickItem({required this.icon, required this.label, required this.colors, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: onTap,
          child: Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              gradient: LinearGradient(colors: colors, begin: Alignment.topLeft, end: Alignment.bottomRight),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Icon(icon, color: Colors.white, size: 28),
          ),
        ),
        const SizedBox(height: 6),
        Text(label, style: const TextStyle(fontSize: 12, color: AppColors.ink)),
      ],
    );
  }
}