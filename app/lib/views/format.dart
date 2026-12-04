import 'package:flutter/material.dart';

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];

String fmtDate(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';

/// "8 bulan", "12 hari", "2 tahun 3 bulan".
String ageText(DateTime birth, [DateTime? now]) {
  final n = now ?? DateTime.now();
  var months = (n.year - birth.year) * 12 + n.month - birth.month;
  if (n.day < birth.day) months--;
  if (months < 1) {
    final d = DateUtils.dateOnly(n).difference(DateUtils.dateOnly(birth)).inDays;
    return d <= 0 ? 'Baru lahir' : '$d hari';
  }
  if (months < 24) return '$months bulan';
  final y = months ~/ 12;
  final m = months % 12;
  return m == 0 ? '$y tahun' : '$y tahun $m bulan';
}

/// "Dalam 12 hari", "Hari ini", "Terlewat 3 hari".
String dueText(DateTime target, [DateTime? now]) {
  final diff = DateUtils.dateOnly(target).difference(DateUtils.dateOnly(now ?? DateTime.now())).inDays;
  if (diff > 0) return 'Dalam $diff hari';
  if (diff == 0) return 'Hari ini';
  return 'Terlewat ${-diff} hari';
}

String statusLabel(String s) {
  switch (s) {
    case 'SELESAI':
      return 'Selesai';
    case 'TERTUNDA':
      return 'Ditunda';
    case 'TERLEWAT':
      return 'Terlewat';
    default:
      return 'Mendatang';
  }
}

Color statusColor(String s) {
  switch (s) {
    case 'SELESAI':
      return Colors.green.shade700;
    case 'TERTUNDA':
      return Colors.orange.shade800;
    case 'TERLEWAT':
      return Colors.red.shade700;
    default:
      return Colors.blue.shade700;
  }
}

void showMessage(BuildContext context, String text) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
}