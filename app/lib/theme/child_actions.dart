import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../viewmodels/children_view_model.dart';
import 'format.dart';

/// Bottom sheet to pick which child is shown, or to add a new one.
Future<void> showChildSwitcher(BuildContext context, ChildrenViewModel vm) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Pilih anak', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: AppColors.ink)),
            const SizedBox(height: 8),
            for (final c in vm.children)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: CircleAvatar(
                  backgroundColor: AppColors.mint,
                  child: Icon(c.gender == 'P' ? Icons.girl : Icons.boy, color: AppColors.tealDark),
                ),
                title: Text(c.fullName),
                subtitle: Text(ageText(c.birthDate)),
                trailing: c.id == vm.selected?.id
                    ? const Icon(Icons.check_circle, color: AppColors.tealDark)
                    : null,
                onTap: () {
                  vm.select(c.id);
                  Navigator.pop(sheetContext);
                },
              ),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                icon: const Icon(Icons.add),
                label: const Text('Tambah anak'),
                onPressed: () async {
                  Navigator.pop(sheetContext);
                  await showAddChildDialog(context, vm);
                },
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// Dialog to add a child; shows a message on validation or server errors.
Future<void> showAddChildDialog(BuildContext context, ChildrenViewModel vm) async {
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
  if (!context.mounted) return;
  if (name.text.trim().isEmpty || birth == null) {
    showMessage(context, 'Nama dan tanggal lahir wajib diisi.');
    return;
  }
  final error = await vm.add(name.text, birth!, gender);
  if (context.mounted && error != null) showMessage(context, error);
}