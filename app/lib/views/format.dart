import 'package:flutter/material.dart';

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun', 'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des'];

String fmtDate(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';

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
