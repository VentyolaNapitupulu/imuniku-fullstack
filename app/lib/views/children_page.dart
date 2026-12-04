import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../viewmodels/auth_view_model.dart';
import '../viewmodels/children_view_model.dart';
import '../services/repository.dart';
import 'format.dart';
import 'schedule_page.dart';

class ChildrenPage extends StatelessWidget {
  const ChildrenPage({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (ctx) => ChildrenViewModel(ctx.read<ImunikuRepository>())..load(),
      child: const _ChildrenView(),
    );
  }
}

class _ChildrenView extends StatelessWidget {
  const _ChildrenView();

  Future<void> _addChild(BuildContext context) async {
    final vm = context.read<ChildrenViewModel>();
    final name = TextEditingController();
    DateTime? birth;
    var gender = 'P';

    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setState) => AlertDialog(
          title: const Text('Tambah anak'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: name, decoration: const InputDecoration(labelText: 'Nama anak')),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                icon: const Icon(Icons.cake),
                label: Text(birth == null ? 'Pilih tanggal lahir' : fmtDate(birth!)),
                onPressed: () async {
                  final picked = await showDatePicker(
                    context: dialogContext,
                    initialDate: DateTime.now(),
                    firstDate: DateTime.now().subtract(const Duration(days: 365 * 6)),
                    lastDate: DateTime.now(),
                  );
                  if (picked != null) setState(() => birth = picked);
                },
              ),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'P', label: Text('Perempuan')),
                  ButtonSegment(value: 'L', label: Text('Laki-laki')),
                ],
                selected: {gender},
                onSelectionChanged: (s) => setState(() => gender = s.first),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('Batal')),
            FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('Simpan')),
          ],
        ),
      ),
    );

    if (ok != true) return;
    if (name.text.trim().isEmpty || birth == null) {
      if (context.mounted) showMessage(context, 'Nama dan tanggal lahir wajib diisi.');
      return;
    }
    final error = await vm.add(name.text, birth!, gender);
    if (context.mounted && error != null) showMessage(context, error);
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ChildrenViewModel>();
    final auth = context.watch<AuthViewModel>();

    return Scaffold(
      appBar: AppBar(
        title: Text('Halo, ${auth.session?.fullName ?? ''}'),
        actions: [
          IconButton(
            tooltip: 'Keluar',
            icon: const Icon(Icons.logout),
            onPressed: () => context.read<AuthViewModel>().logout(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addChild(context),
        icon: const Icon(Icons.add),
        label: const Text('Tambah anak'),
      ),
      body: vm.loading && vm.children.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : vm.error != null
              ? Center(child: Text(vm.error!))
              : vm.children.isEmpty
                  ? const Center(child: Text('Belum ada data anak.\nTekan "Tambah anak" untuk memulai.', textAlign: TextAlign.center))
                  : RefreshIndicator(
                      onRefresh: vm.load,
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: vm.children.length,
                        itemBuilder: (context, i) {
                          final c = vm.children[i];
                          return Card(
                            child: ListTile(
                              leading: CircleAvatar(child: Icon(c.gender == 'P' ? Icons.girl : Icons.boy)),
                              title: Text(c.fullName),
                              subtitle: Text('Lahir ${fmtDate(c.birthDate)}'),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(builder: (_) => SchedulePage(child: c)),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
    );
  }
}
