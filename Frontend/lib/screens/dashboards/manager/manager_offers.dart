import 'package:flutter/material.dart';

import '../admin/admin_shell.dart';

/// Compatibility wrapper: manager now uses the same shell as admin.
class ManagerOffersScreen extends StatelessWidget {
  const ManagerOffersScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const AdminShell();
  }
}
