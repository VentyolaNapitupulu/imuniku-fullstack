import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../viewmodels/auth_view_model.dart';
import '../viewmodels/children_view_model.dart';
import 'child_actions.dart';
import 'format.dart';
import 'widgets.dart';

/// Placeholder for features that do not have a backend yet.
class ComingSoonTab extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  const ComingSoonTab({super.key, required this.title, required this.subtitle, required this.icon});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        GradientHeader(child: HeaderTitle(title: title, subtitle: subtitle)),
        Padding(
          padding: const EdgeInsets.all(24),
          child: AppCard(
            padding: const EdgeInsets.all(28),
            child: Column(
              children: [
                Icon(icon, size: 48, color: AppColors.tealDark),
                const SizedBox(height: 12),
                const Text('Segera hadir',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.ink)),
                const SizedBox(height: 6),
                const Text('Fitur ini sedang dalam pengembangan.',
                    textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Pengaturan: account, children, and logout.
class SettingsTab extends StatelessWidget {
  const SettingsTab({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthViewModel>();
    final kids = context.watch<ChildrenViewModel>();

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        const GradientHeader(
          child: HeaderTitle(title: 'Pengaturan', subtitle: 'Akun dan data anak'),
        ),
        Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppCard(
                child: Row(
                  children: [
                    const CircleAvatar(
                      radius: 24,
                      backgroundColor: AppColors.mint,
                      child: Icon(Icons.person, color: AppColors.tealDark),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Text(auth.session?.fullName ?? '',
                          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: AppColors.ink)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              const Text('Anak',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.ink)),
              const SizedBox(height: 8),
              for (final c in kids.children)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: AppCard(
                    onTap: () => kids.select(c.id),
                    child: Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: AppColors.mint,
                          child: Icon(c.gender == 'P' ? Icons.girl : Icons.boy, color: AppColors.tealDark),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(c.fullName, style: const TextStyle(fontWeight: FontWeight.w600)),
                              Text('Lahir ${fmtDate(c.birthDate)}',
                                  style: const TextStyle(color: AppColors.muted, fontSize: 13)),
                            ],
                          ),
                        ),
                        if (c.id == kids.selected?.id)
                          const Icon(Icons.check_circle, color: AppColors.tealDark),
                      ],
                    ),
                  ),
                ),
              OutlinedButton.icon(
                icon: const Icon(Icons.add),
                label: const Text('Tambah anak'),
                onPressed: () => showAddChildDialog(context, kids),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: Colors.red.shade600),
                  icon: const Icon(Icons.logout),
                  label: const Text('Keluar'),
                  onPressed: () => context.read<AuthViewModel>().logout(),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}