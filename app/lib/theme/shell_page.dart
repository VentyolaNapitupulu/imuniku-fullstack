import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/repository.dart';
import '../theme/app_theme.dart';
import '../viewmodels/auth_view_model.dart';
import '../viewmodels/children_view_model.dart';
import '../viewmodels/schedule_view_model.dart';
import 'child_actions.dart';
import 'home_tab.dart';
import 'other_tabs.dart';
import 'schedule_tab.dart';
import 'widgets.dart';

/// Logged-in area: owns the children list and the bottom navigation.
class ShellPage extends StatelessWidget {
  const ShellPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (ctx) => ChildrenViewModel(ctx.read<ImunikuRepository>())..load(),
      child: const _Shell(),
    );
  }
}

class _Shell extends StatefulWidget {
  const _Shell();

  @override
  State<_Shell> createState() => _ShellState();
}

class _ShellState extends State<_Shell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final kids = context.watch<ChildrenViewModel>();

    if (kids.loading && kids.children.isEmpty) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (kids.error != null && kids.children.isEmpty) {
      return Scaffold(
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(kids.error!),
              const SizedBox(height: 12),
              FilledButton(onPressed: kids.load, child: const Text('Coba lagi')),
            ],
          ),
        ),
      );
    }

    final child = kids.selected;
    if (child == null) return _EmptyState(kids: kids);

    // A new ScheduleViewModel per selected child (key forces a fresh one).
    return ChangeNotifierProvider<ScheduleViewModel>(
      key: ValueKey(child.id),
      create: (ctx) => ScheduleViewModel(ctx.read<ImunikuRepository>(), child.id)..load(),
      child: Scaffold(
        body: IndexedStack(
          index: _index,
          children: [
            HomeTab(onGoTo: (i) => setState(() => _index = i)),
            const ScheduleTab(),
            const ComingSoonTab(
              title: 'Riwayat',
              subtitle: 'Catatan imunisasi yang sudah diberikan',
              icon: Icons.description_outlined,
            ),
            const ComingSoonTab(
              title: 'Faskes',
              subtitle: 'Cari posyandu dan puskesmas terdekat',
              icon: Icons.place_outlined,
            ),
            const SettingsTab(),
          ],
        ),
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (i) => setState(() => _index = i),
          backgroundColor: Colors.white,
          indicatorColor: AppColors.mint,
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Beranda'),
            NavigationDestination(
                icon: Icon(Icons.calendar_month_outlined), selectedIcon: Icon(Icons.calendar_month), label: 'Jadwal'),
            NavigationDestination(
                icon: Icon(Icons.description_outlined), selectedIcon: Icon(Icons.description), label: 'Riwayat'),
            NavigationDestination(icon: Icon(Icons.place_outlined), selectedIcon: Icon(Icons.place), label: 'Faskes'),
            NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person), label: 'Pengaturan'),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final ChildrenViewModel kids;
  const _EmptyState({required this.kids});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthViewModel>();
    return Scaffold(
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          GradientHeader(
            child: HeaderTitle(
              title: 'Halo, ${auth.session?.fullName ?? ''}',
              subtitle: 'Selamat datang di ImuniKu',
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: AppCard(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const Icon(Icons.child_care, size: 48, color: AppColors.tealDark),
                  const SizedBox(height: 12),
                  const Text('Tambahkan anak pertama',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.ink)),
                  const SizedBox(height: 6),
                  const Text('Jadwal imunisasi akan dibuat otomatis dari tanggal lahir anak.',
                      textAlign: TextAlign.center, style: TextStyle(color: AppColors.muted)),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    icon: const Icon(Icons.add),
                    label: const Text('Tambah anak'),
                    onPressed: () => showAddChildDialog(context, kids),
                  ),
                  TextButton(
                    onPressed: () => context.read<AuthViewModel>().logout(),
                    child: const Text('Keluar'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}